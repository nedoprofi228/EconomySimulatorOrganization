import 'package:flutter/material.dart' hide Simulation;
import 'package:flutter_test/flutter_test.dart';
import 'package:economic_lab/engine/forecast.dart';
import 'package:economic_lab/engine/simulation.dart';
import 'package:economic_lab/features/scenarios/cubit/scenario_cubit.dart';
import 'package:economic_lab/features/scenarios/cubit/scenario_state.dart';
import 'package:economic_lab/features/scenarios/models/scenario_definition.dart';
import 'package:economic_lab/features/scenarios/view/scenario_analysis_page.dart';

void main() {
  group('ScenarioCubit Unit Tests (T45, ARCHITECTURE §7)', () {
    test(
      'calculateScenarios runs 4 forecasts without mutating simulation state',
      () {
        final sim = Simulation.fromPreset(seed: 42);
        final hashBefore = sim.stateHash();
        final cubit = ScenarioCubit();

        cubit.calculateScenarios(sim);

        expect(cubit.state.status, equals(ScenarioStatus.loaded));
        expect(cubit.state.baselineReport, isNotNull);
        expect(cubit.state.optimisticReport, isNotNull);
        expect(cubit.state.pessimisticReport, isNotNull);
        expect(cubit.state.customReport, isNotNull);
        expect(cubit.state.tableRows.length, equals(4));

        // Проверяем сохранение хэша состояния симуляции
        expect(sim.stateHash(), equals(hashBefore));
      },
    );

    test('selectScenario switches active scenario type', () {
      final sim = Simulation.fromPreset();
      final cubit = ScenarioCubit()..calculateScenarios(sim);

      expect(cubit.state.selectedScenario, equals(ScenarioType.pessimistic));
      cubit.selectScenario(ScenarioType.optimistic);
      expect(cubit.state.selectedScenario, equals(ScenarioType.optimistic));
      expect(cubit.state.activeDefinition.name, equals('Оптимистичный'));
    });

    test(
      'updateCustomModifiers updates custom report and selects custom tab',
      () {
        final sim = Simulation.fromPreset();
        final cubit = ScenarioCubit()..calculateScenarios(sim);

        const newMods = ScenarioModifiers(
          demandChange: 0.10,
          rawMaterialPriceChange: 0.05,
        );
        cubit.updateCustomModifiers(newMods, sim);

        expect(cubit.state.selectedScenario, equals(ScenarioType.custom));
        expect(cubit.state.customModifiers.demandChange, equals(0.10));
        expect(cubit.state.customReport, isNotNull);
        expect(
          cubit.state.activeDefinition.tags.contains('Спрос +10%'),
          isTrue,
        );
      },
    );

    test('resetCustomModifiers resets modifiers to 0%', () {
      final sim = Simulation.fromPreset();
      final cubit = ScenarioCubit()..calculateScenarios(sim);

      cubit.updateCustomModifiers(
        const ScenarioModifiers(demandChange: 0.20),
        sim,
      );
      expect(cubit.state.customModifiers.demandChange, equals(0.20));

      cubit.resetCustomModifiers(sim);
      expect(cubit.state.customModifiers.demandChange, equals(0.0));
      expect(cubit.state.customModifiers.isDefault, isTrue);
    });
  });

  group('Scenario Analysis Widgets & Screen Tests (T45, макет 10)', () {
    testWidgets(
      'ScenarioAnalysisPage renders all required sections and mockup 10 elements',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(430, 932));

        await tester.pumpWidget(
          const MaterialApp(home: ScenarioAnalysisPage()),
        );
        await tester.pumpAndSettle();

        // Заголовок и подзаголовок
        expect(find.text('Сценарный анализ'), findsOneWidget);
        expect(find.text('Пекарня «Успех»'), findsOneWidget);
        expect(find.text('10_scenario_analysis'), findsOneWidget);
        expect(
          find.text('Сравните прибыль и деньги в разных условиях.'),
          findsOneWidget,
        );

        // Вкладки 4 сценариев
        expect(find.text('Базовый'), findsWidgets);
        expect(find.text('Оптимистичный'), findsWidgets);
        expect(find.text('Пессимистичный'), findsWidgets);
        expect(find.text('Свой'), findsWidgets);

        // Теги параметров пессимистичного сценария (по умолчанию выбран)
        expect(find.text('Спрос −15%'), findsOneWidget);
        expect(find.text('Сырьё +10%'), findsOneWidget);

        // Карточка графика чистой прибыли
        expect(find.text('Чистая прибыль'), findsOneWidget);
        expect(find.text('Прогноз'), findsOneWidget);
        expect(find.text('тыс. Br'), findsOneWidget);

        // Таблица сравнения сценариев
        expect(find.text('Сравнение сценариев'), findsOneWidget);
        expect(find.text('Br · за 30 дней'), findsOneWidget);
        expect(find.text('Сценарий'), findsOneWidget);
        expect(find.text('Выручка\nбез НДС'), findsOneWidget);
        expect(find.text('Чистая\nприбыль'), findsOneWidget);
        expect(find.text('Рент.\nпродаж'), findsOneWidget);
        expect(find.text('Деньги\nна конец'), findsOneWidget);
        expect(find.text('Мин.\nостаток\nденег'), findsOneWidget);

        // Карточка предупреждения и дисклеймер
        expect(find.text('Пессимистичный сценарий'), findsOneWidget);
        expect(find.text('Оценка модели, не гарантия'), findsOneWidget);

        // Скроллим вниз и проверяем кнопку настройки своего сценария
        await tester.drag(find.byType(ListView), const Offset(0, -400));
        await tester.pumpAndSettle();
        expect(find.text('Настроить свой сценарий'), findsOneWidget);
      },
    );

    testWidgets('Switching tabs updates tags and insight card', (tester) async {
      await tester.binding.setSurfaceSize(const Size(430, 932));

      await tester.pumpWidget(const MaterialApp(home: ScenarioAnalysisPage()));
      await tester.pumpAndSettle();

      // Тапаем на вкладку «Оптимистичный»
      final optTabFinder = find
          .widgetWithText(GestureDetector, 'Оптимистичный')
          .first;
      await tester.tap(optTabFinder);
      await tester.pumpAndSettle();

      // Теги обновились
      expect(find.text('Спрос +15%'), findsOneWidget);
      expect(find.text('Сырьё −5%'), findsOneWidget);
      expect(find.text('Оптимистичный сценарий'), findsOneWidget);

      // Тапаем на вкладку «Базовый»
      final baseTabFinder = find
          .widgetWithText(GestureDetector, 'Базовый')
          .first;
      await tester.tap(baseTabFinder);
      await tester.pumpAndSettle();

      expect(find.text('Текущие условия'), findsOneWidget);
      expect(find.text('Базовый сценарий'), findsOneWidget);
    });

    testWidgets('Tapping «Настроить свой сценарий» opens CustomScenarioSheet', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(430, 932));

      await tester.pumpWidget(const MaterialApp(home: ScenarioAnalysisPage()));
      await tester.pumpAndSettle();

      // Скроллим вниз и тапаем «Настроить свой сценарий»
      await tester.drag(find.byType(ListView), const Offset(0, -400));
      await tester.pumpAndSettle();

      final buttonFinder = find.text('Настроить свой сценарий');
      await tester.tap(buttonFinder);
      await tester.pumpAndSettle();

      // Открылся bottom sheet
      expect(find.text('Настройка своего сценария'), findsOneWidget);
      expect(find.text('Изменение спроса'), findsOneWidget);
      expect(find.text('Цены на сырьё'), findsOneWidget);
      expect(find.text('Отпускные цены на продукцию'), findsOneWidget);
      expect(
        find.text('Постоянные расходы (аренда, связь и др.)'),
        findsOneWidget,
      );
      expect(find.text('Сбросить'), findsOneWidget);
      expect(find.text('Применить'), findsOneWidget);

      // Тапаем Применить (скроллим к кнопке внутри bottom sheet)
      final applyFinder = find.text('Применить');
      await tester.ensureVisible(applyFinder);
      await tester.tap(applyFinder);
      await tester.pumpAndSettle();

      // Bottom sheet закрылся
      expect(find.text('Настройка своего сценария'), findsNothing);
    });
  });
}
