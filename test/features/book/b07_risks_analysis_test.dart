import 'package:flutter_test/flutter_test.dart';
import 'package:economic_lab/content/book/lessons/lessons_catalog.dart';
import 'package:economic_lab/content/book/mini_sims_catalog.dart';
import 'package:economic_lab/content/book/quizzes_catalog.dart';
import 'package:economic_lab/engine/money.dart';
import 'package:economic_lab/engine/rng.dart';
import 'package:economic_lab/features/book/models/book_models.dart';

void main() {
  group('B07: Разделы 11-12 Риски, антикризис и экономический анализ', () {
    test(
      '1) Уроки 11.1, 11.2, 12.1, 12.2, 12.3 зарегистрированы в каталоге',
      () {
        final ids = ['11.1', '11.2', '12.1', '12.2', '12.3'];

        for (final id in ids) {
          final lesson = getLessonById(id);
          expect(lesson, isNotNull, reason: 'Урок $id должен быть в каталоге');
          expect(lesson!.id, id);
          expect(lesson.title, isNotEmpty);
          expect(lesson.blocks, isNotEmpty);

          // Проверяем обязательные блоки
          expect(lesson.blocks.any((b) => b is TextBlock), isTrue);
          expect(lesson.blocks.any((b) => b is DefinitionBlock), isTrue);
          expect(lesson.blocks.any((b) => b is FormulaBlock), isTrue);
          expect(lesson.blocks.any((b) => b is ExampleBlock), isTrue);
          expect(lesson.blocks.any((b) => b is MistakesBlock), isTrue);
          expect(lesson.blocks.any((b) => b is AdviceBlock), isTrue);
          expect(lesson.blocks.any((b) => b is QuizBlock), isTrue);
        }

        // Урок 12.3 содержит мини-симуляцию ms_scenario_whatif
        final l123 = getLessonById('12.3')!;
        final miniSimBlock = l123.blocks.whereType<MiniSimBlock>().firstOrNull;
        expect(miniSimBlock, isNotNull);
        expect(miniSimBlock!.miniSimId, 'ms_scenario_whatif');
      },
    );

    test('2) Мини-симуляция ms_scenario_whatif выполняется корректно', () {
      final sim = kMiniSimsCatalog.firstWhere(
        (s) => s.id == 'ms_scenario_whatif',
      );
      expect(sim.lessonId, '12.3');

      // Дефолтные входы (базовый сценарий 0% изменений)
      final defaultInputs = {
        for (final inp in sim.inputs) inp.key: inp.defaultValue,
      };
      final outputs = sim.calculate(defaultInputs);

      final rev = outputs['new_revenue']?.valueOrNull as Money?;
      final margin = outputs['new_margin']?.valueOrNull as Money?;
      final profit = outputs['new_operating_profit']?.valueOrNull as Money?;
      final deltaPct = outputs['profit_delta_pct']?.valueOrNull as double?;

      expect(rev, isNotNull);
      expect(margin, isNotNull);
      expect(profit, isNotNull);
      expect(deltaPct, isNotNull);

      // Базовые цифры по модели (§11.8)
      expect(rev!.toByn(), closeTo(36535.0, 0.01));
      expect(margin!.toByn(), closeTo(25598.0, 0.01));
      expect(profit!.toByn(), closeTo(3687.0, 0.01));
      expect(deltaPct!, closeTo(0.0, 0.1));

      // Проверка вывода заключения
      final conclusion = sim.conclusions.firstWhere(
        (c) => c.condition(defaultInputs, outputs),
      );
      final text = conclusion.textBuilder(defaultInputs, outputs);
      expect(text, contains('Благоприятный сценарий'));

      // Стресс-тест: спрос -20%, сырье +20%, ФОТ +10%
      final stressInputs = {
        'demand_delta_pct': -20.0,
        'price_delta_pct': 0.0,
        'raw_cost_delta_pct': 20.0,
        'payroll_delta_pct': 10.0,
      };
      final stressOutputs = sim.calculate(stressInputs);
      final stressProfit =
          stressOutputs['new_operating_profit']?.valueOrNull as Money?;
      expect(stressProfit, isNotNull);
      // При таких шоках предприятие терпит убыток
      expect(stressProfit!.kopecks, lessThan(0));
    });

    test(
      '3) Числовые задачи инстанциируются детерминированным Rng без сбоев (100 итераций)',
      () {
        final taskIds = [
          'nt_11_1_downtime',
          'nt_11_2_runway',
          'nt_12_1_index',
          'nt_12_2_factor_profit',
          'nt_12_3_sensitivity',
        ];

        for (final taskId in taskIds) {
          var found = false;
          for (final quiz in kQuizzesCatalog) {
            final t = quiz.numericTasks
                .where((task) => task.id == taskId)
                .firstOrNull;
            if (t != null) {
              found = true;
              for (var seed = 1; seed <= 100; seed++) {
                final rng = Rng.forDay(42, seed, 'b07_test');
                final instance = t.instantiate(rng);
                expect(instance.taskId, taskId);
                expect(instance.questionText, isNotEmpty);
                expect(instance.targets, isNotEmpty);
                for (final target in instance.targets) {
                  expect(target.expectedValue.isFinite, isTrue);
                }
                expect(instance.solutionSteps, isNotEmpty);
              }
              break;
            }
          }
          expect(
            found,
            isTrue,
            reason: 'Задача $taskId должна быть найдена в тестах',
          );
        }
      },
    );

    test(
      '4) Тесты quiz_11_1..quiz_12_3 зарегистрированы с 4 вопросами и задачами',
      () {
        final quizIds = [
          'quiz_11_1',
          'quiz_11_2',
          'quiz_12_1',
          'quiz_12_2',
          'quiz_12_3',
        ];

        for (final qId in quizIds) {
          final quiz = kQuizzesCatalog.firstWhere((q) => q.id == qId);
          expect(quiz.choiceQuestions.length, 4);
          for (final q in quiz.choiceQuestions) {
            expect(q.options.length, 4);
            expect(q.correctIndex, 0);
            expect(q.explanation, isNotEmpty);
          }
          expect(quiz.numericTasks, isNotEmpty);
          expect(quiz.numericTasks.first.lessonId, quiz.lessonId);
          expect(
            quiz.numericTasks.first.answerFormulaId.startsWith('F'),
            isTrue,
          );
        }
      },
    );
  });
}
