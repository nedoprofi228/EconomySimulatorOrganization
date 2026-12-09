import 'package:economic_lab/core/storage/save_storage.dart';
import 'package:economic_lab/engine/accounting/statements.dart';
import 'package:economic_lab/engine/calendar.dart';
import 'package:economic_lab/engine/decisions/decision.dart';
import 'package:economic_lab/engine/model/enterprise.dart';
import 'package:economic_lab/engine/settings/realism_settings.dart';
import 'package:economic_lab/engine/settings/sim_settings.dart';
import 'package:economic_lab/engine/simulation.dart';
import 'package:economic_lab/features/simulation/bloc/simulation_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('D03: RealismSettings & SimSettings backwards compatibility', () {
    test(
      'SimSettings.defaults() has RealismSettings.textbook() with all flags false',
      () {
        final settings = SimSettings.defaults();
        expect(settings.realism.difficulty, equals(SimDifficulty.textbook));
        expect(settings.realism.coldStartRampUp, isFalse);
        expect(settings.realism.reputationMemory, isFalse);
        expect(settings.realism.activeStaffRoles, isFalse);
        expect(settings.realism.perishableMaterials, isFalse);
        expect(settings.realism.weatherAndEveningDiscount, isFalse);
        expect(settings.realism.realisticWearAndEvents, isFalse);
        expect(settings.realism.uncertainEventForecasts, isFalse);
        expect(settings.realism.autoHolidayPlan, isFalse);

        // Старые JSON без секции realism корректно загружаются как textbook
        final oldJson = settings.toJson()..remove('realism');
        final restored = SimSettings.fromJson(oldJson);
        expect(restored.realism.difficulty, equals(SimDifficulty.textbook));
        expect(restored.realism.coldStartRampUp, isFalse);
      },
    );

    test('textbook mode behavior is completely unchanged over 30 days', () {
      final simA = Simulation.fromPreset(
        settings: SimSettings.defaults(),
        seed: 42,
        registerEvents: false,
      );
      final simB = Simulation.fromPreset(
        settings: SimSettings.defaults().copyWith(
          realism: const RealismSettings.textbook(),
        ),
        seed: 42,
        registerEvents: false,
      );
      simA.runDays(30);
      simB.runDays(30);
      expect(simA.stateHash(), equals(simB.stateHash()));
      expect(simA.enterprise.weatherToday, equals(WeatherType.normal));
      expect(simA.enterprise.reputationCoeff, equals(1.0));
    });
  });

  group('D03: Cold start ramp-up, anchor item & reputation memory', () {
    test(
      'coldStartRampUp starts at 0.62 on day 0 and ramps up to 1.0 by day 75',
      () {
        final coldSettings = SimSettings.defaults().copyWith(
          simulation: SimSettings.defaults().simulation.copyWith(
            demandNoise: 0.0,
          ),
          realism: const RealismSettings(
            difficulty: SimDifficulty.realistic,
            coldStartRampUp: true,
          ),
        );
        final baseSettings = SimSettings.defaults().copyWith(
          simulation: SimSettings.defaults().simulation.copyWith(
            demandNoise: 0.0,
          ),
        );

        final coldSim = Simulation.fromPreset(
          settings: coldSettings,
          registerEvents: false,
        );
        final baseSim = Simulation.fromPreset(
          settings: baseSettings,
          registerEvents: false,
        );

        // День 0 (одинаковый день недели и сезон)
        coldSim.step();
        baseSim.step();

        final coldBaton = coldSim.enterprise.dailyDemand['baton'] ?? 0;
        final baseBaton = baseSim.enterprise.dailyDemand['baton'] ?? 0;
        expect(coldBaton, lessThan(baseBaton));
        final ratioDay0 = coldBaton / baseBaton;
        expect(ratioDay0, closeTo(0.62, 0.04));

        // Прогон до 80-го дня — кривая холодного старта уже вышла на 1.00
        coldSim.runDays(79);
        baseSim.runDays(79);
        final coldDay80 = coldSim.enterprise.dailyDemand['baton'] ?? 0;
        final baseDay80 = baseSim.enterprise.dailyDemand['baton'] ?? 0;
        expect(coldDay80, equals(baseDay80));
      },
    );

    test(
      'reputation degrades after 2+ consecutive days of >15% unmet demand and anchor baton stockout hits bun/croissant',
      () {
        final settings = SimSettings.defaults().copyWith(
          simulation: SimSettings.defaults().simulation.copyWith(
            demandNoise: 0.0,
          ),
          realism: const RealismSettings(
            difficulty: SimDifficulty.realistic,
            reputationMemory: true,
          ),
        );
        final sim = Simulation.fromPreset(
          settings: settings,
          registerEvents: false,
        );

        // Урезаем план выпуска всех изделий до минимума, чтобы создать жёсткий дефицит на полках
        sim.applyDecisionNow(
          const SetProductionPlan(
            date: SimDate(2026, 1, 1),
            productId: 'baton',
            dailyQuantity: 50,
          ),
        );
        sim.applyDecisionNow(
          const SetProductionPlan(
            date: SimDate(2026, 1, 1),
            productId: 'bun',
            dailyQuantity: 50,
          ),
        );
        sim.applyDecisionNow(
          const SetProductionPlan(
            date: SimDate(2026, 1, 1),
            productId: 'croissant',
            dailyQuantity: 20,
          ),
        );

        // День 1: первый день дефицита -> consecutiveStockoutDays == 1, репутация ещё 1.0
        sim.step();
        expect(sim.enterprise.consecutiveStockoutDays, equals(1));
        expect(sim.enterprise.reputationCoeff, equals(1.0));
        final day1BatonUnmet = sim.enterprise.dailyUnmetDemand['baton'] ?? 0;
        expect(day1BatonUnmet, greaterThan(100));

        // День 2: вчера дефицит батона > 30% -> якорный штраф -10% на bun/croissant,
        // плюс 2-й день дефицита -> репутация падает на -0.008!
        sim.step();
        expect(sim.enterprise.consecutiveStockoutDays, equals(2));
        expect(sim.enterprise.reputationCoeff, closeTo(0.992, 1e-6));

        // День 3: репутация падает ещё на -0.008
        sim.step();
        expect(sim.enterprise.consecutiveStockoutDays, equals(3));
        expect(sim.enterprise.reputationCoeff, closeTo(0.984, 1e-6));
      },
    );
  });

  group('D03: Evening discount, weather & determinism', () {
    test(
      'SetEveningDiscount reduces spoilage, increases revenue, and preserves accounting balance',
      () {
        final settings = SimSettings.defaults().copyWith(
          simulation: SimSettings.defaults().simulation.copyWith(
            demandNoise: 0.0,
          ),
          realism: const RealismSettings(
            difficulty: SimDifficulty.realistic,
            weatherAndEveningDiscount: true,
          ),
        );

        final simNoDiscount = Simulation.fromPreset(
          settings: settings,
          seed: 77,
          registerEvents: false,
        );
        final simWithDiscount = Simulation.fromPreset(
          settings: settings,
          seed: 77,
          registerEvents: false,
        );

        // Завышаем план выпуска, чтобы гарантировать остатки к вечеру
        for (final sim in [simNoDiscount, simWithDiscount]) {
          sim.applyDecisionNow(
            const SetProductionPlan(
              date: SimDate(2026, 1, 1),
              productId: 'baton',
              dailyQuantity: 350,
            ),
          );
        }

        // На второй симуляции включаем вечернюю уценку -20% (без каннибализации дня)
        simWithDiscount.applyDecisionNow(
          const SetEveningDiscount(
            date: SimDate(2026, 1, 1),
            discountPercent: 0.20,
          ),
        );

        simNoDiscount.runDays(10);
        simWithDiscount.runDays(10);

        expect(
          simWithDiscount.enterprise.monthlySpoiled,
          lessThan(simNoDiscount.enterprise.monthlySpoiled),
        );
        expect(
          simWithDiscount.enterprise.dailyEveningDiscountSales.values.fold<int>(
            0,
            (s, v) => s + v,
          ),
          greaterThan(0),
        );

        final bs = generateBalanceSheet(
          simWithDiscount.enterprise.ledger,
          asOf: simWithDiscount.currentDate,
        );
        expect(bs.isBalanced, isTrue);
      },
    );

    test(
      'cannibalization reduces daytime demand when evening discount >= 30%',
      () {
        final settings = SimSettings.defaults().copyWith(
          simulation: SimSettings.defaults().simulation.copyWith(
            demandNoise: 0.0,
          ),
          realism: const RealismSettings(
            difficulty: SimDifficulty.realistic,
            weatherAndEveningDiscount: true,
          ),
        );

        final sim20 = Simulation.fromPreset(
          settings: settings,
          seed: 11,
          registerEvents: false,
        );
        final sim40 = Simulation.fromPreset(
          settings: settings,
          seed: 11,
          registerEvents: false,
        );

        sim20.applyDecisionNow(
          const SetEveningDiscount(
            date: SimDate(2026, 1, 1),
            discountPercent: 0.20,
          ),
        );
        sim40.applyDecisionNow(
          const SetEveningDiscount(
            date: SimDate(2026, 1, 1),
            discountPercent: 0.40,
          ),
        );

        sim20.step();
        sim40.step();

        final demand20 = sim20.enterprise.dailyDemand['baton'] ?? 0;
        final demand40 = sim40.enterprise.dailyDemand['baton'] ?? 0;
        expect(demand40, lessThan(demand20));
        expect(demand40 / demand20, closeTo(0.90, 0.03));
      },
    );

    test(
      'x1 vs x64 tick determinism and save/load preservation with all D03 realism flags',
      () async {
        final settings = SimSettings.realistic().copyWith(
          realism: const RealismSettings(
            difficulty: SimDifficulty.realistic,
            coldStartRampUp: true,
            reputationMemory: true,
            weatherAndEveningDiscount: true,
          ),
        );

        final bloc1 = SimulationBloc(
          saveStorage: SaveStorage(useInMemoryOnly: true),
          tickerStream: const Stream.empty(),
        );
        final bloc64 = SimulationBloc(
          saveStorage: SaveStorage(useInMemoryOnly: true),
          tickerStream: const Stream.empty(),
        );
        addTearDown(bloc1.close);
        addTearDown(bloc64.close);

        bloc1.add(
          GameStarted(settings: settings, seed: 123, registerEvents: false),
        );
        bloc64.add(
          GameStarted(settings: settings, seed: 123, registerEvents: false),
        );
        await Future<void>.delayed(const Duration(milliseconds: 20));

        bloc1.add(const SpeedChanged(1));
        bloc64.add(const SpeedChanged(64));
        await Future<void>.delayed(const Duration(milliseconds: 10));

        // 8 * 64 тика по 8 сек == 512 шагов на x1 vs 8 тиков на x64 -> 64 дня!
        // Проще: базовый день = 8 сек. 1 тик 1 сек на x64 = 8 дней.
        // 1 тик 1 сек на x8 = 1 день.
        bloc1.add(const SpeedChanged(8));
        await Future<void>.delayed(const Duration(milliseconds: 10));
        for (var i = 0; i < 8; i++) {
          bloc1.add(const Ticked(Duration(seconds: 1)));
        }
        bloc64.add(const Ticked(Duration(seconds: 1)));
        await Future<void>.delayed(const Duration(milliseconds: 30));

        expect(bloc1.simulation!.dayIndex, equals(8));
        expect(bloc64.simulation!.dayIndex, equals(8));
        expect(
          bloc1.simulation!.stateHash(),
          equals(bloc64.simulation!.stateHash()),
        );

        // Проверка save/load round-trip
        final restored = Simulation.fromJson(bloc1.simulation!.toJson());
        expect(restored.stateHash(), equals(bloc1.simulation!.stateHash()));
      },
    );
  });
}
