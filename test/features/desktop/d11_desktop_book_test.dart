import 'package:economic_lab/app/theme/app_theme.dart';
import 'package:economic_lab/content/book/book_sections.dart';
import 'package:economic_lab/core/storage/save_storage.dart';
import 'package:economic_lab/engine/simulation.dart';
import 'package:economic_lab/features/book/cubit/book_progress_cubit.dart';
import 'package:economic_lab/features/book/view/book_page.dart';
import 'package:economic_lab/features/book/view/desktop_book_studio_page.dart';
import 'package:economic_lab/features/book/widgets/mini_sim_widget.dart';
import 'package:economic_lab/features/simulation/bloc/simulation_bloc.dart';
import 'package:flutter/material.dart' hide Simulation;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('D11: 3-Pane Desktop Book Studio Page', () {
    testWidgets(
      '1440x900 renders 3 panes: 240px nav tree, lesson reader, anchored MiniSimWidget & dictionary/quiz modes',
      (tester) async {
        tester.view.physicalSize = const Size(1440, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final sim = Simulation.fromPreset(seed: 42, registerEvents: false);
        final simBloc = SimulationBloc(
          initialSimulation: sim,
          saveStorage: SaveStorage(useInMemoryOnly: true),
          tickerStream: const Stream.empty(),
        );
        addTearDown(simBloc.close);

        final bookCubit = BookProgressCubit();
        addTearDown(bookCubit.close);

        await tester.pumpWidget(
          MultiBlocProvider(
            providers: [
              BlocProvider<SimulationBloc>.value(value: simBloc),
              BlocProvider<BookProgressCubit>.value(value: bookCubit),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const BookPage(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(DesktopBookStudioPage), findsOneWidget);
        expect(find.byKey(const Key('desktop_book_nav_pane')), findsOneWidget);
        expect(
          tester.getSize(find.byKey(const Key('desktop_book_nav_pane'))).width,
          closeTo(240.0, 0.5),
        );
        expect(
          find.byKey(const Key('desktop_book_reader_pane')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('desktop_book_practice_pane')),
          findsOneWidget,
        );

        // По умолчанию открыт урок 8.2 с закреплённой мини-симуляцией
        expect(find.textContaining('Урок 8.2'), findsOneWidget);
        expect(find.byType(MiniSimWidget), findsOneWidget);

        // Включаем «Данные моей пекарни»
        await tester.tap(find.byKey(const Key('book_use_enterprise_switch')));
        await tester.pumpAndSettle();
        final miniSimWidget = tester.widget<MiniSimWidget>(
          find.byType(MiniSimWidget),
        );
        expect(miniSimWidget.useEnterpriseData, isTrue);

        // Отмечаем урок изученным — прогресс обновляется
        await tester.tap(find.byKey(const Key('book_desktop_mark_read_btn')));
        await tester.pumpAndSettle();
        expect(bookCubit.state.isLessonRead('L02_break_even'), isTrue);
        expect(find.textContaining('Изучено: 1 из '), findsOneWidget);

        // Открываем тест урока в модальном диалоге
        await tester.tap(find.byKey(const Key('book_desktop_quiz_btn')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('book_desktop_quiz_dialog')),
          findsOneWidget,
        );
        await tester.tap(find.byKey(const Key('book_quiz_dialog_close_btn')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('book_desktop_quiz_dialog')), findsNothing);

        // Переключаемся в Словарь (91)
        await tester.tap(find.byKey(const Key('book_desktop_dictionary_btn')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('desktop_book_dictionary_workspace')),
          findsOneWidget,
        );
        expect(find.text('Активы'), findsOneWidget);

        // Возвращаемся к урокам
        await tester.tap(find.byKey(const Key('book_desktop_dictionary_btn')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('desktop_book_reader_pane')),
          findsOneWidget,
        );

        // Поиск в дереве разделов по уроку «Лизинг» / «Себестоимость»
        await tester.enterText(
          find.byKey(const Key('book_desktop_search')),
          'Себестоимость',
        );
        await tester.pump(const Duration(milliseconds: 100));
        expect(find.text('Себестоимость продукции'), findsOneWidget);

        // Очищаем поиск
        await tester.tap(find.byIcon(Icons.clear_rounded));
        await tester.pump(const Duration(milliseconds: 100));
        expect(kBookSections.length, 12);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      '800x600 mobile keeps mobile BookPage without DesktopBookStudioPage',
      (tester) async {
        tester.view.physicalSize = const Size(800, 600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final bookCubit = BookProgressCubit();
        addTearDown(bookCubit.close);

        await tester.pumpWidget(
          BlocProvider<BookProgressCubit>.value(
            value: bookCubit,
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const BookPage(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(DesktopBookStudioPage), findsNothing);
        expect(find.text('Экономическая библиотека и теория'), findsOneWidget);
      },
    );
  });
}
