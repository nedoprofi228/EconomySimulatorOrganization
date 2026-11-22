import 'package:economic_lab/app/theme/app_theme.dart';
import 'package:economic_lab/core/storage/save_storage.dart';
import 'package:economic_lab/engine/simulation.dart';
import 'package:economic_lab/features/saves/view/saves_page.dart';
import 'package:economic_lab/features/simulation/bloc/simulation_bloc.dart';
import 'package:flutter/material.dart' hide Simulation;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('SavesPage Tests (T33, N12)', () {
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
          child: const SavesPage(),
        ),
      );
    }

    testWidgets(
      'renders empty state when no saves exist and has new game button',
      (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        expect(find.text('Сохранения'), findsOneWidget);
        expect(find.text('Автосохранение'), findsOneWidget);
        expect(find.text('Включено'), findsOneWidget);
        expect(find.text('Нет сохранённых игр'), findsOneWidget);
        expect(find.text('+ Новая игра'), findsOneWidget);
      },
    );

    testWidgets('renders autosave slot and manual slot cards correctly', (
      tester,
    ) async {
      // Сохраняем автосохранение
      final sim = Simulation.fromPreset();
      final autosave = SimulationSave(
        presetId: 'bakery_default',
        seed: 42,
        createdAt: '2026-11-20T14:30:00.000',
        virtualDate: '2026-04-15',
        speed: 1,
        state: sim.toJson(),
        title: 'Пекарня «Успех»',
      );
      await storage.saveGame(SaveStorage.autosaveSlot, autosave);

      // Сохраняем ручной слот
      final manualSave = SimulationSave(
        presetId: 'bakery_default',
        seed: 42,
        createdAt: '2026-11-20T14:30:00.000',
        virtualDate: '2026-04-15',
        speed: 1,
        state: sim.toJson(),
        title: 'До повышения цен',
      );
      await storage.saveGame('manual_1', manualSave);

      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      // Карточка автосохранения
      expect(find.text('Пекарня «Успех»'), findsOneWidget);
      expect(find.text('Последнее'), findsOneWidget);

      // Карточка ручного сохранения
      expect(find.text('До повышения цен'), findsOneWidget);
      expect(find.text('Ручное сохранение'), findsOneWidget);

      // Кнопки загрузки
      expect(find.text('Загрузить'), findsNWidgets(2));
    });

    testWidgets('toggling autosave switch updates state in bloc', (
      tester,
    ) async {
      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      expect(simBloc.isAutosaveEnabled, isTrue);

      final tile = find.byKey(const Key('autosave_switch_tile'));
      await tester.tap(tile);
      await tester.pumpAndSettle();

      expect(simBloc.isAutosaveEnabled, isFalse);
      expect(find.text('Выключено'), findsOneWidget);
    });

    testWidgets('active simulation shows manual save button and creates save', (
      tester,
    ) async {
      final sim = Simulation.fromPreset();
      simBloc = SimulationBloc(
        saveStorage: storage,
        tickerStream: const Stream.empty(),
        initialSimulation: sim,
      );

      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      expect(find.text('Сохранить текущую игру'), findsOneWidget);

      await tester.tap(find.text('Сохранить текущую игру'));
      await tester.pumpAndSettle();

      // Диалог с вводом названия
      expect(find.text('Сохранить игру'), findsOneWidget);
      expect(find.byType(TextField), findsOneWidget);

      // Нажимаем «Сохранить»
      await tester.tap(find.text('Сохранить'));
      await tester.pumpAndSettle();

      // Проверяем, что появилось сохранение в списке
      expect(find.text('Ручное сохранение'), findsWidgets);
    });
  });
}
