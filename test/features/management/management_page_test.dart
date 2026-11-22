import 'package:economic_lab/app/theme/app_theme.dart';
import 'package:economic_lab/core/storage/save_storage.dart';
import 'package:economic_lab/engine/simulation.dart';
import 'package:economic_lab/features/management/view/management_page.dart';
import 'package:economic_lab/features/simulation/bloc/simulation_bloc.dart';
import 'package:flutter/material.dart' hide Simulation;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Widget buildTestApp({
    required SimulationBloc simulationBloc,
    int initialTab = 0,
  }) {
    return MaterialApp(
      theme: AppTheme.lightTheme,
      home: BlocProvider<SimulationBloc>.value(
        value: simulationBloc,
        child: ManagementPage(initialTab: initialTab),
      ),
    );
  }

  group('Management Page Widget Tests (T35, mockups 06 & N15)', () {
    testWidgets('shows empty state when simulation is not initialized', (
      tester,
    ) async {
      final bloc = SimulationBloc(
        saveStorage: SaveStorage(useInMemoryOnly: true),
        tickerStream: const Stream.empty(),
      );
      addTearDown(bloc.close);

      await tester.pumpWidget(buildTestApp(simulationBloc: bloc));
      await tester.pumpAndSettle();

      expect(find.text('Предприятие не запущено'), findsOneWidget);
      expect(find.text('В симулятор'), findsOneWidget);
    });

    testWidgets('renders all components on Production tab (mockup 06)', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final sim = Simulation.fromPreset(seed: 42);
      final bloc = SimulationBloc(
        saveStorage: SaveStorage(useInMemoryOnly: true),
        tickerStream: const Stream.empty(),
        initialSimulation: sim,
      );
      addTearDown(bloc.close);

      await tester.pumpWidget(buildTestApp(simulationBloc: bloc));
      await tester.pumpAndSettle();

      // Шапка
      expect(find.text('Управление предприятием'), findsOneWidget);
      expect(find.textContaining('Успех'), findsOneWidget);

      // Вкладки
      expect(find.text('Производство'), findsOneWidget);
      expect(find.text('Цены'), findsOneWidget);
      expect(find.text('Закупки'), findsOneWidget);
      expect(find.text('Персонал'), findsOneWidget);
      expect(find.text('Оборудование'), findsOneWidget);
      expect(find.text('Финансы'), findsOneWidget);

      // Раздел плана выпуска
      expect(find.text('План выпуска на день'), findsOneWidget);
      expect(find.text('Батон'), findsOneWidget);
      expect(find.text('Булочка'), findsOneWidget);
      expect(find.text('Круассан'), findsOneWidget);

      // Загрузка мощностей
      expect(find.text('Загрузка печи'), findsOneWidget);
      expect(find.text('Загрузка пекарей'), findsOneWidget);

      // Предпросмотр
      expect(find.text('Предпросмотр последствий'), findsOneWidget);
      expect(find.text('30 дней'), findsOneWidget);
      expect(find.text('Маржа на единицу'), findsOneWidget);
      expect(find.text('Чистая прибыль'), findsOneWidget);
      expect(find.text('Деньги на конец периода'), findsOneWidget);

      // Кнопка применения решения (пока неактивна, т.к. изменений нет)
      expect(find.text('Применить со следующего дня'), findsOneWidget);
    });

    testWidgets(
      'modifying production plan enables Apply button and submits decision',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final sim = Simulation.fromPreset(seed: 42);
        final bloc = SimulationBloc(
          saveStorage: SaveStorage(useInMemoryOnly: true),
          tickerStream: const Stream.empty(),
          initialSimulation: sim,
        );
        addTearDown(bloc.close);

        await tester.pumpWidget(buildTestApp(simulationBloc: bloc));
        await tester.pumpAndSettle();

        // Изначально кнопка неактивна
        final applyBtn = tester.widget<ElevatedButton>(
          find.widgetWithText(ElevatedButton, 'Применить со следующего дня'),
        );
        expect(applyBtn.onPressed, isNull);

        // Нажимаем «+» у первого продукта (Батон)
        final plusButtons = find.byIcon(Icons.add_rounded);
        expect(plusButtons, findsWidgets);
        await tester.tap(plusButtons.first);
        await tester.pumpAndSettle();

        // Появился бейдж «1 изменение»
        expect(find.text('1 изменение'), findsOneWidget);
        expect(find.textContaining('Было 295'), findsOneWidget);

        // Теперь кнопка активна
        final applyBtnActive = tester.widget<ElevatedButton>(
          find.widgetWithText(ElevatedButton, 'Применить со следующего дня'),
        );
        expect(applyBtnActive.onPressed, isNotNull);

        // Нажимаем «Применить»
        await tester.tap(
          find.widgetWithText(ElevatedButton, 'Применить со следующего дня'),
        );
        await tester.pumpAndSettle();

        // Проверяем появление снэкбара
        expect(
          find.text('Решения приняты и вступят в силу со следующего дня'),
          findsOneWidget,
        );

        // Проверяем, что в sim.pendingDecisions появилось управленческое решение
        expect(sim.pendingDecisions.length, equals(1));
      },
    );

    testWidgets('renders all components on Prices tab (mockup N15)', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final sim = Simulation.fromPreset(seed: 42);
      final bloc = SimulationBloc(
        saveStorage: SaveStorage(useInMemoryOnly: true),
        tickerStream: const Stream.empty(),
        initialSimulation: sim,
      );
      addTearDown(bloc.close);

      // Запуск сразу со вкладки «Цены»
      await tester.pumpWidget(
        buildTestApp(simulationBloc: bloc, initialTab: 1),
      );
      await tester.pumpAndSettle();

      // Проверяем карточки цен
      expect(find.text('Батон'), findsOneWidget);
      expect(find.text('Булочка'), findsOneWidget);
      expect(find.text('Круассан'), findsOneWidget);

      // Первый продукт (Батон) развёрнут по умолчанию:
      expect(find.text('Новая цена без НДС'), findsOneWidget);
      expect(find.text('Спрос от цены'), findsOneWidget);
      expect(find.textContaining('Эластичность'), findsOneWidget);
      expect(find.text('Маржа на ед.'), findsOneWidget);
      expect(find.text('Маржинальный доход в день'), findsOneWidget);

      // Предпросмотр на вкладке цен
      expect(find.text('Предпросмотр · 30 дней'), findsOneWidget);
      expect(find.text('Выручка без НДС'), findsOneWidget);
      expect(find.text('Маржинальный доход'), findsOneWidget);
      expect(find.text('Оценка модели, не гарантия'), findsOneWidget);

      // Ссылка на учебную книгу
      expect(
        find.textContaining('Ценообразование и эластичность'),
        findsOneWidget,
      );
    });

    testWidgets('modifying price on Prices tab submits SetPrice decision', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final sim = Simulation.fromPreset(seed: 42);
      final bloc = SimulationBloc(
        saveStorage: SaveStorage(useInMemoryOnly: true),
        tickerStream: const Stream.empty(),
        initialSimulation: sim,
      );
      addTearDown(bloc.close);

      await tester.pumpWidget(
        buildTestApp(simulationBloc: bloc, initialTab: 1),
      );
      await tester.pumpAndSettle();

      // Нажимаем «+» у первого продукта (Батон: цена вырастет с 2.10 до 2.20 Br)
      final plusButtons = find.byIcon(Icons.add_rounded);
      await tester.tap(plusButtons.first);
      await tester.pumpAndSettle();

      // Нажимаем «Применить со следующего дня»
      await tester.tap(
        find.widgetWithText(ElevatedButton, 'Применить со следующего дня'),
      );
      await tester.pumpAndSettle();

      expect(sim.pendingDecisions.length, equals(1));
      final dec = sim.pendingDecisions.first;
      expect(dec.runtimeType.toString(), equals('SetPrice'));
    });

    testWidgets(
      'switching to equipment and finance tabs renders their components',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final sim = Simulation.fromPreset(seed: 42);
        final bloc = SimulationBloc(
          saveStorage: SaveStorage(useInMemoryOnly: true),
          tickerStream: const Stream.empty(),
          initialSimulation: sim,
        );
        addTearDown(bloc.close);

        await tester.pumpWidget(buildTestApp(simulationBloc: bloc));
        await tester.pumpAndSettle();

        // Переключаемся на таб «Оборудование» (T37)
        await tester.ensureVisible(find.text('Оборудование'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Оборудование'));
        await tester.pumpAndSettle();

        expect(find.text('Основные средства'), findsOneWidget);
        expect(find.text('Единицы оборудования'), findsOneWidget);

        // Переключаемся на таб «Финансы» (T37)
        await tester.ensureVisible(find.text('Финансы'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Финансы'));
        await tester.pumpAndSettle();

        expect(find.text('Кредитные обязательства'), findsOneWidget);
      },
    );
  });
}
