import 'package:flutter_test/flutter_test.dart';
import 'package:economic_lab/app/router.dart';
import 'package:economic_lab/content/book/book_sections.dart';
import 'package:economic_lab/content/book/glossary_data.dart';
import 'package:economic_lab/content/book/lessons/lessons_catalog.dart';
import 'package:economic_lab/content/book/mini_sims_catalog.dart';
import 'package:economic_lab/content/book/quizzes_catalog.dart';
import 'package:economic_lab/engine/rng.dart';
import 'package:economic_lab/features/book/models/book_models.dart';
import 'package:economic_lab/features/book/models/quiz_models.dart';

void main() {
  group('Stage 2: Book Integrity & Regression Suite (B08)', () {
    test(
      '1) Все 32 lessonId из kBookSections присутствуют в kLessonsCatalog и открываются через getLessonById',
      () {
        final allSectionLessonIds = <String>[];
        for (final section in kBookSections) {
          expect(
            section.lessonIds,
            isNotEmpty,
            reason: 'Раздел ${section.id} не должен быть пустым',
          );
          allSectionLessonIds.addAll(section.lessonIds);
        }

        expect(
          allSectionLessonIds.length,
          32,
          reason: 'В 12 разделах должно быть ровно 32 урока (E04)',
        );

        final catalogLessonIds = kLessonsCatalog.keys.toSet();
        for (final lessonId in allSectionLessonIds) {
          final lesson = getLessonById(lessonId);
          expect(
            lesson,
            isNotNull,
            reason: 'Урок $lessonId должен открываться через getLessonById',
          );
          expect(
            catalogLessonIds.contains(lesson!.id),
            isTrue,
            reason: 'Урок ${lesson.id} должен быть в kLessonsCatalog',
          );
        }
      },
    );

    test(
      '2) У каждого урока заполнены обязательные блоки, нет битых glossaryTermIds, relatedLessonIds, miniSimId, quizId',
      () {
        final glossaryIds = kGlossaryTerms.map((t) => t.id).toSet();
        final miniSimIds = kMiniSimsCatalog.map((s) => s.id).toSet();
        final quizIds = kQuizzesCatalog.map((q) => q.id).toSet();

        for (final lesson in kAllLessons) {
          // Обязательные поля метаданных
          expect(lesson.id, isNotEmpty);
          expect(lesson.title, isNotEmpty);
          expect(lesson.heroTitle, isNotEmpty);
          expect(lesson.goal, isNotEmpty);
          expect(lesson.minutes, greaterThan(0));

          // Обязательные блоки
          expect(
            lesson.blocks.any((b) => b is TextBlock),
            isTrue,
            reason: 'Урок ${lesson.id} должен содержать TextBlock',
          );
          expect(
            lesson.blocks.any((b) => b is DefinitionBlock),
            isTrue,
            reason: 'Урок ${lesson.id} должен содержать DefinitionBlock',
          );
          expect(
            lesson.blocks.any((b) => b is ExampleBlock),
            isTrue,
            reason: 'Урок ${lesson.id} должен содержать ExampleBlock',
          );
          expect(
            lesson.blocks.any((b) => b is MistakesBlock),
            isTrue,
            reason: 'Урок ${lesson.id} должен содержать MistakesBlock',
          );
          expect(
            lesson.blocks.any((b) => b is AdviceBlock),
            isTrue,
            reason: 'Урок ${lesson.id} должен содержать AdviceBlock',
          );
          expect(
            lesson.blocks.any((b) => b is QuizBlock),
            isTrue,
            reason: 'Урок ${lesson.id} должен содержать QuizBlock',
          );

          // Проверка glossaryTermIds (нет битых ссылок)
          for (final termId in lesson.glossaryTermIds) {
            expect(
              glossaryIds.contains(termId),
              isTrue,
              reason:
                  'Битый glossaryTermId "$termId" в уроке ${lesson.id}: отсутствует в kGlossaryTerms',
            );
          }

          // Проверка relatedLessonIds (нет битых ссылок)
          for (final relId in lesson.relatedLessonIds) {
            expect(
              getLessonById(relId),
              isNotNull,
              reason:
                  'Битый relatedLessonId "$relId" в уроке ${lesson.id}: не найден в каталоге',
            );
          }

          // Проверка miniSimId (если есть MiniSimBlock)
          for (final b in lesson.blocks.whereType<MiniSimBlock>()) {
            expect(
              miniSimIds.contains(b.miniSimId),
              isTrue,
              reason:
                  'Битый miniSimId "${b.miniSimId}" в уроке ${lesson.id}: отсутствует в kMiniSimsCatalog',
            );
          }

          // Проверка quizId (из QuizBlock)
          for (final b in lesson.blocks.whereType<QuizBlock>()) {
            expect(
              quizIds.contains(b.quizId),
              isTrue,
              reason:
                  'Битый quizId "${b.quizId}" в уроке ${lesson.id}: отсутствует в kQuizzesCatalog',
            );
          }
        }
      },
    );

    test('3) Все 91 термин словаря ссылаются на существующие lessonId', () {
      expect(
        kGlossaryTerms.length,
        91,
        reason: 'Словарь должен содержать ровно 91 термин (Stage 2 B08 + E05)',
      );

      final termIds = <String>{};
      for (final term in kGlossaryTerms) {
        expect(
          termIds.contains(term.id),
          isFalse,
          reason: 'Дубликат ID термина: ${term.id}',
        );
        termIds.add(term.id);

        expect(term.term, isNotEmpty);
        expect(term.definition, isNotEmpty);
        expect(term.category, isNotEmpty);

        final targetLesson = getLessonById(term.lessonId);
        expect(
          targetLesson,
          isNotNull,
          reason:
              'Термин "${term.term}" (${term.id}) ссылается на несуществующий lessonId: "${term.lessonId}"',
        );
      }
    });

    test(
      '4) Каждая мини-симуляция из kMiniSimsCatalog выполняется на дефолтных входах без исключений',
      () {
        expect(kMiniSimsCatalog, isNotEmpty);

        for (final sim in kMiniSimsCatalog) {
          final defaultInputs = {
            for (final inp in sim.inputs) inp.key: inp.defaultValue,
          };

          final outputs = sim.calculate(defaultInputs);
          expect(
            outputs,
            isNotEmpty,
            reason: 'Мини-симуляция ${sim.id} должна вернуть результаты',
          );

          // Проверяем, что результаты содержат вычисленные ключи
          for (final out in sim.outputs) {
            expect(
              outputs.containsKey(out.key),
              isTrue,
              reason:
                  'Мини-симуляция ${sim.id} должна вычислить выход "${out.key}"',
            );
          }

          // Проверяем хотя бы одно сработавшее заключение
          final matchingConclusions = sim.conclusions.where(
            (c) => c.condition(defaultInputs, outputs),
          );
          expect(
            matchingConclusions,
            isNotEmpty,
            reason:
                'Мини-симуляция ${sim.id} на дефолтных входах должна иметь хотя бы одно заключение',
          );

          for (final c in matchingConclusions) {
            final text = c.textBuilder(defaultInputs, outputs);
            expect(text, isNotEmpty);
          }
        }
      },
    );

    test(
      '5) Каждая числовая задача из каталога инстанциируется детерминированным Rng без исключений',
      () {
        final allNumericTasks = <NumericTaskDefinition>[];
        for (final quiz in kQuizzesCatalog) {
          for (final task in quiz.numericTasks) {
            allNumericTasks.add(task);
          }
        }

        expect(
          allNumericTasks,
          isNotEmpty,
          reason: 'В квизах должны быть числовые задачи',
        );

        for (final task in allNumericTasks) {
          expect(
            task.id,
            isNotEmpty,
            reason: 'Задача должна иметь непустой ID',
          );
          expect(
            task.title,
            isNotEmpty,
            reason: 'Задача ${task.id} должна иметь название',
          );
          expect(
            task.answerFormulaId.startsWith('F'),
            isTrue,
            reason:
                'Задача ${task.id} должна иметь формулу, начинающуюся с F (${task.answerFormulaId})',
          );

          for (var seed = 1; seed <= 50; seed++) {
            final rng = Rng.forDay(42, seed, 'integrity_test');
            final instance = task.instantiate(rng);

            expect(instance.taskId, task.id);
            expect(instance.questionText, isNotEmpty);
            expect(instance.targets, isNotEmpty);
            for (final target in instance.targets) {
              expect(
                target.expectedValue.isFinite,
                isTrue,
                reason:
                    'Задача ${task.id} при seed=$seed вернула нечисловой результат: ${target.expectedValue}',
              );
            }
            expect(instance.solutionSteps, isNotEmpty);
          }
        }
      },
    );

    test(
      '6) У каждого из 32 уроков kAllLessons applyRoute валиден и содержится в AppRoutePaths.allScreenPaths',
      () {
        expect(kAllLessons.length, 32);
        final validPaths = AppRoutePaths.allScreenPaths.toSet();

        for (final lesson in kAllLessons) {
          if (lesson.applyRoute != null) {
            final uri = Uri.parse(lesson.applyRoute!);
            expect(
              validPaths.contains(uri.path),
              isTrue,
              reason:
                  'Урок ${lesson.id} имеет битый applyRoute "${lesson.applyRoute}" (путь "${uri.path}" не найден в AppRoutePaths.allScreenPaths)',
            );
          }
        }
      },
    );

    test(
      '7) Каждая из 20 мини-симуляций в kMiniSimsCatalog подключена через MiniSimBlock в своём уроке',
      () {
        expect(
          kMiniSimsCatalog.length,
          20,
          reason: 'В каталоге должно быть ровно 20 мини-симуляций (E05)',
        );

        for (final sim in kMiniSimsCatalog) {
          final lesson = getLessonById(sim.lessonId);
          expect(
            lesson,
            isNotNull,
            reason:
                'Мини-симуляция ${sim.id} ссылается на несуществующий урок "${sim.lessonId}"',
          );

          final hasMatchingBlock = lesson!.blocks.whereType<MiniSimBlock>().any(
            (b) => b.miniSimId == sim.id,
          );
          expect(
            hasMatchingBlock,
            isTrue,
            reason:
                'Урок ${lesson.id} ("${lesson.title}") не содержит MiniSimBlock с miniSimId == "${sim.id}"',
          );
        }
      },
    );
  });
}
