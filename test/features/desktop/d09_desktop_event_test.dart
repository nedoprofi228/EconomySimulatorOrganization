import 'package:economic_lab/app/theme/app_theme.dart';
import 'package:economic_lab/core/storage/save_storage.dart';
import 'package:economic_lab/engine/events/catalog/events_catalog.dart';
import 'package:economic_lab/engine/model/game_event.dart';
import 'package:economic_lab/engine/money.dart';
import 'package:economic_lab/engine/settings/sim_settings.dart';
import 'package:economic_lab/engine/simulation.dart';
import 'package:economic_lab/features/events/models/event_forecast.dart';
import 'package:economic_lab/features/events/view/decision_result_page.dart';
import 'package:economic_lab/features/events/view/economic_event_page.dart';
import 'package:economic_lab/features/events/widgets/desktop_event_modal.dart';
import 'package:economic_lab/features/events/widgets/event_choice_card.dart';
import 'package:economic_lab/features/events/widgets/lesson_side_sheet.dart';
import 'package:economic_lab/features/simulation/bloc/simulation_bloc.dart';
import 'package:flutter/material.dart' hide Simulation;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

GameEvent _buildE01Event(Simulation sim) {
  final e01 = EventsCatalog.e01FlourPrice;
  return GameEvent(
    id: e01.id,
    title: e01.title,
    description: e01.buildDescription(sim.enterprise),
    category: e01.category.name,
    lessonId: e01.lessonId,
    severity: e01.severity.name,
    defaultChoiceId: e01.defaultChoiceId,
    keyFigures: const {
      'Цена муки': '1,15 → 1,50 Br/кг',
      'Запас муки': '4 дня (360 кг)',
    },
    choices: e01.choices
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
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('D09: Desktop Event Modal, Uncertainty Fork & LessonSideSheet', () {
    test('EventChoiceCard uncertainty range rounds bounds to 50 Br', () {
      expect(
        EventChoiceCard.roundTo50Br(const Money(197500)),
        const Money(200000),
      );
      expect(
        EventChoiceCard.roundTo50Br(const Money(172000)),
        const Money(170000),
      );
      expect(
        EventChoiceCard.roundTo50Br(const Money(-112000)),
        const Money(-110000),
      );

      final (low, high) = EventChoiceCard.profitUncertaintyRange(
        const Money(200000), // 2 000 Br: +-15% -> 1 700 .. 2 300 Br
      );
      expect(low, const Money(170000));
      expect(high, const Money(230000));

      // Малые значения расширяются минимум на 50 Br от центра
      final (smallLow, smallHigh) = EventChoiceCard.profitUncertaintyRange(
        const Money(10000), // 100 Br
      );
      expect(smallLow < smallHigh, isTrue);
      expect(smallLow.kopecks % 5000, 0);
      expect(smallHigh.kopecks % 5000, 0);
    });

    testWidgets(
      '1440x900 textbook renders DesktopEventModal, exact forecasts and 520px LessonSideSheet',
      (tester) async {
        tester.view.physicalSize = const Size(1440, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final sim = Simulation.fromPreset(
          seed: 42,
          settings: SimSettings.defaults(),
          registerEvents: true,
        );
        final bloc = SimulationBloc(
          initialSimulation: sim,
          saveStorage: SaveStorage(useInMemoryOnly: true),
          tickerStream: const Stream.empty(),
        );
        addTearDown(bloc.close);

        final event = _buildE01Event(sim);

        await tester.pumpWidget(
          BlocProvider<SimulationBloc>.value(
            value: bloc,
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: EconomicEventPage(event: event),
            ),
          ),
        );
        await tester.pump();
        await tester.pumpAndSettle();

        expect(find.byType(DesktopEventModal), findsOneWidget);
        expect(find.text('Экономическое событие'), findsOneWidget);
        expect(
          find.byKey(const Key('desktop_event_lesson_card')),
          findsOneWidget,
        );
        expect(
          find.text('Ключевые цифры'),
          findsNothing,
        ); // заголовок карточки:
        expect(find.text('Важные цифры'), findsOneWidget);
        expect(find.byType(LessonSideSheet), findsNothing);
        // В режиме По методичке — точный прогноз и сравнение
        expect(find.textContaining('Вилка ±15%'), findsNothing);

        // Выбираем вариант B перед открытием шторки урока
        await tester.ensureVisible(
          find.text('Поднять цены на 8% на все продукты'),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Поднять цены на 8% на все продукты'));
        await tester.pumpAndSettle();

        // Открываем боковой урок 520px
        await tester.tap(
          find.byKey(const Key('desktop_event_open_lesson_btn')),
        );
        await tester.pumpAndSettle();

        final sheetFinder = find.byType(LessonSideSheet);
        expect(sheetFinder, findsOneWidget);
        expect(tester.getSize(sheetFinder).width, closeTo(520.0, 0.5));
        expect(find.text('Вернуться к решению'), findsOneWidget);

        // Закрываем шторку — выбранный вариант B сохраняется
        await tester.tap(find.byKey(const Key('lesson_side_sheet_close_btn')));
        await tester.pumpAndSettle();
        expect(find.byType(LessonSideSheet), findsNothing);

        final cardB = tester.widget<EventChoiceCard>(
          find.ancestor(
            of: find.text('Поднять цены на 8% на все продукты'),
            matching: find.byType(EventChoiceCard),
          ),
        );
        expect(cardB.isSelected, isTrue);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      '1440x900 realistic mode shows uncertainty range rounded to 50 Br instead of exact spoiler',
      (tester) async {
        tester.view.physicalSize = const Size(1440, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final sim = Simulation.fromPreset(
          seed: 42,
          settings: SimSettings.realistic(),
          registerEvents: true,
        );
        final bloc = SimulationBloc(
          initialSimulation: sim,
          saveStorage: SaveStorage(useInMemoryOnly: true),
          tickerStream: const Stream.empty(),
        );
        addTearDown(bloc.close);

        final event = _buildE01Event(sim);

        await tester.pumpWidget(
          BlocProvider<SimulationBloc>.value(
            value: bloc,
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: EconomicEventPage(event: event),
            ),
          ),
        );
        await tester.pump();
        await tester.pumpAndSettle();

        expect(find.byType(DesktopEventModal), findsOneWidget);
        expect(find.textContaining('Вилка ±15%'), findsWidgets);
        // Точного спойлера «Выгоднее на +...» в реалистичном режиме нет
        expect(find.textContaining('Выгоднее на +'), findsNothing);
        // Отображается диапазон « – »
        expect(find.textContaining(' – '), findsWidgets);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      '1440x900 DecisionResultPage renders 2-column layout and supports LessonSideSheet',
      (tester) async {
        tester.view.physicalSize = const Size(1440, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final sim = Simulation.fromPreset(seed: 42, registerEvents: true);
        final bloc = SimulationBloc(
          initialSimulation: sim,
          saveStorage: SaveStorage(useInMemoryOnly: true),
          tickerStream: const Stream.empty(),
        );
        addTearDown(bloc.close);

        const fBefore = EventChoiceForecast(
          choiceId: 'before',
          revenueNet: Money(3653500),
          rawMaterialsCost: Money(830100),
          otherExpenses: Money(2489700),
          incomeTax: Money(66700),
          netProfit: Money(267000),
          endCash: Money(2168900),
          bankruptcyOccurred: false,
        );
        const fWithout = EventChoiceForecast(
          choiceId: 'A',
          revenueNet: Money(3653500),
          rawMaterialsCost: Money(916900),
          otherExpenses: Money(2489700),
          incomeTax: Money(49400),
          netProfit: Money(197500),
          endCash: Money(2099400),
          bankruptcyOccurred: false,
        );
        const fWith = EventChoiceForecast(
          choiceId: 'B',
          revenueNet: Money(3580800),
          rawMaterialsCost: Money(836100),
          otherExpenses: Money(2466000),
          incomeTax: Money(55700),
          netProfit: Money(223000),
          endCash: Money(2124900),
          bankruptcyOccurred: false,
        );
        final comparison = EventComparisonResult(
          event: _buildE01Event(sim),
          selectedChoiceId: 'B',
          beforeEvent: fBefore,
          withoutDecision: fWithout,
          withDecision: fWith,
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

        expect(
          find.byKey(const Key('desktop_decision_result_modal')),
          findsOneWidget,
        );
        expect(find.text('Результат решения'), findsOneWidget);
        expect(find.text('Сравнение за 30 дней'), findsOneWidget);
        expect(find.text('Выводы и последствия'), findsOneWidget);
        expect(find.text('Как посчитано'), findsOneWidget);
        expect(
          find.byKey(const Key('decision_result_management_button')),
          findsOneWidget,
        );
        expect(find.text('Продолжить симуляцию ×8'), findsOneWidget);

        await tester.tap(find.text('Урок рядом →'));
        await tester.pumpAndSettle();
        expect(find.byType(LessonSideSheet), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      '800x600 mobile keeps mobile EconomicEventPage without desktop modal',
      (tester) async {
        tester.view.physicalSize = const Size(800, 600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final sim = Simulation.fromPreset(seed: 42, registerEvents: true);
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
              home: EconomicEventPage(event: _buildE01Event(sim)),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(DesktopEventModal), findsNothing);
        expect(find.text('Выберите действие'), findsOneWidget);
      },
    );
  });
}
