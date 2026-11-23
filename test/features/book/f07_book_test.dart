import 'package:economic_lab/app/theme/app_theme.dart';
import 'package:economic_lab/core/storage/save_storage.dart';
import 'package:economic_lab/features/book/cubit/book_progress_cubit.dart';
import 'package:economic_lab/features/book/view/book_page.dart';
import 'package:economic_lab/features/book/view/economic_dictionary_page.dart';
import 'package:economic_lab/features/book/view/lesson_breakdown_page.dart';
import 'package:economic_lab/features/book/view/lesson_simulation_page.dart';
import 'package:economic_lab/features/book/view/lesson_theory_page.dart';
import 'package:economic_lab/features/simulation/bloc/simulation_bloc.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

void main() {
  group('F07: Book Routing, L02, MiniSims and Progress Persistence', () {
    testWidgets(
      '1) From BookPage, L02_break_even can be opened and renders "Безубыточность"',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final router = GoRouter(
          initialLocation: '/book',
          routes: [
            GoRoute(
              path: '/book',
              builder: (context, state) => const BookPage(),
              routes: [
                GoRoute(
                  path: 'lesson',
                  builder: (context, state) {
                    final id = state.uri.queryParameters['id'];
                    return LessonTheoryPage(lessonId: id);
                  },
                ),
              ],
            ),
          ],
        );

        await tester.pumpWidget(
          MultiBlocProvider(
            providers: [
              BlocProvider<BookProgressCubit>(
                create: (_) => BookProgressCubit(),
              ),
              BlocProvider<SimulationBloc>(create: (_) => SimulationBloc()),
            ],
            child: MaterialApp.router(
              theme: AppTheme.lightTheme,
              routerConfig: router,
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Находим чип или карточку L02 в Разделе 8
        final l02Finder = find.textContaining('L02');
        expect(l02Finder, findsOneWidget);
        await tester.ensureVisible(l02Finder);
        await tester.tap(l02Finder);
        await tester.pumpAndSettle();

        expect(find.textContaining('Безубыточность'), findsWidgets);
      },
    );

    testWidgets(
      '2) Route /book/lesson/simulation?id=ms_break_even opens break-even mini-sim',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final router = GoRouter(
          initialLocation: '/book/lesson/simulation?id=ms_break_even',
          routes: [
            GoRoute(
              path: '/book/lesson/simulation',
              builder: (context, state) {
                final id =
                    state.uri.queryParameters['id'] ??
                    state.uri.queryParameters['miniSimId'] ??
                    (state.extra as String?);
                final fromEnterprise =
                    state.uri.queryParameters['fromEnterprise'] == 'true';
                return LessonSimulationPage(
                  miniSimId: id,
                  useEnterpriseData: fromEnterprise,
                );
              },
            ),
          ],
        );

        await tester.pumpWidget(
          MultiBlocProvider(
            providers: [
              BlocProvider<BookProgressCubit>(
                create: (_) => BookProgressCubit(),
              ),
              BlocProvider<SimulationBloc>(create: (_) => SimulationBloc()),
            ],
            child: MaterialApp.router(
              theme: AppTheme.lightTheme,
              routerConfig: router,
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Должен отрендериться заголовок мини-симуляции безубыточности
        expect(find.textContaining('Точка безубыточности'), findsWidgets);
        expect(find.textContaining('Себестоимость продукции'), findsNothing);
      },
    );

    testWidgets(
      '3) Route /book/lesson/breakdown?id=L02 shows formula F156 and L02 example, not hardcoded F148',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final router = GoRouter(
          initialLocation: '/book/lesson/breakdown?id=L02_break_even',
          routes: [
            GoRoute(
              path: '/book/lesson/breakdown',
              builder: (context, state) {
                final id =
                    state.uri.queryParameters['id'] ??
                    state.uri.queryParameters['lessonId'] ??
                    (state.extra as String?);
                return LessonBreakdownPage(lessonId: id);
              },
            ),
          ],
        );

        await tester.pumpWidget(
          MaterialApp.router(theme: AppTheme.lightTheme, routerConfig: router),
        );
        await tester.pumpAndSettle();

        expect(find.textContaining('F156'), findsWidgets);
        expect(find.text('F148'), findsNothing);
        expect(find.textContaining('Безубыточность'), findsWidgets);
      },
    );

    testWidgets(
      '4) Tap on term with lessonId: L04 navigates to /book/lesson?id=L04',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        String? navigatedLocation;
        final router = GoRouter(
          initialLocation: '/book/dictionary',
          routes: [
            GoRoute(
              path: '/book/dictionary',
              builder: (context, state) => const EconomicDictionaryPage(),
            ),
            GoRoute(
              path: '/book/lesson',
              builder: (context, state) {
                navigatedLocation = state.uri.toString();
                return const Scaffold(body: Text('Lesson Page'));
              },
            ),
          ],
        );

        await tester.pumpWidget(
          MultiBlocProvider(
            providers: [
              BlocProvider<BookProgressCubit>(
                create: (_) => BookProgressCubit(),
              ),
              BlocProvider<SimulationBloc>(create: (_) => SimulationBloc()),
            ],
            child: MaterialApp.router(
              theme: AppTheme.lightTheme,
              routerConfig: router,
            ),
          ),
        );
        await tester.pumpAndSettle();

        final badge = find.textContaining('Урок L04');
        expect(badge, findsWidgets);
        await tester.ensureVisible(badge.first);
        await tester.tap(badge.first);
        await tester.pumpAndSettle();

        expect(navigatedLocation, contains('id=L04'));
      },
    );

    test(
      '5) BookProgressCubit persists and restores progress via in-memory SaveStorage',
      () async {
        final storage = SaveStorage(useInMemoryOnly: true);
        final cubit = BookProgressCubit(saveStorage: storage);

        cubit.markLessonRead('L01');
        cubit.toggleBookmark('L02');
        cubit.addRecent('L03');
        cubit.recordQuizScore('qz_01', 95);
        cubit.recordMistake('L04');

        await Future<void>.delayed(const Duration(milliseconds: 10));

        final loadedJson = await storage.loadBookProgress();
        expect(loadedJson, isNotNull);
        expect(loadedJson!['readLessonIds'], contains('L01'));
        expect(loadedJson['bookmarkedLessonIds'], contains('L02'));
        expect(loadedJson['recentLessonIds'], contains('L03'));
        expect(loadedJson['quizScores']['qz_01'], equals(95));
        expect(loadedJson['mistakeTopics'], contains('L04'));

        // Восстановление во втором экземпляре
        final restoredCubit = BookProgressCubit(saveStorage: storage);
        await Future<void>.delayed(const Duration(milliseconds: 10));

        expect(restoredCubit.state.isLessonRead('L01'), isTrue);
        expect(restoredCubit.state.isLessonBookmarked('L02'), isTrue);
        expect(restoredCubit.state.recentLessonIds, contains('L03'));
        expect(restoredCubit.state.quizScores['qz_01'], equals(95));
        expect(restoredCubit.state.mistakeTopics, contains('L04'));

        await cubit.close();
        await restoredCubit.close();
      },
    );
  });
}
