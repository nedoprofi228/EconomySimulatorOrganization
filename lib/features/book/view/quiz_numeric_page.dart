import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_math_fork/flutter_math.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../content/book/quizzes_catalog.dart';
import '../../../engine/rng.dart';
import '../cubit/book_progress_cubit.dart';
import '../models/quiz_models.dart';

/// Экран задачи с вводом числа (макет N24_quiz_numeric).
class QuizNumericPage extends StatefulWidget {
  final String? taskId;
  final String? quizId;

  const QuizNumericPage({super.key, this.taskId, this.quizId});

  @override
  State<QuizNumericPage> createState() => _QuizNumericPageState();
}

class _QuizNumericPageState extends State<QuizNumericPage> {
  late final QuizDefinition _quiz;
  late NumericTaskDefinition _taskDef;
  late NumericTaskInstance _taskInstance;
  final Map<String, TextEditingController> _controllers = {};
  int _rngSeed = 42;
  bool _checked = false;
  bool _isCorrect = false;

  @override
  void initState() {
    super.initState();
    final targetQuizId = widget.quizId ?? 'qz_L01';
    _quiz = kQuizzesCatalog.firstWhere(
      (q) => q.id == targetQuizId || q.lessonId == targetQuizId,
      orElse: () => kQuizzesCatalog.first,
    );

    if (_quiz.numericTasks.isNotEmpty) {
      if (widget.taskId != null) {
        _taskDef = _quiz.numericTasks.firstWhere(
          (t) => t.id == widget.taskId,
          orElse: () => _quiz.numericTasks.first,
        );
      } else {
        _taskDef = _quiz.numericTasks.first;
      }
    } else {
      _taskDef = kQuizzesCatalog.first.numericTasks.first;
    }

    _generateInstance();
  }

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  void _generateInstance() {
    _rngSeed++;
    final rng = Rng.forDay(_rngSeed, 0, 'quiz_${_taskDef.id}');
    _taskInstance = _taskDef.instantiate(rng);

    _checked = false;
    _isCorrect = false;
    for (final c in _controllers.values) {
      c.dispose();
    }
    _controllers.clear();

    for (final target in _taskInstance.targets) {
      _controllers[target.key] = TextEditingController();
    }
  }

  void _switchTask(NumericTaskDefinition newDef) {
    setState(() {
      _taskDef = newDef;
      _generateInstance();
    });
  }

