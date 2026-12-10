import 'package:economic_lab/app/app.dart';
import 'package:economic_lab/app/router.dart';
import 'package:economic_lab/app/theme/app_theme.dart';
import 'package:economic_lab/app/ui_scale.dart';
import 'package:economic_lab/core/storage/save_storage.dart';
import 'package:economic_lab/core/widgets/stepper_field.dart';
import 'package:economic_lab/engine/cases/cases_catalog.dart';
import 'package:economic_lab/engine/decisions/decision.dart';
import 'package:economic_lab/engine/events/catalog/events_catalog.dart';
import 'package:economic_lab/engine/model/game_event.dart';
import 'package:economic_lab/engine/money.dart';
import 'package:economic_lab/engine/reports/bakery_pipeline.dart';
import 'package:economic_lab/engine/settings/sim_settings.dart';
import 'package:economic_lab/engine/simulation.dart';
import 'package:economic_lab/features/book/cubit/book_progress_cubit.dart';
import 'package:economic_lab/features/events/models/event_forecast.dart';
import 'package:economic_lab/features/events/view/decision_result_page.dart';
import 'package:economic_lab/features/events/view/economic_event_page.dart';
import 'package:economic_lab/features/management/view/management_page.dart';
import 'package:economic_lab/features/management/widgets/order_sheet.dart';
import 'package:economic_lab/features/reports/view/payroll_taxes_page.dart';
import 'package:economic_lab/features/settings/view/settings_page.dart';
import 'package:economic_lab/features/simulation/bloc/simulation_bloc.dart';
import 'package:economic_lab/features/simulation/widgets/desktop/bakery_pipeline_card.dart';
import 'package:flutter/material.dart' hide Simulation;
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  void setViewport(WidgetTester tester, Size size) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  group('D14: Fullscreen Scaling, UX Overhaul & Live Feedback Fixes', () {
    test('UiScaleController auto scale adapts above 1480px cleanly', () {
      expect(UiScaleController.computeAutoScale(const Size(1440, 900)), 1.0);
      final fhdScale = UiScaleController.computeAutoScale(
        const Size(1920, 1080),
      );
      expect(fhdScale, greaterThan(1.10));
      expect(fhdScale, lessThanOrEqualTo(1.35));

      final ultrawideScale = UiScaleController.computeAutoScale(
        const Size(2560, 1080),
      );
      expect(ultrawideScale, greaterThan(fhdScale));
      expect(ultrawideScale, lessThanOrEqualTo(1.35));

      // Preserves desktop breakpoint when user zooms in on smaller desktop windows
      final ctrl = UiScaleController(initialManualScale: 1.50);
      final clamped = ctrl.effectiveScale(const Size(1120, 800));
      expect(1120 / clamped, greaterThanOrEqualTo(960.0));
    });

    testWidgets(
      '1920x1080 & 2560x1080 scale cleanly via Ctrl+/-, Settings & ? help dialog',
      (tester) async {
        setViewport(tester, const Size(2560, 1080));
        final storage = SaveStorage(useInMemoryOnly: true);
        final sim = Simulation.fromPreset(seed: 42);
        final bloc = SimulationBloc(
          saveStorage: storage,
          tickerStream: const Stream.empty(),
          initialSimulation: sim,
        );
        final bookCubit = BookProgressCubit(saveStorage: storage);
        final scaleCtrl = UiScaleController(saveStorage: storage);
        addTearDown(bloc.close);
        addTearDown(bookCubit.close);
        addTearDown(scaleCtrl.dispose);

        final router = createAppRouter(
          initialLocation: AppRoutePaths.simulator,
        );
        await tester.pumpWidget(
          EconomicLabApp(
            router: router,
            simulationBloc: bloc,
            bookProgressCubit: bookCubit,
            saveStorage: storage,
            uiScaleController: scaleCtrl,
          ),
        );
        await tester.pumpAndSettle();

        expect(scaleCtrl.currentEffectiveScale, greaterThan(1.20));
        expect(tester.takeException(), isNull);

        // Open hotkeys & scale dialog via '?' button in TopCommandBar
        await tester.tap(find.byKey(const Key('top_bar_help_btn')));
        await tester.pumpAndSettle();
        expect(find.text('Горячие клавиши и масштаб'), findsOneWidget);
        expect(find.text('Шаг ровно +1 день'), findsOneWidget);
        await tester.tap(find.byIcon(Icons.close).first);
        await tester.pumpAndSettle();

        // Ctrl + minus zooms out, Ctrl + 0 resets to Auto
        await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
        await tester.sendKeyDownEvent(LogicalKeyboardKey.minus);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.minus);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
        await tester.pumpAndSettle();
        expect(scaleCtrl.manualScale, isNotNull);

        await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
        await tester.sendKeyDownEvent(LogicalKeyboardKey.digit0);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.digit0);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
        await tester.pumpAndSettle();
        expect(scaleCtrl.isAuto, isTrue);

        // Navigate to Settings on desktop — no back arrow and has Интерфейс и масштаб
        await tester.tap(find.byKey(const Key('sidebar_item_settings')));
        await tester.pumpAndSettle();
        expect(find.byType(SettingsPage), findsOneWidget);
        expect(find.text('Интерфейс и масштаб'), findsOneWidget);
        expect(find.byIcon(Icons.arrow_back), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'BakeryPipelineCard displays true utilization percentages (68%/79%), not 1%',
      (tester) async {
        setViewport(tester, const Size(1440, 900));
        final sim = Simulation.fromPreset(seed: 42);
        sim.step();
        final snapshot = buildBakeryPipeline(sim.enterprise);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(body: BakeryPipelineCard(pipeline: snapshot)),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.textContaining('Печь 68%'), findsOneWidget);
        expect(find.textContaining('сост. 100%'), findsOneWidget);
        expect(find.text('Пекари 79%'), findsOneWidget);
        expect(find.textContaining('Печь 1%'), findsNothing);
      },
    );

    testWidgets(
      'PayrollTaxesPage shows real ledger taxes instead of hardcoded mockup numbers',
      (tester) async {
        setViewport(tester, const Size(1280, 900));
        final sim = Simulation.fromPreset(seed: 42);
        sim.enterprise.vatPayableForClosedPeriod = const Money(123400);
        final bloc = SimulationBloc(
          saveStorage: SaveStorage(useInMemoryOnly: true),
          tickerStream: const Stream.empty(),
          initialSimulation: sim,
        );
        addTearDown(bloc.close);

        await tester.pumpWidget(
          BlocProvider<SimulationBloc>.value(
            value: bloc,
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const PayrollTaxesPage(embedded: true),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.textContaining('1\u00A0234,00\u00A0Br'), findsOneWidget);
        expect(find.textContaining('4\u00A0029,68'), findsNothing);
        expect(find.text('Оценка по эталону'), findsNothing);
      },
    );

    testWidgets('StepperField supports direct keyboard input dialog on tap', (
      tester,
    ) async {
      num currentVal = 295;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) => Center(
                child: StepperField(
                  value: currentVal,
                  min: 0,
                  max: 1000,
                  step: 5,
                  unit: 'шт.',
                  onChanged: (v) => setState(() => currentVal = v),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('295\u00A0шт.'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('stepper_direct_input_field')),
        '187',
      );
      await tester.tap(find.byKey(const Key('stepper_direct_input_submit')));
      await tester.pumpAndSettle();

      expect(currentVal, 187);
      expect(find.text('187\u00A0шт.'), findsOneWidget);
    });

    testWidgets(
      'Production match-demand, Purchases top order + OrderSheet presets, Staff & Finance top buttons',
      (tester) async {
        setViewport(tester, const Size(1440, 900));
        final storage = SaveStorage(useInMemoryOnly: true);
        final sim = Simulation.fromPreset(
          seed: 42,
          settings: SimSettings.realistic(),
        );
        sim.runDays(3);
        final bloc = SimulationBloc(
          saveStorage: storage,
          tickerStream: const Stream.empty(),
          initialSimulation: sim,
        );
        addTearDown(bloc.close);

        await tester.pumpWidget(
          BlocProvider<SimulationBloc>.value(
            value: bloc,
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const ManagementPage(initialTab: 0),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // 1. Match-all-to-demand button works
        final matchAllBtn = find.byKey(
          const Key('production_match_all_demand_btn'),
        );
        expect(matchAllBtn, findsOneWidget);
        await tester.tap(matchAllBtn);
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('desktop_mgmt_apply_btn')), findsOneWidget);
        final applyBtn = tester.widget<ButtonStyleButton>(
          find.byKey(const Key('desktop_mgmt_apply_btn')),
        );
        expect(applyBtn.onPressed, isNotNull);

        // 2. Purchases tab shows top Order button without scrolling + quick presets in OrderSheet
        await tester.tap(find.byKey(const Key('mgmt_desktop_tab_2')));
        await tester.pumpAndSettle();
        final topOrderBtn = find.byKey(const Key('order_material_button'));
        expect(topOrderBtn, findsOneWidget);
        await tester.tap(topOrderBtn);
        await tester.pumpAndSettle();

        expect(find.byType(OrderSheet), findsOneWidget);
        expect(find.byKey(const Key('order_preset_7d')), findsOneWidget);
        await tester.tap(find.byKey(const Key('order_preset_7d')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('adaptive_dialog_close_btn')));
        await tester.pumpAndSettle();

        // 3. Staff & Finance action buttons are immediately visible without scroll
        await tester.tap(find.byKey(const Key('mgmt_desktop_tab_3')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('hire_staff_button')), findsOneWidget);
        expect(find.byKey(const Key('fire_staff_button')), findsOneWidget);

        await tester.tap(find.byKey(const Key('mgmt_desktop_tab_5')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('take_loan_button')), findsOneWidget);
        expect(find.byKey(const Key('repay_loan_button')), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'E10 Cash Gap modal shows 7-day payments, minCash and clear supplier refusal wording',
      (tester) async {
        setViewport(tester, const Size(1440, 900));
        final sim = createSimulationForCase(
          CasesCatalog.case04Crisis,
          seed: 42,
        );
        sim.runDays(
          1,
        ); // Jan 2 -> Case 4 has overdue supplier + Jan 5 rent/loan gap
        final e10 = EventsCatalog.e10CashGap;
        final event = GameEvent(
          id: e10.id,
          title: e10.title,
          description: e10.buildDescription(sim.enterprise),
          category: e10.category.name,
          lessonId: e10.lessonId,
          severity: e10.severity.name,
          defaultChoiceId: e10.defaultChoiceId,
          keyFigures: {
            for (final kf in e10.keyFigures)
              kf.label: kf.computeValue(sim.enterprise),
          },
          choices: e10.choices
              .map(
                (c) => GameEventChoice(
                  id: c.id,
                  text: c.title,
                  description: c.description,
                  costHint: c.costHint,
                  risk: c.risk.description,
                  explanation: c.explanation,
                ),
              )
              .toList(),
        );
        final bloc = SimulationBloc(
          initialSimulation: sim,
          saveStorage: SaveStorage(useInMemoryOnly: true),
          tickerStream: const Stream.empty(),
        );
        addTearDown(bloc.close);

        await tester.pumpWidget(
          BlocProvider<SimulationBloc>.value(
            value: bloc,
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: EconomicEventPage(event: event),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('event_cash_gap_payments_card')),
          findsOneWidget,
        );
        expect(find.text('Платежи в ближайшие 7 дней'), findsOneWidget);
        expect(find.textContaining('Дата вероятного разрыва'), findsOneWidget);
        expect(find.textContaining('Денежный эффект:'), findsNothing);
        // мин. деньги visible when cash dips below 0 on Do Nothing / options
        final forecasts = EventForecastHelper.forecastAllChoices(
          simulation: sim,
          event: event,
        );
        expect(forecasts['D']!.minCash < Money.zero, isTrue);
        expect(find.textContaining('мин.', findRichText: true), findsWidgets);
        // Uncertainty footnote shown once, not repeated 4 times
        expect(
          find.text(
            'Вилка ±15% (оценка до 50 Br) · возможны рыночные колебания',
          ),
          findsOneWidget,
        );

        // DecisionResultPage refusal wording replaces "запасной сценарий"
        const failedForecast = EventChoiceForecast(
          choiceId: 'B',
          revenueNet: Money(2495722),
          rawMaterialsCost: Money(1040980),
          otherExpenses: Money(2228620),
          incomeTax: Money.zero,
          netProfit: Money(-773878),
          endCash: Money(1564420),
          minCash: Money(-450000),
          bankruptcyOccurred: false,
          successProbability: 0.60,
          probabilisticSuccess: false,
        );
        final comparison = EventComparisonResult(
          event: event,
          selectedChoiceId: 'B',
          beforeEvent: failedForecast,
          withoutDecision: failedForecast,
          withDecision: failedForecast,
        );

        await tester.pumpWidget(
          BlocProvider<SimulationBloc>.value(
            value: bloc,
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: DecisionResultPage(result: comparison),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Договориться не удалось'), findsOneWidget);
        expect(
          find.textContaining(
            'Поставщик муки отказал в предоставлении отсрочки',
          ),
          findsOneWidget,
        );
        expect(find.textContaining('запасной сценарий'), findsNothing);
        expect(
          find.text('Бесплатно, если поставщик согласится.'),
          findsNothing,
        );
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Scaled 1920x1080 & 2560x1440 windows remain clickable across entire screen and apply production changes cleanly',
      (tester) async {
        setViewport(tester, const Size(1920, 1080));
        final storage = SaveStorage(useInMemoryOnly: true);
        final sim = Simulation.fromPreset(seed: 42);
        sim.runDays(2);
        final bloc = SimulationBloc(
          initialSimulation: sim,
          saveStorage: storage,
          tickerStream: const Stream.empty(),
        );
        final bookCubit = BookProgressCubit(saveStorage: storage);
        final router = createAppRouter(
          initialLocation: AppRoutePaths.management,
        );
        addTearDown(bloc.close);
        addTearDown(bookCubit.close);

        await tester.pumpWidget(
          EconomicLabApp(
            router: router,
            simulationBloc: bloc,
            bookProgressCubit: bookCubit,
            saveStorage: storage,
          ),
        );
        await tester.pumpAndSettle();

        // Подтверждаем, что кнопка Применить находится справа внизу (в зоне > width/scale)
        final applyFinder = find.byKey(const Key('desktop_mgmt_apply_btn'));
        expect(applyFinder, findsOneWidget);
        final applyCenter = tester.getCenter(applyFinder);
        expect(applyCenter.dx, greaterThan(1400));
        expect(applyCenter.dy, greaterThan(950));

        // 1. Меняем выпуск батона через кнопку "= Спрос (280)" (или вводим через StepperField)
        await tester.tap(find.text('295\u00A0шт.'));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('stepper_direct_input_field')),
          '150',
        );
        await tester.tap(find.byKey(const Key('stepper_direct_input_submit')));
        await tester.pumpAndSettle();
        expect(find.text('150\u00A0шт.'), findsOneWidget);

        // 2. Плавное перетаскивание слайдера (debounce не должен ломаться/падать)
        final sliderFinder = find.byType(Slider).first;
        await tester.drag(sliderFinder, const Offset(40, 0));
        await tester.pump(const Duration(milliseconds: 50));
        await tester.pump(const Duration(milliseconds: 220));
        await tester.pumpAndSettle();

        // Ставим ровно 150 для предсказуемой проверки применения
        await tester.tap(
          find.byType(StepperField).first.evaluate().isNotEmpty
              ? find.textContaining('\u00A0шт.').first
              : find.text('150\u00A0шт.'),
        );
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('stepper_direct_input_field')),
          '150',
        );
        await tester.tap(find.byKey(const Key('stepper_direct_input_submit')));
        await tester.pumpAndSettle();

        // 3. Кликаем «Применить со следующего дня» на 1920x1080 (ранее было некликабельно!)
        await tester.tap(applyFinder);
        await tester.pumpAndSettle();

        expect(
          sim.pendingDecisions.any(
            (d) =>
                d is SetProductionPlan &&
                d.productId == 'baton' &&
                d.dailyQuantity == 150,
          ),
          isTrue,
        );
        // Значение на карточке НЕ сбрасывается назад на 295, а показывает 150 и статус очереди
        expect(find.text('150\u00A0шт.'), findsOneWidget);
        expect(find.textContaining('На след. цикл: 150 шт.'), findsOneWidget);

        // 4. Также проверяем клик на правый верхний угол на 2560x1440 (1.35x)
        tester.view.physicalSize = const Size(2560, 1440);
        await tester.pumpAndSettle();
        final helpFinder = find.byKey(const Key('top_bar_help_btn'));
        final helpCenter = tester.getCenter(helpFinder);
        expect(helpCenter.dx, greaterThan(2200));
        await tester.tap(helpFinder);
        await tester.pumpAndSettle();
        expect(find.text('Горячие клавиши и масштаб'), findsOneWidget);
        await tester.tap(find.byIcon(Icons.close).first);
        await tester.pumpAndSettle();

        // После прохождения 2 шагов (сегодня + завтра) план реально применяется к выпуску
        sim.runDays(2);
        expect(sim.enterprise.productionPlan['baton'], 150);
        expect(sim.enterprise.lastDailyProduction['baton'], 150);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
