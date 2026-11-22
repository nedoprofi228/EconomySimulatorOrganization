import 'package:flutter/material.dart' hide Simulation;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:economic_lab/app/theme/app_theme.dart';
import 'package:economic_lab/engine/calendar.dart';
import 'package:economic_lab/engine/decisions/decision.dart';
import 'package:economic_lab/engine/money.dart';
import 'package:economic_lab/engine/simulation.dart';
import 'package:economic_lab/features/reports/view/analytics_page.dart';
import 'package:economic_lab/features/reports/view/decision_history_page.dart';
import 'package:economic_lab/features/reports/view/payroll_taxes_page.dart';
import 'package:economic_lab/features/reports/view/reports_page.dart';
import 'package:economic_lab/features/simulation/bloc/simulation_bloc.dart';

void main() {
  group('T44 Reports & Analytics Screens', () {
    late SimulationBloc bloc;
    late Simulation simulation;

    setUp(() {
      simulation = Simulation.fromPreset(seed: 42, registerEvents: false);
      for (var i = 0; i < 31; i++) {
        simulation.step();
      }
      bloc = SimulationBloc(initialSimulation: simulation);
    });

    tearDown(() async {
      await bloc.close();
    });

    testWidgets('ReportsPage mobile viewport margin tab check', (tester) async {
      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        BlocProvider<SimulationBloc>.value(
          value: bloc,
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const ReportsPage(initialTab: 1),
          ),
        ),
      );

      await tester.pump();
      await tester.pumpAndSettle();
    });

    testWidgets('ReportsPage displays PnL, Margin, CashFlow and Balance tabs', (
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
            home: const ReportsPage(initialTab: 0),
          ),
        ),
      );

      await tester.pump();
      await tester.pumpAndSettle();

      // 1. Проверяем вкладку "Прибыли и убытки" (N02_reports)
      expect(find.text('Отчёты: Прибыли и убытки'), findsWidgets);
      expect(find.text('Отчёт о прибылях и убытках'), findsOneWidget);
      expect(find.text('Выручка без НДС'), findsOneWidget);
      expect(find.text('Себестоимость реализации'), findsOneWidget);
      expect(find.text('Валовая прибыль'), findsOneWidget);
      expect(find.text('Чистая прибыль'), findsOneWidget);
      expect(find.text('Точка безубыточности'), findsOneWidget);
      expect(find.text('Запас прочности'), findsOneWidget);

      // 2. Переключаемся на "Маржинальный" (N19_report_margin)
      await tester.tap(find.text('Маржинальный'));
      await tester.pumpAndSettle();

      expect(find.text('Маржинальный отчёт'), findsOneWidget);
      expect(find.text('График безубыточности'), findsOneWidget);
      expect(find.text('Постоянные затраты'), findsWidgets);
      expect(find.textContaining('Кмд'), findsOneWidget);

      // 3. Переключаемся на "Движение денег" (N18_report_cashflow)
      await tester.tap(find.text('Движение денег'));
      await tester.pumpAndSettle();

      expect(find.text('Текущая деятельность'), findsOneWidget);
      expect(find.text('Финансовая деятельность'), findsOneWidget);
      expect(find.text('Почему прибыль ≠ деньги'), findsOneWidget);
      expect(find.text('Остаток на начало'), findsOneWidget);
      expect(find.text('Остаток на конец'), findsOneWidget);

      // 4. Переключаемся на "Баланс" (N17_report_balance)
      await tester.tap(find.text('Баланс'));
      await tester.pumpAndSettle();

      expect(find.text('АКТИВ'), findsOneWidget);
      expect(find.text('ПАССИВ'), findsOneWidget);
      expect(find.text('Актив = Пассив · баланс сходится'), findsOneWidget);
      expect(find.text('Текущая ликвидность'), findsOneWidget);
      expect(find.text('Автономия'), findsOneWidget);
    });

    testWidgets(
      'PayrollTaxesPage renders payroll table and employer contributions',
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
              home: const PayrollTaxesPage(),
            ),
          ),
        );

        await tester.pump();
        await tester.pumpAndSettle();

        expect(find.text('Зарплата и налоги'), findsOneWidget);
        expect(find.text('Расчётная ведомость'), findsOneWidget);
        expect(find.text('Взносы нанимателя'), findsOneWidget);
        expect(find.text('Налоги предприятия'), findsOneWidget);
        expect(find.text('Итого · 34,6%'), findsOneWidget);
        expect(find.text('НДС к уплате'), findsOneWidget);
        expect(find.text('Налог на прибыль · 20%'), findsOneWidget);
      },
    );

    testWidgets(
      'DecisionHistoryPage renders timeline cards and category filters',
      (tester) async {
        tester.view.physicalSize = const Size(800, 1600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        // Добавим решение в симуляцию
        simulation.decisions.add(
          const SetPrice(
            date: SimDate(2026, 1, 15),
            productId: 'bread_white',
            price: Money(250),
          ),
        );

        await tester.pumpWidget(
          BlocProvider<SimulationBloc>.value(
            value: bloc,
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const DecisionHistoryPage(),
            ),
          ),
        );

        await tester.pump();
        await tester.pumpAndSettle();

        expect(find.text('История решений'), findsOneWidget);
        expect(find.text('Все решения'), findsOneWidget);
        expect(find.text('Цены'), findsOneWidget);
        expect(find.text('Производство'), findsOneWidget);
        expect(find.text('Финансы'), findsOneWidget);

        // Переключаем фильтр
        await tester.tap(find.text('Цены'));
        await tester.pumpAndSettle();

        // Открываем модальное окно деталей
        if (find.text('Подробнее ›').evaluate().isNotEmpty) {
          await tester.tap(find.text('Подробнее ›').first);
          await tester.pumpAndSettle();
          expect(find.text('Понятно'), findsOneWidget);
          await tester.tap(find.text('Понятно'));
          await tester.pumpAndSettle();
        }
      },
    );

    testWidgets('AnalyticsPage displays KPI cards and navigates to reports', (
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
            home: const AnalyticsPage(),
          ),
        ),
      );

      await tester.pump();
      await tester.pumpAndSettle();

      expect(find.text('Аналитика'), findsOneWidget);
      expect(find.text('Финансовые отчёты'), findsOneWidget);
      expect(find.text('Прибыли и убытки (ОПиУ)'), findsOneWidget);
      expect(find.text('Маржинальный отчёт'), findsOneWidget);
      expect(find.text('Движение денежных средств (ДДС)'), findsOneWidget);
      expect(find.text('Бухгалтерский баланс'), findsOneWidget);
      expect(find.text('Аналитика и операции'), findsOneWidget);
      expect(find.text('Зарплата и налоги'), findsOneWidget);
      expect(find.text('История решений'), findsOneWidget);
    });
  });
}
