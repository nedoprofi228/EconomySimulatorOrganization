import 'package:flutter/foundation.dart';
import '../../../engine/rng.dart';

/// Вопрос с выбором ответа (docs/BOOK.md §2).
@immutable
class ChoiceQuestion {
  final String id;
  final String question;
  final List<String> options;
  final int correctIndex;
  final String explanation;

  const ChoiceQuestion({
    required this.id,
    required this.question,
    required this.options,
    required this.correctIndex,
    required this.explanation,
  });
}

/// Параметр числовой задачи (диапазон и шаг генерации).
@immutable
class NumericTaskParam {
  final String name;
  final String label;
  final String unit;
  final double min;
  final double max;
  final double step;
  final int decimals;

  const NumericTaskParam({
    required this.name,
    required this.label,
    required this.unit,
    required this.min,
    required this.max,
    required this.step,
    this.decimals = 2,
  });

  /// Генерирует случайное дискретное значение в пределах [min, max] с шагом [step].
  double generateValue(Rng rng) {
    if (step <= 0 || max <= min) return min;
    final stepsCount = ((max - min) / step).round();
    final stepIndex = rng.nextInt(stepsCount + 1);
    final val = min + stepIndex * step;
    final factor = _pow10(decimals);
    return (val * factor).round() / factor;
  }

  static double _pow10(int exp) {
    var res = 1.0;
    for (var i = 0; i < exp; i++) {
      res *= 10.0;
    }
    return res;
  }
}

/// Целевое значение ответа числовой задачи.
@immutable
class NumericTaskTarget {
  final String key;
  final String label;
  final String unit;
  final double expectedValue;
  final double tolerance;
  final int decimals;

  const NumericTaskTarget({
    required this.key,
    required this.label,
    required this.unit,
    required this.expectedValue,
    required this.tolerance,
    this.decimals = 2,
  });

  /// Проверяет, совпадает ли введённое пользователем число с правильным с учётом допуска.
  bool isCorrect(double userAnswer) {
    return (userAnswer - expectedValue).abs() <= tolerance + 1e-9;
  }
}

/// Шаг пошагового решения задачи.
@immutable
class NumericSolutionStep {
  final String title;
  final String formulaTex;
  final String explanation;

  const NumericSolutionStep({
    required this.title,
    required this.formulaTex,
    required this.explanation,
  });
}

/// Сгенерированный экземпляр числовой задачи.
@immutable
class NumericTaskInstance {
  final String taskId;
  final String lessonId;
  final String title;
  final String questionText;
  final Map<String, double> paramValues;
  final List<NumericTaskTarget> targets;
  final List<NumericSolutionStep> solutionSteps;

  const NumericTaskInstance({
    required this.taskId,
    required this.lessonId,
    required this.title,
    required this.questionText,
    required this.paramValues,
    required this.targets,
    required this.solutionSteps,
  });
}

/// Определение генератора числовой задачи.
abstract class NumericTaskDefinition {
  final String id;
  final String lessonId;
  final String title;
  final String template;
  final List<NumericTaskParam> params;
  final String answerFormulaId;

  const NumericTaskDefinition({
    required this.id,
    required this.lessonId,
    required this.title,
    required this.template,
    required this.params,
    required this.answerFormulaId,
  });

  /// Создаёт экземпляр задачи со сгенерированными параметрами из [rng].
  NumericTaskInstance instantiate(Rng rng);

  /// Создаёт экземпляр задачи с явно заданными параметрами [values].
  NumericTaskInstance instantiateWithParams(Map<String, double> values);
}

/// Определение теста по уроку (выбор ответа + числовые задачи).
@immutable
class QuizDefinition {
  final String id;
  final String lessonId;
  final String title;
  final List<ChoiceQuestion> choiceQuestions;
  final List<NumericTaskDefinition> numericTasks;

  const QuizDefinition({
    required this.id,
    required this.lessonId,
    required this.title,
    required this.choiceQuestions,
    required this.numericTasks,
  });
}
