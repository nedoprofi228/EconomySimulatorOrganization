import 'package:economic_lab/content/book/book_sections.dart';
import 'package:economic_lab/content/book/lessons/lessons_catalog.dart';
import 'package:economic_lab/content/book/mini_sims_catalog.dart';
import 'package:economic_lab/content/book/quizzes_catalog.dart';
import 'package:economic_lab/engine/rng.dart';
import 'package:economic_lab/features/book/models/book_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('B02: Section 5 Production Lessons, MiniSims and Quizzes', () {
    test(
      '1) Lessons 5.1, 5.2, 5.3 are registered in catalog with all blocks',
      () {
        final ids = ['5.1', '5.2', '5.3'];
        for (final id in ids) {
          final lesson = getLessonById(id);
          expect(lesson, isNotNull, reason: 'Lesson $id must be in catalog');
          expect(lesson!.sectionId, 'sec_05');
          expect(lesson.number, id);
          expect(lesson.blocks, isNotEmpty);

          // Check required block types
          final blockTypes = lesson.blocks.map((b) => b.runtimeType).toSet();
          expect(blockTypes.contains(TextBlock), isTrue);
          expect(blockTypes.contains(DefinitionBlock), isTrue);
          expect(blockTypes.contains(FormulaBlock), isTrue);
          expect(blockTypes.contains(ExampleBlock), isTrue);
          expect(blockTypes.contains(MistakesBlock), isTrue);
          expect(blockTypes.contains(AdviceBlock), isTrue);
          expect(blockTypes.contains(QuizBlock), isTrue);
        }

        // Check Section 5 availability
        final sec5 = kBookSections.firstWhere((s) => s.id == 'sec_05');
        final availableLessons = sec5.lessonIds
            .map((id) => kLessonsCatalog[id])
            .whereType<Lesson>()
            .toList();
        expect(availableLessons.length, 3);
      },
    );

    test(
      '2) Mini-simulations ms_bottleneck and ms_materials compute correctly',
      () {
        // ms_bottleneck
        final simBottleneck = kMiniSimsCatalog.firstWhere(
          (s) => s.id == 'ms_bottleneck',
        );
        expect(simBottleneck.lessonId, '5.2');
        final outBottleneck = simBottleneck.calculate({
          'oven_limit': 660.0,
          'baker_minutes': 1320.0,
          'q_baton': 295.0,
          'q_bun': 250.0,
          'q_croissant': 105.0,
        });
        expect(outBottleneck['oven_util']?.isDefined, isTrue);
        expect(outBottleneck['baker_util']?.isDefined, isTrue);
        expect(outBottleneck['daily_margin']?.isDefined, isTrue);
        // Oven util: 447.5 / 660 ≈ 67.8%
        expect(outBottleneck['oven_util']!.valueOrThrow, closeTo(67.8, 0.5));
        // Baker util: 1044 / 1320 ≈ 79.1%
        expect(outBottleneck['baker_util']!.valueOrThrow, closeTo(79.1, 0.5));

        // ms_materials
        final simMaterials = kMiniSimsCatalog.firstWhere(
          (s) => s.id == 'ms_materials',
        );
        expect(simMaterials.lessonId, '5.3');
        final outMaterials = simMaterials.calculate({
          'revenue': 36535.0,
          'mat_costs': 10455.0,
          'profit': 3687.0,
          'norm_change_pct': 0.0,
        });
        expect(outMaterials['mo']?.isDefined, isTrue);
        expect(outMaterials['me']?.isDefined, isTrue);
        expect(outMaterials['romc']?.isDefined, isTrue);
        expect(outMaterials['mo']!.valueOrThrow, closeTo(3.49, 0.05));
        expect(outMaterials['me']!.valueOrThrow, closeTo(0.286, 0.01));
        expect(outMaterials['romc']!.valueOrThrow, closeTo(35.3, 0.5));
      },
    );

    test(
      '3) Quizzes quiz_5_1, quiz_5_2, quiz_5_3 and numeric tasks instantiate',
      () {
        final quizIds = ['quiz_5_1', 'quiz_5_2', 'quiz_5_3'];
        final rng = Rng.forDay(42, 1, 'quiz');

        for (final qId in quizIds) {
          final quiz = kQuizzesCatalog.firstWhere((q) => q.id == qId);
          expect(quiz.choiceQuestions.length, 4);
          for (final cq in quiz.choiceQuestions) {
            expect(cq.options, isNotEmpty);
            expect(
              cq.correctIndex >= 0 && cq.correctIndex < cq.options.length,
              isTrue,
            );
            expect(cq.explanation, isNotEmpty);
          }
          expect(quiz.numericTasks, isNotEmpty);
          final task = quiz.numericTasks.first;
          final instance = task.instantiate(rng);
          expect(instance.questionText, isNotEmpty);
          expect(instance.targets, isNotEmpty);
          for (final target in instance.targets) {
            expect(target.expectedValue.isFinite, isTrue);
          }
          expect(instance.solutionSteps, isNotEmpty);
        }
      },
    );
  });
}
