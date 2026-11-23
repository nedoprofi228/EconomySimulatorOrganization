import 'package:flutter/material.dart' hide Simulation;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:economic_lab/app/router.dart';
import 'package:economic_lab/app/theme/app_theme.dart';
import 'package:economic_lab/core/format/money_format.dart';
import 'package:economic_lab/core/storage/save_storage.dart';
import 'package:economic_lab/engine/accounting/accounts.dart';
import 'package:economic_lab/engine/money.dart';
import 'package:economic_lab/engine/simulation.dart';
import 'package:economic_lab/features/reports/view/payment_calendar_page.dart';
import 'package:economic_lab/features/reports/widgets/payment_detail_sheet.dart';
import 'package:economic_lab/features/simulation/bloc/simulation_bloc.dart';

Widget _buildTestApp({
  required SimulationBloc bloc,
  String initialLocation = AppRoutePaths.paymentCalendar,
}) {
  final router = GoRouter(
    initialLocation: initialLocation,
    routes: [
      GoRoute(
        path: AppRoutePaths.paymentCalendar,
        builder: (context, state) => BlocProvider<SimulationBloc>.value(
          value: bloc,
          child: const PaymentCalendarPage(),
        ),
      ),
    ],
  );

  return MaterialApp.router(theme: AppTheme.lightTheme, routerConfig: router);
}

