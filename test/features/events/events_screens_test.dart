import 'package:flutter/material.dart' hide Simulation;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:economic_lab/app/theme/app_theme.dart';
import 'package:economic_lab/core/format/money_format.dart';
import 'package:economic_lab/core/storage/save_storage.dart';
import 'package:economic_lab/engine/events/catalog/events_catalog.dart';
import 'package:economic_lab/engine/model/game_event.dart';
import 'package:economic_lab/engine/money.dart';
import 'package:economic_lab/engine/simulation.dart';
import 'package:economic_lab/features/events/models/event_forecast.dart';
import 'package:economic_lab/features/events/view/decision_result_page.dart';
import 'package:economic_lab/features/events/view/economic_event_page.dart';
import 'package:economic_lab/features/events/widgets/decision_comparison_table.dart';
import 'package:economic_lab/features/events/widgets/event_choice_card.dart';
import 'package:economic_lab/features/events/widgets/event_key_figures_card.dart';
import 'package:economic_lab/features/simulation/bloc/simulation_bloc.dart';

void main() {
  group('T42: EventForecastHelper Tests', () {
    late Simulation sim;
    late GameEvent flourEvent;

    setUp(() {
      sim = Simulation.fromPreset(seed: 42, registerEvents: true);
      final e01 = EventsCatalog.e01FlourPrice;
      flourEvent = GameEvent(
        id: e01.id,
        title: e01.title,
        description: e01.buildDescription(sim.enterprise),
        category: e01.category.name,
        lessonId: e01.lessonId,
        severity: e01.severity.name,
        keyFigures: {
          for (final kf in e01.keyFigures)
            kf.label: kf.computeValue(sim.enterprise),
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
        defaultChoiceId: e01.defaultChoiceId,
        pauseRequired: true,
      );
    });

    test(
      'forecastChoice runs 30 days and respects accounting P&L equation',
      () {
        final initialHash = sim.stateHash;
        final f = EventForecastHelper.forecastChoice(
          simulation: sim,
          eventId: flourEvent.id,
          choiceId: 'A',
          days: 30,
        );

        // Исходный объект Simulation полностью неизменен (детерминизм)
        expect(sim.stateHash, equals(initialHash));

        // Показатели сформированы
        expect(f.choiceId, equals('A'));
        expect(f.revenueNet > Money.zero, isTrue);
        expect(f.rawMaterialsCost > Money.zero, isTrue);
        expect(f.endCash > Money.zero, isTrue);

        // Формула ОПиУ: выручка - сырьё - прочие - налог == чистая прибыль
        final calcProfit =
            f.revenueNet - f.rawMaterialsCost - f.otherExpenses - f.incomeTax;
        expect(f.netProfit, equals(calcProfit));
      },
    );

    test('forecastAllChoices returns forecasts for all event choices', () {
      final forecasts = EventForecastHelper.forecastAllChoices(
        simulation: sim,
        event: flourEvent,
        days: 30,
      );

      expect(forecasts.length, equals(flourEvent.choices.length));
      for (final choice in flourEvent.choices) {
        expect(forecasts.containsKey(choice.id), isTrue);
        expect(forecasts[choice.id]!.choiceId, equals(choice.id));
      }
    });

    test(
      'computeComparison compares beforeEvent, withoutDecision and withDecision',
      () {
        final comparison = EventForecastHelper.computeComparison(
          simulation: sim,
          event: flourEvent,
          selectedChoiceId: 'B',
          days: 30,
        );

        expect(comparison.event.id, equals(flourEvent.id));
        expect(comparison.selectedChoiceId, equals('B'));
        expect(
          comparison.withoutDecision.choiceId,
          equals(flourEvent.defaultChoiceId),
        );
        expect(comparison.withDecision.choiceId, equals('B'));

        // Разница прибыли
        final expectedDelta =
            comparison.withDecision.netProfit -
            comparison.withoutDecision.netProfit;
        expect(comparison.deltaVsDefaultNetProfit, equals(expectedDelta));
      },
    );
  });

  group('T42: Event Widgets Tests', () {
    testWidgets('EventKeyFiguresCard displays labels and values', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const Scaffold(
            body: EventKeyFiguresCard(
              keyFigures: {
                'Цена муки': '1,15 → 1,50 Br/кг',
                'Прямые затраты на батон': '0,59 → 0,68 Br',
                'Запас муки': '4 дня',
              },
            ),
          ),
        ),
      );

      expect(find.text('Важные цифры'), findsOneWidget);
      expect(find.text('Цена муки'), findsOneWidget);
      expect(find.text('1,15 → 1,50 Br/кг'), findsOneWidget);
      expect(find.text('Прямые затраты на батон'), findsOneWidget);
      expect(find.text('0,59 → 0,68 Br'), findsOneWidget);
      expect(find.text('Запас муки'), findsOneWidget);
      expect(find.text('4 дня'), findsOneWidget);
    });

    testWidgets(
      'EventChoiceCard renders radio, title, description and forecast',
      (tester) async {
        var tapped = false;
        const choice = GameEventChoice(
          id: 'A',
          text: 'Повысить цены на 8%',
          description: 'Прогноз учитывает снижение спроса',
          costHint: 'Спрос −12%',
        );

        const forecast = EventChoiceForecast(
          choiceId: 'A',
          revenueNet: Money(3500000),
          rawMaterialsCost: Money(800000),
          otherExpenses: Money(2400000),
          incomeTax: Money(50000),
          netProfit: Money(250000),
          endCash: Money(2100000),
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
                onTap: () => tapped = true,
              ),
            ),
          ),
        );

        expect(find.text('Повысить цены на 8%'), findsOneWidget);
        expect(find.text('Прогноз учитывает снижение спроса'), findsOneWidget);
        expect(find.textContaining('Прибыль ≈'), findsOneWidget);
        expect(find.textContaining('Деньги ≈'), findsOneWidget);
        expect(find.byIcon(Icons.radio_button_checked), findsOneWidget);

        await tester.tap(find.byType(EventChoiceCard));
        expect(tapped, isTrue);
      },
    );

    testWidgets(
      'DecisionComparisonTable renders all 5 indicators and columns',
      (tester) async {
        const f1 = EventChoiceForecast(
          choiceId: 'before',
          revenueNet: Money(3653500),
          rawMaterialsCost: Money(830100),
          otherExpenses: Money(2489700),
          incomeTax: Money(66700),
          netProfit: Money(267000),
          endCash: Money(2168900),
          bankruptcyOccurred: false,
        );

        const f2 = EventChoiceForecast(
          choiceId: 'A',
          revenueNet: Money(3653500),
          rawMaterialsCost: Money(916900),
          otherExpenses: Money(2489700),
          incomeTax: Money(49400),
          netProfit: Money(197500),
          endCash: Money(2099400),
          bankruptcyOccurred: false,
        );

        const f3 = EventChoiceForecast(
          choiceId: 'B',
          revenueNet: Money(3580800),
          rawMaterialsCost: Money(836100),
          otherExpenses: Money(2466000),
          incomeTax: Money(55700),
          netProfit: Money(223000),
          endCash: Money(2124900),
          bankruptcyOccurred: false,
        );

        const event = GameEvent(
          id: 'E01_test',
          title: 'Тест',
          description: 'Описание',
          defaultChoiceId: 'A',
        );

        const comparison = EventComparisonResult(
          event: event,
          selectedChoiceId: 'B',
          beforeEvent: f1,
          withoutDecision: f2,
          withDecision: f3,
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: const Scaffold(
              body: DecisionComparisonTable(comparison: comparison),
            ),
          ),
        );

        expect(find.text('Сравнение за 30 дней'), findsOneWidget);
        expect(find.text('Выручка без НДС'), findsOneWidget);
        expect(find.text('Затраты на сырьё'), findsOneWidget);
        expect(find.text('Прочие расходы'), findsOneWidget);
        expect(find.text('Чистая прибыль'), findsOneWidget);
        expect(find.text('Деньги на конец месяца'), findsOneWidget);
        expect(find.text(formatMoney(f1.revenueNet)), findsNWidgets(2));
        expect(find.text(formatMoney(f3.revenueNet)), findsOneWidget);
      },
    );
  });

  group('T42: Full Screens Tests', () {
    late SimulationBloc bloc;

    setUp(() {
      bloc = SimulationBloc(saveStorage: SaveStorage(useInMemoryOnly: true));
      bloc.add(const GameStarted(seed: 42, registerEvents: true));
    });

    tearDown(() {
      bloc.close();
    });

    testWidgets(
      'EconomicEventPage renders header, choices, and allows selection',
      (tester) async {
        // Подготовим событие
        const event = GameEvent(
          id: 'E01_flour_price',
          title: 'Подорожание муки',
          description: 'Поставщик поднимает цену на муку на 30%.',
          category: 'supply',
          lessonId: 'L01',
          severity: 'warning',
          defaultChoiceId: 'A',
          keyFigures: {'Цена муки': '1,15 → 1,50 Br/кг'},
          choices: [
            GameEventChoice(
              id: 'A',
              text: 'Принять новую цену',
              description: 'Закупать по 1,50 Br',
            ),
            GameEventChoice(
              id: 'B',
              text: 'Поднять цены на 8%',
              description: 'Компенсировать затраты',
            ),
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

        // Ждём расчёт прогнозов в postFrameCallback
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        expect(find.text('Экономическое событие'), findsOneWidget);
        expect(
          find.text('Подорожание муки'),
          findsNWidgets(2),
        ); // в баннере и заголовке
        expect(find.text('Цена муки'), findsOneWidget);
        expect(find.text('1,15 → 1,50 Br/кг'), findsOneWidget);
        expect(find.text('Принять новую цену'), findsOneWidget);
        expect(find.text('Поднять цены на 8%'), findsOneWidget);
        expect(find.text('Принять решение'), findsOneWidget);

        // Переключаем выбор на вариант B
        await tester.ensureVisible(find.text('Поднять цены на 8%'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Поднять цены на 8%'));
        await tester.pump();

        final cardB = tester.widget<EventChoiceCard>(
          find.ancestor(
            of: find.text('Поднять цены на 8%'),
            matching: find.byType(EventChoiceCard),
          ),
        );
        expect(cardB.isSelected, isTrue);
      },
    );

    testWidgets('DecisionResultPage displays comparison, impact and formula', (
      tester,
    ) async {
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

      const event = GameEvent(
        id: 'E01_flour_price',
        title: 'Подорожание муки',
        description: 'Поставщик поднимает цену.',
        defaultChoiceId: 'A',
        choices: [
          GameEventChoice(id: 'A', text: 'Принять новую цену'),
          GameEventChoice(
            id: 'B',
            text: 'Поднять цены на 8%',
            description: 'Цены на все продукты повышены на 8%.',
            explanation: 'Более высокая цена может снизить спрос.',
          ),
        ],
      );

      const comparison = EventComparisonResult(
        event: event,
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
            home: const DecisionResultPage(result: comparison),
          ),
        ),
      );

      await tester.pump();

      expect(find.text('Результат решения'), findsOneWidget);
      expect(find.text('Решение применено'), findsOneWidget);
      expect(find.text('Сравнение за 30 дней'), findsOneWidget);
      expect(find.text('Краткосрочно'), findsOneWidget);
      expect(find.text('Долгосрочно'), findsOneWidget);
      expect(find.text('Как посчитано'), findsOneWidget);
      expect(
        find.text('Чистая прибыль = выручка − сырьё − прочие расходы − налог'),
        findsOneWidget,
      );
      expect(
        find.text('Прогноз модели на 30 дней, не гарантия'),
        findsOneWidget,
      );
      expect(find.text('Открыть тему в книге'), findsOneWidget);
      expect(find.text('Продолжить симуляцию ×8'), findsOneWidget);

      // Проверка нажатия кнопки продолжения симуляции
      await tester.ensureVisible(find.text('Продолжить симуляцию ×8'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Продолжить симуляцию ×8'));
      await tester.pump();
      expect(bloc.state.speed, equals(8));
    });
  });
}
