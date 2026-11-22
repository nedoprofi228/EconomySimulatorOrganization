import 'package:economic_lab/app/theme/app_theme.dart';
import 'package:economic_lab/core/storage/save_storage.dart';
import 'package:economic_lab/engine/calendar.dart';
import 'package:economic_lab/engine/decisions/decision.dart';
import 'package:economic_lab/engine/simulation.dart';
import 'package:economic_lab/features/settings/view/settings_page.dart';
import 'package:economic_lab/features/simulation/bloc/simulation_bloc.dart';
import 'package:flutter/material.dart' hide Simulation;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('SettingsPage Tests (T33, N11)', () {
    late SaveStorage storage;
    late SimulationBloc simBloc;

    setUp(() {
      storage = SaveStorage(useInMemoryOnly: true);
      simBloc = SimulationBloc(
        saveStorage: storage,
        tickerStream: const Stream.empty(),
      );
    });

    tearDown(() async {
      await simBloc.close();
    });

    Widget buildTestWidget() {
      return MaterialApp(
        theme: AppTheme.lightTheme,
        home: BlocProvider<SimulationBloc>.value(
          value: simBloc,
          child: const SettingsPage(),
        ),
      );
    }

    testWidgets('renders all 9 sections and warning banner', (tester) async {
      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      expect(find.text('Настройки'), findsOneWidget);
      expect(find.text('Параметры учебной модели'), findsOneWidget);
      expect(
        find.text(
          'Изменение во время игры действует со следующего дня и записывается в историю решений.',
        ),
        findsOneWidget,
      );

      // Проверка наличия секций по §10
      expect(find.text('Время'), findsOneWidget);
      expect(find.text('Симуляция'), findsOneWidget);
      expect(find.text('Валюта'), findsOneWidget);
      expect(find.text('Налоги'), findsOneWidget);
      expect(find.text('Зарплата и ФОТ'), findsOneWidget);
      expect(find.text('Амортизация'), findsOneWidget);
      expect(find.text('Учёт'), findsOneWidget);
      expect(find.text('Финансы'), findsOneWidget);
      expect(find.text('Кризис'), findsOneWidget);

      // Секция «Налоги» открыта по умолчанию (макет N11)
      expect(find.text('НДС'), findsOneWidget);
      expect(find.text('Ставки НДС'), findsOneWidget);
      expect(find.text('Отчётный период'), findsOneWidget);
      expect(find.text('День уплаты'), findsOneWidget);
      expect(find.text('Налог на прибыль'), findsOneWidget);
    });

    testWidgets('toggling accordion section expands/collapses content', (
      tester,
    ) async {
      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      // Секция «Время» свернута
      expect(find.text('Длительность дня при ×1'), findsNothing);

      // Кликаем по «Время»
      await tester.tap(find.text('Время'));
      await tester.pumpAndSettle();

      expect(find.text('Длительность дня при ×1'), findsOneWidget);
      expect(find.text('Автопауза на событиях'), findsOneWidget);

      // Кликаем повторно для сворачивания
      await tester.tap(find.text('Время'));
      await tester.pumpAndSettle();

      expect(find.text('Длительность дня при ×1'), findsNothing);
    });

    testWidgets(
      'modifying setting in active simulation submits ChangeSetting decision',
      (tester) async {
        // Запускаем симуляцию
        final sim = Simulation.fromPreset();
        simBloc = SimulationBloc(
          saveStorage: storage,
          tickerStream: const Stream.empty(),
          initialSimulation: sim,
        );

        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        // Нажимаем свитч НДС
        final vatSwitch = find.byType(Switch).first;
        await tester.tap(vatSwitch);
        await tester.pumpAndSettle();

        // Проверяем, что в блоке и симуляции появилось решение ChangeSetting
        expect(sim.decisions.length, 1);
        final decision = sim.decisions.first;
        expect(decision, isA<ChangeSetting>());
        final change = decision as ChangeSetting;
        expect(change.path, 'tax.isVatEnabled');
        expect(change.value, false);
        expect(change.date, const SimDate(2026, 1, 1));

        // Проверяем появление снэкбара
        expect(
          find.text('Параметр обновлён. Вступит в силу со следующего дня.'),
          findsOneWidget,
        );
      },
    );
  });
}
