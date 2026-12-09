import 'package:economic_lab/core/storage/save_storage.dart';
import 'package:economic_lab/engine/accounting/accounts.dart';
import 'package:economic_lab/engine/accounting/statements.dart';
import 'package:economic_lab/engine/calendar.dart';
import 'package:economic_lab/engine/money.dart';
import 'package:economic_lab/engine/reports/bakery_pipeline.dart';
import 'package:economic_lab/engine/reports/business_pulse.dart';
import 'package:economic_lab/engine/reports/cash_reserve.dart';
import 'package:economic_lab/engine/settings/sim_settings.dart';
import 'package:economic_lab/engine/simulation.dart';
import 'package:economic_lab/features/simulation/bloc/simulation_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('D02: Cash reserve & estimated month profit', () {
    test(
      'freeCash is strictly less than totalCash in January before payroll/VAT payments',
      () {
        final sim = Simulation.fromPreset(
          settings: SimSettings.defaults(),
          registerEvents: false,
        );
        sim.runDays(15);

        final ent = sim.enterprise;
        final reserve = computeCashReserve(ent);

        expect(reserve.totalCash, equals(ent.totalCash));
        expect(reserve.accruedPayrollAndContributions.kopecks, greaterThan(0));
        expect(reserve.nextLoanAnnuity.kopecks, greaterThan(0));
        expect(reserve.vatAndTaxesReserve.kopecks, greaterThanOrEqualTo(0));
        expect(reserve.suppliersPayable.kopecks, greaterThanOrEqualTo(0));
        expect(
          reserve.reservedTotal,
          equals(
            reserve.accruedPayrollAndContributions +
                reserve.vatAndTaxesReserve +
                reserve.suppliersPayable +
                reserve.nextLoanAnnuity,
          ),
        );
        expect(
          reserve.freeCash,
          equals(reserve.totalCash - reserve.reservedTotal),
        );
        expect(reserve.freeCash.kopecks, lessThan(reserve.totalCash.kopecks));
      },
    );

    test(
      'computeEstimatedFullMonthProfit deducts unaccrued fixed costs mid-month and equals MTD P&L after accrual',
      () {
        final sim = Simulation.fromPreset(
          settings: SimSettings.defaults(),
          registerEvents: false,
        );
        sim.runDays(15);
        final midEnt = sim.enterprise;
        final midPnl = generateIncomeStatement(
          midEnt.ledger,
          from: SimDate(midEnt.currentDate.year, midEnt.currentDate.month, 1),
          to: midEnt.currentDate,
        );
        final midEstimated = computeEstimatedFullMonthProfit(midEnt);
        expect(midEstimated.kopecks, lessThan(midPnl.netProfit.kopecks));

        // Прогон до закрытия января (31 день)
        sim.runDays(16);
        final endEnt = sim.enterprise;
        final lastClosed = endEnt.monthlyReports.first.incomeStatement;
        // После начисления ФОТ и амортизации в последний день января
        expect(endEnt.currentDate, equals(const SimDate(2026, 2, 1)));
        // Проверим на 31 января на свежей симуляции: 30 шагов переводят на 31 января,
        // а 31-й шаг уже закрывает 31 января и переводит дату на 1 февраля.
        // Проверим сам 1 февраля (новый месяц, день 1) и 31 января до закрытия:
        expect(lastClosed.netProfit, isNot(equals(Money.zero)));

        final sim2 = Simulation.fromPreset(
          settings: SimSettings.defaults(),
          registerEvents: false,
        );
        // Чтобы проверить день ПОСЛЕ salary_accrual до смены месяца,
        // начислим salary_accrual вручную на текущий день:
        sim2.runDays(10);
        final ent2 = sim2.enterprise;
        ent2.ledger.post(
          date: ent2.currentDate,
          debit: Account.a20,
          credit: Account.a70,
          amount: const Money(100000),
          description: 'Тестовое начисление ФОТ',
          tags: ['salary_accrual'],
        );
        final pnlAfterAccrual = generateIncomeStatement(
          ent2.ledger,
          from: SimDate(ent2.currentDate.year, ent2.currentDate.month, 1),
          to: ent2.currentDate,
        );
        expect(
          computeEstimatedFullMonthProfit(ent2),
          equals(pnlAfterAccrual.netProfit),
        );
        // Проверяем также, что резерв ФОТ не задваивается после проводки
        final reserveAfter = computeCashReserve(ent2);
        expect(
          reserveAfter.accruedPayrollAndContributions,
          equals(const Money(100000)),
        );
      },
    );
  });

  group('D02: Bakery pipeline & Business pulse', () {
    test('buildBakeryPipeline detects supply danger and broken equipment', () {
      final sim = Simulation.fromPreset(
        settings: SimSettings.defaults(),
        registerEvents: false,
      );
      sim.runDays(5);
      final ent = sim.enterprise;

      final normalPipe = buildBakeryPipeline(ent);
      expect(normalPipe.stages.length, equals(4));
      expect(normalPipe.supply.id, equals('supply'));
      expect(normalPipe.capacity.id, equals('capacity'));
      expect(normalPipe.production.id, equals('production'));
      expect(normalPipe.sales.id, equals('sales'));

      // Обнуляем муку -> опасность на этапе сырья
      ent.materialStock['flour'] = 0.0;
      final emptyFlourPipe = buildBakeryPipeline(ent);
      expect(emptyFlourPipe.supply.status, equals(PipelineStageStatus.danger));

      // Ломаем печь -> опасность на этапе мощностей
      ent.brokenEquipment.add('oven');
      final brokenOvenPipe = buildBakeryPipeline(ent);
      expect(
        brokenOvenPipe.capacity.status,
        equals(PipelineStageStatus.danger),
      );
    });

    test(
      'buildBusinessPulse emits signals for spoilage > 6% and freeCash < 0',
      () {
        final sim = Simulation.fromPreset(
          settings: SimSettings.defaults(),
          registerEvents: false,
        );
        sim.runDays(5);
        final ent = sim.enterprise;

        // Имитируем высокую порчу (> 6% от выпуска)
        ent.lastDailyProduction['baton'] = 300;
        ent.lastDailyProduction['bun'] = 200;
        ent.lastDailyProduction['croissant'] = 100;
        ent.dailySpoilage['baton'] = 50; // 50 / 600 = 8.3%

        // Имитируем отрицательный свободный остаток денег:
        // крупное начисление на сч. 60, превышающее остаток денег
        ent.ledger.post(
          date: ent.currentDate,
          debit: Account.a26,
          credit: Account.a60,
          amount: const Money(5000000), // 50 000 Br
          description: 'Тестовая кредиторка',
        );

        final reserve = computeCashReserve(ent);
        expect(reserve.freeCash.kopecks, lessThan(0));

        final signals = buildBusinessPulse(ent);
        expect(signals, isNotEmpty);
        expect(signals.length, lessThanOrEqualTo(5));

        expect(
          signals.any(
            (s) =>
                s.role == 'Технолог' &&
                s.actionRoute == '/simulator/management/prices' &&
                s.message.contains('Списано'),
          ),
          isTrue,
        );
        expect(
          signals.any(
            (s) =>
                s.role == 'Бухгалтер' &&
                s.actionRoute == '/simulator/payments' &&
                s.severity == PulseSeverity.danger,
          ),
          isTrue,
        );
      },
    );

    test(
      'buildBusinessPulse emits signals for unmet demand > 15% and worn oven < 75%',
      () {
        final sim = Simulation.fromPreset(
          settings: SimSettings.defaults(),
          registerEvents: false,
        );
        sim.runDays(3);
        final ent = sim.enterprise;

        ent.dailyDemand['baton'] = 300;
        ent.dailySales['baton'] = 200; // 100 / 300 = 33% упущенного спроса
        ent.equipmentCondition['oven'] = 0.70;

        final signals = buildBusinessPulse(ent);
        expect(
          signals.any(
            (s) =>
                s.role == 'Покупатели' &&
                s.actionRoute == '/simulator/management',
          ),
          isTrue,
        );
        expect(
          signals.any(
            (s) =>
                s.role == 'Оборудование' &&
                s.actionRoute == '/simulator/management/equipment',
          ),
          isTrue,
        );
      },
    );
  });

  group('D02: SimulationBloc StepOneDayRequested & SimView integration', () {
    test(
      'StepOneDayRequested advances exactly one day and populates transparency fields',
      () async {
        final bloc = SimulationBloc(
          saveStorage: SaveStorage(useInMemoryOnly: true),
          tickerStream: const Stream.empty(),
        );
        addTearDown(bloc.close);

        bloc.add(const GameStarted(registerEvents: false));
        await Future<void>.delayed(const Duration(milliseconds: 20));
        expect(bloc.state.status, equals(SimulationStatus.running));
        expect(bloc.state.view?.daysInSimulation, equals(0));
        expect(bloc.state.view?.cashReserve, isNotNull);
        expect(bloc.state.view?.pipelineSnapshot, isNotNull);

        bloc.add(const StepOneDayRequested());
        await Future<void>.delayed(const Duration(milliseconds: 20));

        expect(bloc.state.status, equals(SimulationStatus.paused));
        expect(bloc.state.view?.daysInSimulation, equals(1));
        expect(bloc.state.view?.date, equals(const SimDate(2026, 1, 2)));
        expect(bloc.state.view?.cashReserve, isNotNull);
        expect(
          bloc.state.view?.freeCash,
          equals(bloc.state.view?.cashReserve?.freeCash),
        );
        expect(bloc.state.view?.pipelineSnapshot?.stages.length, equals(4));
        expect(bloc.state.view?.weatherLabel, equals('Обычная погода'));
      },
    );
  });
}
