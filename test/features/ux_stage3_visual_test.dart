import 'package:economic_lab/app/theme/app_colors.dart';
import 'package:economic_lab/app/theme/app_theme.dart';
import 'package:economic_lab/core/storage/save_storage.dart';
import 'package:economic_lab/core/widgets/simple_markdown_text.dart';
import 'package:economic_lab/engine/model/game_event.dart';
import 'package:economic_lab/engine/money.dart';
import 'package:economic_lab/features/book/view/lesson_breakdown_page.dart';
import 'package:economic_lab/features/events/models/event_forecast.dart';
import 'package:economic_lab/features/events/view/economic_event_page.dart';
import 'package:economic_lab/features/events/widgets/decision_comparison_table.dart';
import 'package:economic_lab/features/events/widgets/event_choice_card.dart';
import 'package:economic_lab/features/home/widgets/home_dashboard_view.dart';
import 'package:economic_lab/features/simulation/bloc/simulation_bloc.dart';
import 'package:flutter/material.dart' hide Simulation;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_math_fork/flutter_math.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Stage 3 (Fix3): Visual Bug Fixes & Layout Polish', () {
    late SimulationBloc bloc;

    setUp(() {
      bloc = SimulationBloc(saveStorage: SaveStorage(useInMemoryOnly: true));
      bloc.add(const GameStarted());
    });

    tearDown(() async {
      await bloc.close();
    });

    testWidgets(
      'SimpleMarkdownText renders ### headings and `inline code` cleanly',
      (tester) async {
        const raw =
            '### Разбор формулы\nИспользуйте `ОПиУ` и **Баланс** для расчёта.';
        await tester.pumpWidget(
          const MaterialApp(
            home: Scaffold(body: SimpleMarkdownText(text: raw)),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.textContaining('###'), findsNothing);
        expect(find.textContaining('`'), findsNothing);
        expect(find.text('Разбор формулы'), findsOneWidget);
      },
    );

    testWidgets(
      'EventChoiceCard colors negative profit red and shows delta vs default',
      (tester) async {
        const choice = GameEventChoice(
          id: 'A',
          text: 'Срочный ремонт',
          description: 'Мастер сегодня',
        );
        const forecast = EventChoiceForecast(
          choiceId: 'A',
          revenueNet: Money(3500000),
          rawMaterialsCost: Money(1000000),
          otherExpenses: Money(2579732),
          incomeTax: Money.zero,
          netProfit: Money(-79732),
          endCash: Money(3083147),
          bankruptcyOccurred: false,
        );
        const baseline = EventChoiceForecast(
          choiceId: 'B',
          revenueNet: Money(3300000),
          rawMaterialsCost: Money(950000),
          otherExpenses: Money(2579218),
          incomeTax: Money.zero,
          netProfit: Money(-229218),
          endCash: Money(2891945),
          bankruptcyOccurred: false,
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: EventChoiceCard(
                choice: choice,
                isSelected: true,
                forecast: forecast,
                defaultForecast: baseline,
                onTap: () {},
              ),
            ),
          ),
        );

        expect(find.textContaining('Выгоднее на +'), findsOneWidget);

        // Проверяем, что отрицательная прибыль окрашена в AppColors.danger
        var hasDangerProfitSpan = false;
        for (final rt in tester.widgetList<RichText>(find.byType(RichText))) {
          rt.text.visitChildren((span) {
            if (span is TextSpan &&
                (span.text?.contains('Прибыль ≈') ?? false) &&
                span.style?.color == AppColors.danger) {
              hasDangerProfitSpan = true;
            }
            return true;
          });
        }
        expect(hasDangerProfitSpan, isTrue);
      },
    );

    testWidgets(
      'DecisionComparisonTable renders without overflow on narrow 360dp screen and shows otherIncome row when present',
      (tester) async {
        tester.view.physicalSize = const Size(360, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        const f1 = EventChoiceForecast(
          choiceId: 'before',
          revenueNet: Money(3571116),
          rawMaterialsCost: Money(1048581),
          otherExpenses: Money(2265048),
          incomeTax: Money.zero,
          netProfit: Money(257487),
          endCash: Money(3682593),
          bankruptcyOccurred: false,
        );
        const f3 = EventChoiceForecast(
          choiceId: 'C',
          revenueNet: Money(3100000),
          rawMaterialsCost: Money(950000),
          otherExpenses: Money(5177647),
          otherIncome: Money(250000),
          incomeTax: Money.zero,
          netProfit: Money(-2777647),
          endCash: Money(31875),
          bankruptcyOccurred: false,
        );
        const comparison = EventComparisonResult(
          event: GameEvent(
            id: 'E04_oven_breakdown',
            title: 'Поломка печи',
            description: 'Тест',
            defaultChoiceId: 'B',
          ),
          selectedChoiceId: 'C',
          beforeEvent: f1,
          withoutDecision: f1,
          withDecision: f3,
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: const Scaffold(
              body: SingleChildScrollView(
                child: DecisionComparisonTable(comparison: comparison),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Прочие доходы'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'EconomicEventPage long lesson link does not overflow on 360dp phone',
      (tester) async {
        tester.view.physicalSize = const Size(360, 780);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        const event = GameEvent(
          id: 'E04_oven_breakdown',
          title: 'Поломка печи',
          description: 'Печь остановилась.',
          category: 'equipment',
          lessonId: 'L04',
          defaultChoiceId: 'B',
          choices: [
            GameEventChoice(id: 'A', text: 'Срочный ремонт'),
            GameEventChoice(id: 'B', text: 'Обычный ремонт'),
          ],
        );

        await tester.pumpWidget(
          BlocProvider<SimulationBloc>.value(
            value: bloc,
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const EconomicEventPage(event: event),
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 20));

        expect(
          find.textContaining('Разобраться в теме: Основные средства'),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
      },
    );

    testWidgets('LessonBreakdownPage renders variable symbols via Math.tex', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const LessonBreakdownPage(lessonId: 'L07'),
        ),
      );
      await tester.pumpAndSettle();

      // Сырой LaTeX символ не должен отображаться как обычный текст
      expect(find.textContaining(r'\Pi_{'), findsNothing);
      expect(find.byType(Math), findsWidgets);
    });

    testWidgets(
      'HomeDashboardView renders 2x2 quick actions and combined enterprise/cash card without overflow on 360dp',
      (tester) async {
        tester.view.physicalSize = const Size(360, 800);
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
              home: Scaffold(
                body: BlocBuilder<SimulationBloc, SimulationState>(
                  builder: (context, state) =>
                      HomeDashboardView(simState: state),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('home_enterprise_card')), findsOneWidget);
        expect(find.text('Деньги на счёте'), findsOneWidget);
        await tester.scrollUntilVisible(
          find.text('Экономическая\nкнига'),
          300,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Экономическая\nкнига'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
      },
    );
  });
}