void main() {
  group('T38: Payment Calendar Page (N04_payment_calendar)', () {
    SimulationBloc createBloc([Simulation? sim]) {
      final bloc = SimulationBloc(
        saveStorage: SaveStorage(useInMemoryOnly: true),
        tickerStream: const Stream.empty(),
        initialSimulation: sim ?? Simulation.fromPreset(seed: 42),
      );
      addTearDown(bloc.close);
      return bloc;
    }

    testWidgets(
      'Renders header, N04 screen ID, and 30-day liquidity forecast',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2340);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final bloc = createBloc();
        await tester.pumpWidget(_buildTestApp(bloc: bloc));
        await tester.pumpAndSettle();

        expect(find.text('Календарь платежей'), findsOneWidget);
        expect(find.text('N04_payment_calendar'), findsOneWidget);
        expect(find.text('Прогноз ликвидности на 30 дней'), findsOneWidget);
        expect(
          find.textContaining('Кассовых разрывов не ожидается'),
          findsOneWidget,
        );
      },
    );

    testWidgets('Displays monthly summary KPI metrics', (tester) async {
      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final bloc = createBloc();
      await tester.pumpWidget(_buildTestApp(bloc: bloc));
      await tester.pumpAndSettle();

      expect(find.text('На счёте 51'), findsOneWidget);
      expect(find.text('Всего к оплате'), findsOneWidget);
      expect(find.text('Оплачено'), findsWidgets);
      expect(find.text('Осталось оплатить'), findsOneWidget);
    });

    testWidgets(
      'Renders scheduled obligations across the month including 5th payroll breakdown',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2340);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final bloc = createBloc();
        await tester.pumpWidget(_buildTestApp(bloc: bloc));
        await tester.pumpAndSettle();

        // 1-е число: Маркетинг (360 Br c НДС)
        expect(find.text('Расходы на маркетинг'), findsOneWidget);
        expect(find.text(formatMoney(const Money(36000))), findsWidgets);

        // 5-е число: Аренда, Кредит, Зарплата, Подоходный, ФСЗН, Белгосстрах
        expect(find.text('Аренда 100 м²'), findsOneWidget);
        expect(find.text(formatMoney(const Money(350000))), findsWidgets);

        expect(find.text('Аннуитетный платёж по кредиту'), findsOneWidget);
        expect(find.text(formatMoney(const Money(102533))), findsWidgets);

        expect(
          find.text('Заработная плата (окончательный расчёт)'),
          findsOneWidget,
        );
        expect(find.text(formatMoney(const Money(524400))), findsWidgets);

        expect(
          find.text('Подоходный налог с заработной платы'),
          findsOneWidget,
        );
        expect(find.text(formatMoney(const Money(148200))), findsWidgets);

        expect(find.text('Взносы в ФСЗН (34% + 1%)'), findsOneWidget);
        expect(find.text(formatMoney(const Money(399000))), findsWidgets);

        expect(
          find.text('Страховые взносы в Белгосстрах (0,6%)'),
          findsOneWidget,
        );
        expect(find.text(formatMoney(const Money(6840))), findsWidgets);

        // 10-е число: Бухгалтерия (700 Br)
        await tester.drag(find.byType(ListView), const Offset(0, -300));
        await tester.pumpAndSettle();
        expect(find.text('Бухгалтерия на аутсорсе'), findsOneWidget);
        expect(find.text(formatMoney(const Money(70000))), findsWidgets);

        // 15-е число: Коммунальные (1 320 Br)
        expect(
          find.text('Коммунальные + базовая электроэнергия'),
          findsOneWidget,
        );
        expect(find.text(formatMoney(const Money(132000))), findsWidgets);

        // 20-е число: Аванс (4 560 Br)
        expect(find.text('Аванс по заработной плате (40%)'), findsOneWidget);
        expect(find.text(formatMoney(const Money(456000))), findsWidgets);
      },
    );

    testWidgets('Filters obligations using category tabs', (tester) async {
      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final bloc = createBloc();
      await tester.pumpWidget(_buildTestApp(bloc: bloc));
      await tester.pumpAndSettle();

      // Выбираем фильтр «Кредит»
      await tester.tap(find.text('Кредит'));
      await tester.pumpAndSettle();

      expect(find.text('Аннуитетный платёж по кредиту'), findsOneWidget);
      expect(find.text('Аренда 100 м²'), findsNothing);
      expect(
        find.text('Заработная плата (окончательный расчёт)'),
        findsNothing,
      );

      // Выбираем фильтр «Поставщики» (заказов нет на старте -> EmptyState)
      await tester.tap(find.text('Поставщики'));
      await tester.pumpAndSettle();

      expect(find.text('Нет платежей'), findsOneWidget);

      // Возвращаем фильтр «Все»
      await tester.tap(find.text('Все'));
      await tester.pumpAndSettle();

      expect(find.text('Аннуитетный платёж по кредиту'), findsOneWidget);
      expect(find.text('Аренда 100 м²'), findsOneWidget);
    });

    testWidgets(
      'Tapping obligation card opens PaymentDetailSheet with postings and legal basis',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2340);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final bloc = createBloc();
        await tester.pumpWidget(_buildTestApp(bloc: bloc));
        await tester.pumpAndSettle();

        // Нажимаем на карточку зарплаты
        await tester.tap(find.text('Заработная плата (окончательный расчёт)'));
        await tester.pumpAndSettle();

        expect(find.byType(PaymentDetailSheet), findsOneWidget);
        expect(find.text('Детали платежа'), findsOneWidget);
        expect(find.text('ст. 73 Трудового кодекса РБ'), findsOneWidget);
        expect(find.text('Дт 70  Кт 51'), findsOneWidget);

        // Закрываем панель
        await tester.tap(find.text('Закрыть'));
        await tester.pumpAndSettle();

        expect(find.byType(PaymentDetailSheet), findsNothing);
      },
    );

    testWidgets('Displays danger banner when cash gap is projected', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final sim = Simulation.fromPreset(seed: 42);
      // Списываем средства со счета 51, чтобы вызвать прогнозируемый кассовый разрыв
      final cash = sim.enterprise.ledger.getBalance(Account.a51).netAmount;
      sim.enterprise.ledger.post(
        date: sim.currentDate,
        debit: Account.a76,
        credit: Account.a51,
        amount: cash - const Money(50000), // оставляем только 500 Br
        description: 'Тестовый вывод средств',
      );

      final bloc = createBloc(sim);
      await tester.pumpWidget(_buildTestApp(bloc: bloc));
      await tester.pumpAndSettle();

      expect(
        find.textContaining('Внимание: прогнозируется кассовый разрыв'),
        findsOneWidget,
      );
    });

    testWidgets('Month navigator allows moving between months', (tester) async {
      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final bloc = createBloc();
      await tester.pumpWidget(_buildTestApp(bloc: bloc));
      await tester.pumpAndSettle();

      expect(find.text('Январь 2026'), findsOneWidget);

      // Переходим на следующий месяц
      await tester.tap(find.byIcon(Icons.chevron_right));
      await tester.pumpAndSettle();

      expect(find.text('Февраль 2026'), findsOneWidget);
      expect(find.text('К текущему месяцу'), findsOneWidget);

      // Нажимаем «К текущему месяцу»
      await tester.tap(find.text('К текущему месяцу'));
      await tester.pumpAndSettle();

      expect(find.text('Январь 2026'), findsOneWidget);
    });
  });
}
