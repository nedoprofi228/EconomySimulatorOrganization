import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_math_fork/flutter_math.dart';
import 'package:economic_lab/app/theme/app_theme.dart';
import 'package:economic_lab/content/book/book_sections.dart';
import 'package:economic_lab/content/book/glossary_data.dart';
import 'package:economic_lab/content/book/sample_lesson.dart';
import 'package:economic_lab/features/book/cubit/book_progress_cubit.dart';
import 'package:economic_lab/features/book/models/book_models.dart';
import 'package:economic_lab/features/book/view/book_page.dart';
import 'package:economic_lab/features/book/view/economic_dictionary_page.dart';
import 'package:economic_lab/features/book/view/lesson_theory_page.dart';

void main() {
  group('T46: Book Framework & Scaffold Tests', () {
    test(
      'BookProgressCubit tracks reading, bookmarks, recents, scores and json',
      () {
        final cubit = BookProgressCubit();
        expect(cubit.state.readLessonIds, isEmpty);
        expect(cubit.state.bookmarkedLessonIds, isEmpty);
        expect(cubit.state.recentLessonIds, isEmpty);

        // Read
        cubit.markLessonRead('L01');
        expect(cubit.state.isLessonRead('L01'), isTrue);
        expect(cubit.state.isLessonRead('L02'), isFalse);

        // Bookmarks
        cubit.toggleBookmark('L01');
        expect(cubit.state.isLessonBookmarked('L01'), isTrue);
        cubit.toggleBookmark('L01');
        expect(cubit.state.isLessonBookmarked('L01'), isFalse);

        // Recents (max 5)
        cubit.addRecent('L01');
        cubit.addRecent('L02');
        cubit.addRecent('L03');
        cubit.addRecent('L04');
        cubit.addRecent('L05');
        cubit.addRecent('L06');
        expect(cubit.state.recentLessonIds.length, 5);
        expect(cubit.state.recentLessonIds.first, 'L06');
        expect(cubit.state.recentLessonIds.contains('L01'), isFalse);

        // Scores
        cubit.recordQuizScore('quiz_01', 80);
        cubit.recordQuizScore('quiz_01', 70); // does not downgrade
        expect(cubit.state.quizScores['quiz_01'], 80);
        cubit.recordQuizScore('quiz_01', 100); // upgrade
        expect(cubit.state.quizScores['quiz_01'], 100);

        // JSON serialization
        final json = cubit.state.toJson();
        final restored = BookProgress.fromJson(json);
        expect(restored.readLessonIds, cubit.state.readLessonIds);
        expect(restored.recentLessonIds, cubit.state.recentLessonIds);
        expect(restored.quizScores, cubit.state.quizScores);
      },
    );

    testWidgets('1) Оглавление показывает все 12 разделов из BOOK.md §3', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final cubit = BookProgressCubit();

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: BlocProvider<BookProgressCubit>.value(
            value: cubit,
            child: const BookPage(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Screen id and header
      expect(find.text('07_economic_library'), findsOneWidget);
      expect(find.text('Экономическая библиотека и теория'), findsOneWidget);

      // Verify all 12 sections are present in kBookSections
      expect(kBookSections.length, 12);

      // Scroll through ListView and verify all 12 sections
      for (final section in kBookSections) {
        final cardFinder = find.widgetWithText(Card, section.title);
        while (cardFinder.evaluate().isEmpty) {
          await tester.drag(find.byType(ListView), const Offset(0, -300));
          await tester.pumpAndSettle();
        }
        expect(cardFinder, findsOneWidget);
        expect(find.text('Раздел ${section.number}'), findsOneWidget);
      }

      // B07: Все 12 разделов книги открыты (каждый имеет доступные уроки в kLessonsCatalog), бэйдж 'Скоро' больше не отображается
      expect(find.text('Скоро'), findsNothing);
    });

    testWidgets(
      '2) Словарь сгруппирован по первой букве и осуществляет поиск',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: const EconomicDictionaryPage(),
          ),
        );
        await tester.pumpAndSettle();

        // Verify screen id
        expect(find.text('12_economic_dictionary'), findsOneWidget);
        expect(find.text('Экономический словарь'), findsOneWidget);

        // Verify 91 canonical terms (Stage 2 B08 + E05)
        expect(kGlossaryTerms.length, 91);

        // Verify alphabetical headers exist (e.g. 'А', 'Б', 'В')
        expect(find.text('А'), findsWidgets); // chip + header
        expect(find.text('Активы'), findsOneWidget);
        expect(find.text('Амортизация'), findsOneWidget);

        // Test Search
        final searchField = find.byType(TextField);
        expect(searchField, findsOneWidget);

        await tester.enterText(searchField, 'выручка');
        await tester.pumpAndSettle();

        expect(find.text('Выручка от реализации'), findsOneWidget);
        expect(find.text('Активы'), findsNothing);

        // Clear search
        final clearButton = find.byIcon(Icons.clear_rounded);
        expect(clearButton, findsOneWidget);
        await tester.tap(clearButton);
        await tester.pumpAndSettle();

        expect(find.text('Активы'), findsOneWidget);
      },
    );

    testWidgets(
      '3) Урок-заглушка из 1 блока каждого типа рендерится без ошибок',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 3000);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final cubit = BookProgressCubit();

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: BlocProvider<BookProgressCubit>.value(
              value: cubit,
              child: const LessonTheoryPage(lesson: kSampleLesson),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Screen ID and titles
        expect(find.text('08_lesson_theory'), findsOneWidget);
        expect(find.text('Себестоимость продукции'), findsWidgets);
        expect(
          find.text('Как формируются затраты на единицу продукции'),
          findsOneWidget,
        );

        // 1. TextBlock
        expect(
          find.textContaining('Себестоимость — это совокупность всех затрат'),
          findsOneWidget,
        );

        // 2. DefinitionBlock
        expect(find.text('ОПРЕДЕЛЕНИЕ'), findsOneWidget);
        expect(
          find.textContaining('Выраженные в денежной форме текущие затраты'),
          findsOneWidget,
        );

        // 3. FormulaBlock (renders with flutter_math_fork)
        expect(find.text('F148'), findsOneWidget);
        expect(find.text('Себестоимость единицы продукции'), findsOneWidget);
        expect(find.byType(Math), findsWidgets);
        expect(find.text('Обозначения:'), findsOneWidget);
        expect(find.text('Условия применения:'), findsOneWidget);

        // 4. ExampleBlock
        expect(find.text('Пример на пекарне'), findsOneWidget);
        expect(find.text('Дано:'), findsOneWidget);
        expect(find.text('Решение:'), findsOneWidget);
        expect(find.text('Ответ:'), findsOneWidget);
        expect(
          find.text('Себестоимость одного батона составляет 1,30 Br.'),
          findsOneWidget,
        );

        // 5. WhyBlock
        expect(find.text('Почему так происходит?'), findsOneWidget);
        expect(
          find.textContaining(
            'При росте объёма производства постоянные затраты',
          ),
          findsOneWidget,
        );

        // 6. MistakesBlock
        expect(find.text('Типичные ошибки'), findsOneWidget);
        expect(
          find.textContaining('Путать совокупную себестоимость'),
          findsOneWidget,
        );

        // 7. AdviceBlock
        expect(find.text('Практический вывод'), findsOneWidget);
        expect(
          find.textContaining('Для снижения себестоимости единицы'),
          findsOneWidget,
        );

        // 8. MiniSimBlock
        expect(find.text('Интерактивная мини-симуляция'), findsOneWidget);
        expect(find.text('Открыть мини-симуляцию'), findsOneWidget);

        // 9. QuizBlock
        expect(find.text('Проверка знаний'), findsOneWidget);
        expect(find.text('Пройти проверку знаний'), findsOneWidget);

        // Test Bookmark toggle
        final bookmarkButton = find.byTooltip('Добавить в закладки');
        expect(bookmarkButton, findsOneWidget);
        await tester.tap(bookmarkButton);
        await tester.pumpAndSettle();

        expect(cubit.state.isLessonBookmarked('L01_cost_price'), isTrue);
        expect(find.byTooltip('В закладках'), findsOneWidget);
      },
    );
  });
}
