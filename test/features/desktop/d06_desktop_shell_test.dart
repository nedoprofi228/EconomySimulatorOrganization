import 'package:economic_lab/app/app.dart';
import 'package:economic_lab/app/router.dart';
import 'package:economic_lab/core/storage/save_storage.dart';
import 'package:economic_lab/engine/calendar.dart';
import 'package:economic_lab/engine/cases/cases_catalog.dart';
import 'package:economic_lab/engine/settings/realism_settings.dart';
import 'package:economic_lab/features/book/cubit/book_progress_cubit.dart';
import 'package:economic_lab/features/simulation/bloc/simulation_bloc.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

void main() {
  group('D06: Desktop Shell, Sidebar, TopCommandBar & Hotkeys', () {
    void setViewport(WidgetTester tester, Size logicalSize) {
      tester.view.physicalSize = logicalSize;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
    }

    Future<({SimulationBloc bloc, SaveStorage storage, GoRouter router})>
    pumpDesktopApp(
      WidgetTester tester, {
      Size size = const Size(1440, 900),
      bool startGame = false,
      String initialLocation = AppRoutePaths.simulator,
    }) async {
      setViewport(tester, size);
      final storage = SaveStorage(useInMemoryOnly: true);
      final bloc = SimulationBloc(
        saveStorage: storage,
        tickerStream: const Stream.empty(),
      );
      final bookCubit = BookProgressCubit(saveStorage: storage);
      addTearDown(bloc.close);
      addTearDown(bookCubit.close);

      if (startGame) {
        bloc.add(
          const CaseStarted(
            caseDefinition: CasesCatalog.case01Start,
            difficulty: SimDifficulty.realistic,
            seed: 42,
          ),
        );
        await tester.pump(const Duration(milliseconds: 30));
      }

      final router = createAppRouter(initialLocation: initialLocation);
      await tester.pumpWidget(
        EconomicLabApp(
          router: router,
          simulationBloc: bloc,
          bookProgressCubit: bookCubit,
          saveStorage: storage,
        ),
      );
      await tester.pumpAndSettle();
      return (bloc: bloc, storage: storage, router: router);
    }

    testWidgets(
      '1440x900 renders DesktopSidebar (220px) + TopCommandBar without NavigationBar',
      (tester) async {
        await pumpDesktopApp(tester);

        expect(find.byKey(const Key('desktop_scaffold')), findsOneWidget);
        expect(find.byKey(const Key('desktop_sidebar')), findsOneWidget);
        expect(find.byKey(const Key('top_command_bar')), findsOneWidget);
        expect(
          find.byKey(const Key('app_bottom_navigation_bar')),
          findsNothing,
        );

        final sidebarSize = tester.getSize(
          find.byKey(const Key('desktop_sidebar')),
        );
        expect(sidebarSize.width, equals(220.0));

        expect(find.text('Пульт предприятия'), findsOneWidget);
        expect(find.text('Управление'), findsOneWidget);
        expect(find.text('Отчёты и аналитика'), findsOneWidget);
        expect(find.text('Экономическая книга'), findsOneWidget);
        expect(find.text('Учебные кейсы'), findsOneWidget);
        expect(find.text('Сохранения'), findsWidgets);
        expect(find.text('Настройки'), findsOneWidget);

        // Навигация через пункты левого сайдбара
        await tester.tap(find.byKey(const Key('sidebar_item_management')));
        await tester.pumpAndSettle();
        expect(find.text('Управление предприятием'), findsWidgets);

        await tester.tap(find.byKey(const Key('sidebar_item_analytics')));
        await tester.pumpAndSettle();
        expect(find.text('Аналитика'), findsWidgets);

        await tester.tap(find.byKey(const Key('sidebar_item_book')));
        await tester.pumpAndSettle();
        expect(find.text('Экономическая библиотека и теория'), findsOneWidget);

        await tester.tap(find.byKey(const Key('sidebar_item_cases')));
        await tester.pumpAndSettle();
        expect(find.text('Учебные кейсы'), findsWidgets);
        expect(find.text(CasesCatalog.case01Start.title), findsOneWidget);

        await tester.tap(find.byKey(const Key('sidebar_item_saves')));
        await tester.pumpAndSettle();
        expect(find.text('Сохранения'), findsWidgets);

        await tester.tap(find.byKey(const Key('sidebar_item_settings')));
        await tester.pumpAndSettle();
        expect(find.text('Параметры учебной модели'), findsOneWidget);
      },
    );

    testWidgets(
      '980x800 collapses DesktopSidebar to 68px icon rail with no overflow',
      (tester) async {
        await pumpDesktopApp(
          tester,
          size: const Size(980, 800),
          startGame: true,
        );

        final sidebarSize = tester.getSize(
          find.byKey(const Key('desktop_sidebar')),
        );
        expect(sidebarSize.width, equals(68.0));
        expect(tester.takeException(), isNull);
        expect(find.byKey(const Key('top_bar_wallet_pill')), findsOneWidget);
      },
    );

    testWidgets(
      'TopCommandBar controls time (+1 day, speed, pause), wallet dialog and quick save',
      (tester) async {
        final ctx = await pumpDesktopApp(tester, startGame: true);
        final bloc = ctx.bloc;

        expect(bloc.state.view?.date, equals(const SimDate(2026, 1, 1)));
        expect(bloc.state.status, equals(SimulationStatus.running));

        // Переключение паузы
        await tester.tap(find.byKey(const Key('top_bar_pause_toggle')));
        await tester.pumpAndSettle();
        expect(bloc.state.status, equals(SimulationStatus.paused));

        // Переключение скорости ×8 (на паузе обновляет lastSpeed, при старте — speed)
        await tester.tap(find.byKey(const Key('top_bar_speed_8')));
        await tester.pumpAndSettle();
        expect(bloc.state.lastSpeed, equals(8));

        // Шаг +1 день
        await tester.tap(find.byKey(const Key('top_bar_step_day')));
        await tester.pumpAndSettle();
        expect(bloc.state.view?.date, equals(const SimDate(2026, 1, 2)));

        // Повторный пуск применяет выбранную скорость ×8
        await tester.tap(find.byKey(const Key('top_bar_pause_toggle')));
        await tester.pumpAndSettle();
        expect(bloc.state.status, equals(SimulationStatus.running));
        expect(bloc.state.speed, equals(8));
        await tester.tap(find.byKey(const Key('top_bar_pause_toggle')));
        await tester.pumpAndSettle();

        // Поповер/диалог разбивки кошелька и свободных денег
        expect(find.textContaining('Свободно:'), findsOneWidget);
        await tester.tap(find.byKey(const Key('top_bar_wallet_pill')));
        await tester.pumpAndSettle();
        expect(find.text('Разбивка денег и резерва'), findsOneWidget);
        expect(find.text('Деньги на счёте и в кассе'), findsOneWidget);
        expect(find.text('Свободные деньги сейчас'), findsOneWidget);
        await tester.tap(find.byIcon(Icons.close));
        await tester.pumpAndSettle();

        // Быстрое сохранение кнопкой «Сохранить»
        await tester.tap(find.byKey(const Key('top_bar_save_btn')));
        await tester.pumpAndSettle();
        expect(find.text('Сохранено'), findsOneWidget);
        final saved = await ctx.storage.loadGame('autosave');
        expect(saved, isNotNull);
        expect(saved?.virtualDate, equals('2026-01-02'));
      },
    );

    testWidgets(
      'Hotkeys (Space, 1-5, ., Ctrl+S) work and are ignored inside EditableText',
      (tester) async {
        final ctx = await pumpDesktopApp(tester, startGame: true);
        final bloc = ctx.bloc;

        expect(bloc.state.status, equals(SimulationStatus.running));
        expect(bloc.state.view?.date, equals(const SimDate(2026, 1, 1)));

        // Space ставит на паузу
        await tester.sendKeyEvent(LogicalKeyboardKey.space);
        await tester.pumpAndSettle();
        expect(bloc.state.status, equals(SimulationStatus.paused));

        // Цифра 4 на паузе обновляет lastSpeed = 32, а повторный Space запускает ×32
        await tester.sendKeyEvent(LogicalKeyboardKey.digit4);
        await tester.pumpAndSettle();
        expect(bloc.state.lastSpeed, equals(32));
        await tester.sendKeyEvent(LogicalKeyboardKey.space);
        await tester.pumpAndSettle();
        expect(bloc.state.status, equals(SimulationStatus.running));
        expect(bloc.state.speed, equals(32));
        await tester.sendKeyEvent(LogicalKeyboardKey.space);
        await tester.pumpAndSettle();

        // Точка делает шаг +1 день
        await tester.sendKeyEvent(LogicalKeyboardKey.period);
        await tester.pumpAndSettle();
        expect(bloc.state.view?.date, equals(const SimDate(2026, 1, 2)));

        // Переходим в словарь и ставим фокус в поле поиска (EditableText)
        ctx.router.go(AppRoutePaths.bookDictionary);
        await tester.pumpAndSettle();
        final textField = find.byType(TextField);
        expect(textField, findsWidgets);
        await tester.tap(textField.first);
        await tester.pump(const Duration(milliseconds: 100));

        final dateBefore = bloc.state.view?.date;
        final statusBefore = bloc.state.status;
        await tester.sendKeyEvent(LogicalKeyboardKey.space);
        await tester.sendKeyEvent(LogicalKeyboardKey.period);
        await tester.pump(const Duration(milliseconds: 100));

        expect(bloc.state.status, equals(statusBefore));
        expect(bloc.state.view?.date, equals(dateBefore));

        // Снимаем фокус и нажимаем Ctrl+S для быстрого сохранения
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pump(const Duration(milliseconds: 100));
        await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
        await tester.sendKeyDownEvent(LogicalKeyboardKey.keyS);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.keyS);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
        await tester.pump(const Duration(milliseconds: 150));
        final saved = await ctx.storage.loadGame('autosave');
        expect(saved, isNotNull);
      },
    );

    testWidgets(
      '800x600 keeps original mobile NavigationBar and hides desktop shell',
      (tester) async {
        await pumpDesktopApp(
          tester,
          size: const Size(800, 600),
          initialLocation: AppRoutePaths.home,
        );

        expect(
          find.byKey(const Key('app_bottom_navigation_bar')),
          findsOneWidget,
        );
        expect(find.byKey(const Key('desktop_sidebar')), findsNothing);
        expect(find.byKey(const Key('top_command_bar')), findsNothing);
      },
    );
  });
}
