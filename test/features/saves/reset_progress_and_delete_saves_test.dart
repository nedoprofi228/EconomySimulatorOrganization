import 'package:economic_lab/app/theme/app_theme.dart';
import 'package:economic_lab/core/format/money_format.dart';
import 'package:economic_lab/core/storage/save_storage.dart';
import 'package:economic_lab/engine/simulation.dart';
import 'package:economic_lab/features/book/cubit/book_progress_cubit.dart';
import 'package:economic_lab/features/cases/view/cases_launcher_page.dart';
import 'package:economic_lab/features/saves/view/saves_page.dart';
import 'package:economic_lab/features/settings/view/settings_page.dart';
import 'package:economic_lab/features/simulation/bloc/simulation_bloc.dart';
import 'package:flutter/material.dart' hide Simulation;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

SimulationSave _makeSave(String title) {
  final sim = Simulation.fromPreset(seed: 42)..step();
  return SimulationSave(
    presetId: 'bakery_default',
    seed: 42,
    createdAt: DateTime(2026, 1, 15, 12, 0).toIso8601String(),
    virtualDate: sim.currentDate.toString(),
    speed: 1,
    state: sim.toJson(),
    title: title,
  );
}

void main() {
  group('SaveStorage & Blocs — reset progress & delete saves', () {
    test(
      'SaveStorage.resetAllProgress clears saves, book progress and settings, keeping ui scale',
      () async {
        final storage = SaveStorage(useInMemoryOnly: true);
        await storage.saveGame(
          SaveStorage.autosaveSlot,
          _makeSave('Автосохранение'),
        );
        await storage.saveGame('manual_1', _makeSave('Слот 1'));
        await storage.saveBookProgress({
          'readLessonIds': ['L01'],
        });
        await storage.saveSettings({'isAutosaveEnabled': false});
        await storage.saveUiScale(1.15);

        await storage.resetAllProgress();

        expect(await storage.getAllSaves(), isEmpty);
        expect(await storage.loadBookProgress(), isNull);
        expect(await storage.loadSettings(), isNull);
        expect(await storage.loadUiScale(), 1.15);
      },
    );

    test(
      'SimulationBloc resets to idle and clears storage on ProgressResetRequested',
      () async {
        final storage = SaveStorage(useInMemoryOnly: true);
        await storage.saveGame(SaveStorage.autosaveSlot, _makeSave('Авто'));
        await storage.saveGame('manual_1', _makeSave('Ручное'));
        defaultCurrencySymbol = 'BYN';

        final bloc = SimulationBloc(
          saveStorage: storage,
          tickerStream: const Stream.empty(),
          initialSimulation: Simulation.fromPreset(seed: 42),
        );
        addTearDown(bloc.close);

        expect(bloc.simulation, isNotNull);
        expect(bloc.state.status, SimulationStatus.paused);

        final done = bloc.stream.firstWhere(
          (s) => s.status == SimulationStatus.idle,
        );
        bloc.add(const ProgressResetRequested());
        final next = await done;

        expect(bloc.simulation, isNull);
        expect(next.status, SimulationStatus.idle);
        expect(next.view, isNull);
        expect(next.activeSlot, isNull);
        expect(defaultCurrencySymbol, 'Br');
        expect(await storage.getAllSaves(), isEmpty);
      },
    );

    test(
      'BookProgressCubit.resetProgress clears lessons, bookmarks, and storage',
      () async {
        final storage = SaveStorage(useInMemoryOnly: true);
        final cubit = BookProgressCubit(saveStorage: storage);
        addTearDown(cubit.close);

        cubit.markLessonRead('L01');
        cubit.toggleBookmark('L01');
        cubit.recordQuizScore('quiz_1', 5);
        expect(cubit.state.readLessonIds, contains('L01'));

        await cubit.resetProgress();

        expect(cubit.state.readLessonIds, isEmpty);
        expect(cubit.state.bookmarkedLessonIds, isEmpty);
        expect(cubit.state.quizScores, isEmpty);
        expect(await storage.loadBookProgress(), isNull);
      },
    );
  });

  group('UI — delete saves and confirm reset progress', () {
    testWidgets(
      'SavesPage allows deleting both manual save and autosave after confirmation',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final storage = SaveStorage(useInMemoryOnly: true);
        await storage.saveGame(
          SaveStorage.autosaveSlot,
          _makeSave('Авто-пекарня'),
        );
        await storage.saveGame('manual_1', _makeSave('До повышения цен'));

        final simBloc = SimulationBloc(
          saveStorage: storage,
          tickerStream: const Stream.empty(),
        );
        final bookCubit = BookProgressCubit(saveStorage: storage);
        addTearDown(() async {
          await simBloc.close();
          await bookCubit.close();
        });

        await tester.pumpWidget(
          MultiBlocProvider(
            providers: [
              BlocProvider.value(value: simBloc),
              BlocProvider.value(value: bookCubit),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const SavesPage(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Авто-пекарня'), findsOneWidget);
        expect(find.text('До повышения цен'), findsOneWidget);

        // 1. Отмена удаления оставляет сохранение на месте
        await tester.tap(find.byKey(const Key('delete_save_manual_1')));
        await tester.pumpAndSettle();
        expect(find.text('Удалить сохранение?'), findsOneWidget);
        await tester.tap(find.text('Отмена'));
        await tester.pumpAndSettle();
        expect(find.text('До повышения цен'), findsOneWidget);

        // 2. Подтверждение удаляет ручное сохранение
        await tester.tap(find.byKey(const Key('delete_save_manual_1')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('confirm_delete_save_btn')));
        await tester.pumpAndSettle();
        expect(find.text('До повышения цен'), findsNothing);
        expect(await storage.hasSave('manual_1'), isFalse);

        // 3. Автосохранение тоже можно удалить с подтверждением
        await tester.tap(find.byKey(const Key('delete_save_autosave')));
        await tester.pumpAndSettle();
        expect(find.text('Удалить автосохранение?'), findsOneWidget);
        await tester.tap(find.byKey(const Key('confirm_delete_save_btn')));
        await tester.pumpAndSettle();

        expect(find.text('Авто-пекарня'), findsNothing);
        expect(find.text('Нет сохранённых игр'), findsOneWidget);
        expect(await storage.getAllSaves(), isEmpty);
      },
    );

    testWidgets(
      'CasesLauncherPage deletes saves in saves mode and updates autosave banner',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final storage = SaveStorage(useInMemoryOnly: true);
        await storage.saveGame(
          SaveStorage.autosaveSlot,
          _makeSave('Авто-сессия'),
        );
        await storage.saveGame('manual_2', _makeSave('Слот Кейса 2'));

        final simBloc = SimulationBloc(
          saveStorage: storage,
          tickerStream: const Stream.empty(),
        );
        addTearDown(simBloc.close);

        await tester.pumpWidget(
          BlocProvider.value(
            value: simBloc,
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const CasesLauncherPage(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Переходим во вкладку «Загрузить сохранение»
        await tester.tap(find.byKey(const Key('cases_mode_saves')));
        await tester.pumpAndSettle();

        expect(find.text('Слот Кейса 2'), findsOneWidget);
        expect(find.byKey(const Key('cases_autosave_banner')), findsOneWidget);

        // Удаляем ручной слот
        await tester.tap(find.byKey(const Key('cases_delete_save_manual_2')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('confirm_delete_save_btn')));
        await tester.pumpAndSettle();

        expect(find.text('Слот Кейса 2'), findsNothing);
        expect(await storage.hasSave('manual_2'), isFalse);

        // Удаляем автосохранение через баннер — баннер исчезает
        await tester.tap(
          find.byKey(const Key('cases_delete_autosave_banner_btn')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('confirm_delete_save_btn')));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('cases_autosave_banner')), findsNothing);
        expect(find.text('Сохранённых сессий пока нет'), findsOneWidget);
      },
    );

    testWidgets(
      'SettingsPage reset progress dialog requires checkbox confirmation before resetting',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final storage = SaveStorage(useInMemoryOnly: true);
        await storage.saveGame(SaveStorage.autosaveSlot, _makeSave('Авто'));
        await storage.saveGame('manual_1', _makeSave('Слот 1'));

        final simBloc = SimulationBloc(
          saveStorage: storage,
          tickerStream: const Stream.empty(),
          initialSimulation: Simulation.fromPreset(seed: 42),
        );
        final bookCubit = BookProgressCubit(saveStorage: storage);
        bookCubit.markLessonRead('L01');
        bookCubit.toggleBookmark('L02');
        addTearDown(() async {
          await simBloc.close();
          await bookCubit.close();
        });

        await tester.pumpWidget(
          MultiBlocProvider(
            providers: [
              BlocProvider.value(value: simBloc),
              BlocProvider.value(value: bookCubit),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const SettingsPage(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final resetBtn = find.byKey(const Key('settings_reset_progress_btn'));
        await tester.scrollUntilVisible(
          resetBtn,
          300,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        await tester.tap(resetBtn);
        await tester.pumpAndSettle();

        // Диалог открыт, кнопка подтверждения сначала заблокирована
        expect(find.text('Сбросить весь прогресс?'), findsOneWidget);
        final confirmBtnFinder = find.byKey(
          const Key('reset_progress_confirm_btn'),
        );
        expect(tester.widget<FilledButton>(confirmBtnFinder).onPressed, isNull);

        // Отмечаем галочку подтверждения — кнопка становится активной
        await tester.tap(
          find.byKey(const Key('reset_progress_confirm_checkbox')),
        );
        await tester.pumpAndSettle();
        expect(
          tester.widget<FilledButton>(confirmBtnFinder).onPressed,
          isNotNull,
        );

        // Подтверждаем сброс
        await tester.tap(confirmBtnFinder);
        await tester.pumpAndSettle();

        expect(simBloc.simulation, isNull);
        expect(simBloc.state.status, SimulationStatus.idle);
        expect(bookCubit.state.readLessonIds, isEmpty);
        expect(bookCubit.state.bookmarkedLessonIds, isEmpty);
        expect(await storage.getAllSaves(), isEmpty);
      },
    );
  });
}
