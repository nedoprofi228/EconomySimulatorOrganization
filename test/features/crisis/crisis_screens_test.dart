import 'package:flutter/material.dart' hide Simulation;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:economic_lab/app/theme/app_theme.dart';
import 'package:economic_lab/core/storage/save_storage.dart';
import 'package:economic_lab/engine/accounting/statements.dart';
import 'package:economic_lab/engine/calendar.dart';
import 'package:economic_lab/engine/decisions/decision.dart';
import 'package:economic_lab/engine/money.dart';
import 'package:economic_lab/engine/simulation.dart';
import 'package:economic_lab/features/crisis/models/anticrisis_measure.dart';
import 'package:economic_lab/features/crisis/view/anticrisis_measures_page.dart';
import 'package:economic_lab/features/crisis/view/financial_collapse_page.dart';
import 'package:economic_lab/features/crisis/view/replay_from_month_page.dart';
import 'package:economic_lab/features/simulation/bloc/simulation_bloc.dart';

void main() {
  group('T43 Engine: Simulation Snapshot Restore', () {
    late Simulation sim;

    setUp(() {
      sim = Simulation.fromPreset(seed: 42, registerEvents: false);
    });

    test(
      'restoreFromMonthlySnapshot rewinds enterprise date and prunes future decisions',
      () {
        // Делаем первый шаг (1 января) — сохраняется снимок на 1 января
        sim.step();
        expect(sim.monthlySnapshots, isNotEmpty);
        expect(sim.currentDate, equals(const SimDate(2026, 1, 2)));

        // Добавляем январское решение
        sim.submitDecision(
          const SetPrice(
            date: SimDate(2026, 1, 15),
            productId: 'bread_white',
            price: Money(230),
          ),
        );

        // Проматываем до февраля (создаётся второй снимок на 1 февраля)
        while (sim.currentDate.month == 1) {
          sim.step();
        }
        sim.step(); // 1 февраля
        expect(sim.monthlySnapshots.length, greaterThanOrEqualTo(2));

        // Добавляем февральское решение
        sim.submitDecision(
          const SetPrice(
            date: SimDate(2026, 2, 10),
            productId: 'bread_white',
            price: Money(250),
          ),
        );

        // Проматываем до марта (создаётся третий снимок на 1 марта)
        while (sim.currentDate.month == 2) {
          sim.step();
        }
        sim.step(); // 1 марта
        expect(sim.monthlySnapshots.length, greaterThanOrEqualTo(3));

        // Откатываемся на снимок 1 (1 февраля 2026)
        sim.restoreFromMonthlySnapshot(1);

        expect(sim.enterprise.currentDate, equals(const SimDate(2026, 2, 1)));
        expect(sim.monthlySnapshots.length, equals(2));

        // Январское решение осталось, февральское (>= 1 фев) удалено
        expect(
          sim.decisions.any((d) => d.date == const SimDate(2026, 1, 15)),
          isTrue,
        );
        expect(
          sim.decisions.any((d) => d.date == const SimDate(2026, 2, 10)),
          isFalse,
        );

        // Проверка баланса после отката
        final bs = generateBalanceSheet(
          sim.enterprise.ledger,
          asOf: sim.enterprise.currentDate,
        );
        expect(bs.isBalanced, isTrue);
      },
    );
  });

  group('T43 Model: AnticrisisMeasure application', () {
    late Simulation sim;

    setUp(() {
      sim = Simulation.fromPreset(seed: 42, registerEvents: false);
    });

    test('AnticrisisMeasure.all contains exactly 6 measures', () {
      expect(AnticrisisMeasure.all.length, equals(6));
      expect(
        AnticrisisMeasure.all.map((m) => m.id).toSet(),
        equals({
          'overdraft',
          'supplier_deferral',
          'reduce_plan',
          'clearance_sale',
          'sell_equipment',
          'cut_cleaner',
        }),
      );
    });

    test('applyMeasures correctly modifies enterprise and keeps balance', () {
      final ent = sim.enterprise;

      // Применяем овердрафт, отсрочку и продажу оборудования
      AnticrisisMeasure.applyMeasures(ent, [
        'overdraft',
        'supplier_deferral',
        'sell_equipment',
      ], null);

      expect(ent.isOverdraftEnabled, isTrue);
      expect(ent.extraSupplierDeferralDays['flour'], equals(14));
      expect(ent.equipmentCapacityMultipliers['proofer'], equals(0.50));

      final bs = generateBalanceSheet(ent.ledger, asOf: ent.currentDate);
      expect(bs.isBalanced, isTrue);
    });
  });

  group('T43 Widgets: Crisis Screens', () {
    late SimulationBloc bloc;
    late Simulation sim;

    setUp(() {
      sim = Simulation.fromPreset(seed: 42, registerEvents: false);
      bloc = SimulationBloc(saveStorage: SaveStorage(), initialSimulation: sim);
    });

    tearDown(() async {
      await bloc.close();
    });

    testWidgets(
      'AnticrisisMeasuresPage displays cards, toggles measures and applies them',
      (tester) async {
        tester.view.physicalSize = const Size(800, 1600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          BlocProvider<SimulationBloc>.value(
            value: bloc,
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const AnticrisisMeasuresPage(),
            ),
          ),
        );

        await tester.pump();

        expect(tester.takeException(), isNull);

        expect(find.text('Антикризисные меры'), findsOneWidget);
        expect(find.textContaining('Просрочено:'), findsOneWidget);
        expect(find.text('Итог выбранных мер'), findsOneWidget);
        expect(find.text('Овердрафт 10 000 Br'), findsOneWidget);
        expect(find.text('Отсрочка оплаты муки'), findsOneWidget);
        expect(find.text('✓ Применить меры'), findsOneWidget);

        // Переключаем меру "Распродажа остатков"
        await tester.ensureVisible(find.text('Распродажа остатков'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Распродажа остатков'));
        await tester.pump();

        // Нажимаем "✓ Применить меры"
        await tester.ensureVisible(find.text('✓ Применить меры'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('✓ Применить меры'));
        await tester.pump();

        // Проверяем, что овердрафт активирован
        expect(bloc.simulation!.enterprise.isOverdraftEnabled, isTrue);
      },
    );

    testWidgets(
      'FinancialCollapsePage displays collapse banner, cash chart and milestones',
      (tester) async {
        tester.view.physicalSize = const Size(800, 1600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          BlocProvider<SimulationBloc>.value(
            value: bloc,
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const FinancialCollapsePage(),
            ),
          ),
        );

        await tester.pump();

        expect(find.text('Критическая неплатёжеспособность'), findsOneWidget);
        expect(find.text('Симуляция остановлена'), findsOneWidget);
        expect(find.text('Деньги на счёте'), findsOneWidget);
        expect(find.text('Хронология кризиса'), findsOneWidget);
        expect(find.text('Главные причины'), findsOneWidget);
        expect(find.text('↺ Повторить с месяца...'), findsOneWidget);
        expect(find.text('+ Новая игра'), findsOneWidget);
      },
    );

    testWidgets('ReplayFromMonthPage displays snapshots and triggers replay', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        BlocProvider<SimulationBloc>.value(
          value: bloc,
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const ReplayFromMonthPage(),
          ),
        ),
      );

      await tester.pump();

      expect(find.text('Повторить с месяца'), findsOneWidget);
      expect(find.text('Ежемесячные контрольные точки'), findsOneWidget);
      expect(find.textContaining('Будет отменено после'), findsOneWidget);
      expect(
        find.text('Сохранить текущую линию для сравнения'),
        findsOneWidget,
      );
      expect(find.textContaining('▶ Начать с 1'), findsOneWidget);

      // Нажимаем кнопку перезапуска
      await tester.ensureVisible(find.textContaining('▶ Начать с 1'));
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('▶ Начать с 1'));
      await tester.pump();
    });
  });
}