  void _checkAnswer() {
    var allCorrect = true;
    for (final target in _taskInstance.targets) {
      final text =
          _controllers[target.key]?.text.trim().replaceAll(',', '.') ?? '';
      final parsed = double.tryParse(text);
      if (parsed == null || !target.isCorrect(parsed)) {
        allCorrect = false;
        break;
      }
    }

    setState(() {
      _checked = true;
      _isCorrect = allCorrect;
    });

    if (!allCorrect) {
      try {
        context.read<BookProgressCubit>().recordMistake(_quiz.lessonId);
      } catch (_) {}
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _taskInstance.title,
              style: AppTextStyles.titleMedium.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              'Числовая задача · Урок ${_quiz.lessonId}',
              style: AppTextStyles.labelSmall.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: AppSpacing.screenPadding,
          children: [
            // Тег экрана для автоматических проверок
            Align(
              alignment: Alignment.centerRight,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: 2,
                ),
                decoration: BoxDecoration(
                  color: AppColors.surfaceSubtle,
                  borderRadius: AppSpacing.borderRadiusSm,
                  border: Border.all(color: AppColors.cardBorder),
                ),
                child: const Text(
                  'N24_quiz_numeric',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.xs),

            // Выбор задачи, если в уроке их несколько
            if (_quiz.numericTasks.length > 1) ...[
              Wrap(
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xs,
                children: [
                  for (final task in _quiz.numericTasks)
                    ChoiceChip(
                      label: Text(task.title),
                      selected: task.id == _taskDef.id,
                      onSelected: (selected) {
                        if (selected) {
                          _switchTask(task);
                        }
                      },
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
            ],

            // Карточка условия задачи
            Card(
              elevation: 0,
              shape: const RoundedRectangleBorder(
                borderRadius: AppSpacing.borderRadiusMd,
                side: BorderSide(color: AppColors.cardBorder),
              ),
              child: Padding(
                padding: AppSpacing.cardPadding,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.calculate_outlined,
                          color: AppColors.primary,
                          size: 20,
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Expanded(
                          child: Text(
                            'Условие задачи',
                            style: AppTextStyles.titleSmall.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        TextButton.icon(
                          onPressed: () {
                            setState(() {
                              _generateInstance();
                            });
                          },
                          icon: const Icon(Icons.refresh, size: 16),
                          label: const Text('Новые числа'),
                          style: TextButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      _taskInstance.questionText,
                      style: AppTextStyles.bodyMedium.copyWith(
                        height: 1.4,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm,
                        vertical: AppSpacing.xs,
                      ),
                      decoration: const BoxDecoration(
                        color: AppColors.surfaceSubtle,
                        borderRadius: AppSpacing.borderRadiusSm,
                      ),
                      child: Text(
                        'Формула движка: ${_taskDef.answerFormulaId} · Допуск: ±${_taskInstance.targets.first.tolerance}',
                        style: AppTextStyles.labelSmall.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),

            // Поля ввода ответа
            for (final target in _taskInstance.targets) ...[
              Card(
                elevation: 0,
                shape: const RoundedRectangleBorder(
                  borderRadius: AppSpacing.borderRadiusMd,
                  side: BorderSide(color: AppColors.cardBorder),
                ),
                child: Padding(
                  padding: AppSpacing.cardPadding,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        target.label,
                        style: AppTextStyles.titleSmall.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      TextField(
                        controller: _controllers[target.key],
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                          signed: true,
                        ),
                        decoration: InputDecoration(
                          hintText: 'Введите расчётное значение',
                          suffixText: target.unit.isNotEmpty
                              ? target.unit
                              : null,
                          border: const OutlineInputBorder(
                            borderRadius: AppSpacing.borderRadiusSm,
                          ),
                          filled: true,
                          fillColor: AppColors.surface,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
            ],

            // Кнопка проверки
            FilledButton.icon(
              onPressed: _checkAnswer,
              icon: const Icon(Icons.check),
              label: const Text('Проверить ответ'),
            ),
            const SizedBox(height: AppSpacing.md),

            // Результат проверки
            if (_checked) ...[
              Card(
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: AppSpacing.borderRadiusMd,
                  side: BorderSide(
                    color: _isCorrect ? AppColors.primary : AppColors.warning,
                  ),
                ),
                color: _isCorrect
                    ? AppColors.primaryLight
                    : AppColors.surfaceSubtle,
                child: Padding(
                  padding: AppSpacing.cardPadding,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            _isCorrect
                                ? Icons.check_circle
                                : Icons.warning_amber_rounded,
                            color: _isCorrect
                                ? AppColors.primary
                                : AppColors.warning,
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          Text(
                            _isCorrect
                                ? 'Верно! Расчёт точен'
                                : 'Ответ отличается от эталонного',
                            style: AppTextStyles.titleSmall.copyWith(
                              fontWeight: FontWeight.w700,
                              color: _isCorrect
                                  ? AppColors.primaryDark
                                  : AppColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      for (final target in _taskInstance.targets) ...[
                        Text(
                          'Эталонный ответ: ${target.expectedValue.toStringAsFixed(target.decimals)} ${target.unit}',
                          style: AppTextStyles.bodyMedium.copyWith(
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
            ],

            // Пошаговое решение
            if (_checked) ...[
              Card(
                elevation: 0,
                shape: const RoundedRectangleBorder(
                  borderRadius: AppSpacing.borderRadiusMd,
                  side: BorderSide(color: AppColors.cardBorder),
                ),
                child: Padding(
                  padding: AppSpacing.cardPadding,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.menu_book_outlined,
                            size: 18,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          Text(
                            'Пошаговое решение',
                            style: AppTextStyles.titleSmall.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      const Divider(height: AppSpacing.lg),
                      for (
                        var i = 0;
                        i < _taskInstance.solutionSteps.length;
                        i++
                      ) ...[
                        _buildSolutionStep(
                          i + 1,
                          _taskInstance.solutionSteps[i],
                        ),
                        if (i < _taskInstance.solutionSteps.length - 1)
                          const SizedBox(height: AppSpacing.md),
                      ],
                    ],
                  ),
                ),
              ),
            ],

            const SizedBox(height: AppSpacing.xl),
          ],
        ),
      ),
    );
  }

  Widget _buildSolutionStep(int stepNum, NumericSolutionStep step) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Шаг $stepNum. ${step.title}',
          style: AppTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 4),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: AppSpacing.xs,
          ),
          decoration: const BoxDecoration(
            color: AppColors.surfaceSubtle,
            borderRadius: AppSpacing.borderRadiusSm,
          ),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Math.tex(
              step.formulaTex,
              textStyle: AppTextStyles.bodyMedium.copyWith(
                color: AppColors.primaryDark,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          step.explanation,
          style: AppTextStyles.bodySmall.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }
}
