import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../content/book/quizzes_catalog.dart';
import '../cubit/book_progress_cubit.dart';
import '../models/quiz_models.dart';

/// Экран проверки знаний: тест с выбором ответа (макет 11_knowledge_quiz).
class KnowledgeQuizPage extends StatefulWidget {
  final String? quizId;

  const KnowledgeQuizPage({super.key, this.quizId});

  @override
  State<KnowledgeQuizPage> createState() => _KnowledgeQuizPageState();
}

class _KnowledgeQuizPageState extends State<KnowledgeQuizPage> {
  late final QuizDefinition _quiz;
  final Map<int, int> _selectedAnswers = {};
  bool _submitted = false;

  @override
  void initState() {
    super.initState();
    final targetId = widget.quizId ?? 'qz_L01';
    _quiz = kQuizzesCatalog.firstWhere(
      (q) => q.id == targetId || q.lessonId == targetId,
      orElse: () => kQuizzesCatalog.first,
    );
  }

  int get _correctCount {
    var count = 0;
    for (var i = 0; i < _quiz.choiceQuestions.length; i++) {
      if (_selectedAnswers[i] == _quiz.choiceQuestions[i].correctIndex) {
        count++;
      }
    }
    return count;
  }

  void _submitQuiz() {
    setState(() {
      _submitted = true;
    });
    final score = _quiz.choiceQuestions.isNotEmpty
        ? ((_correctCount / _quiz.choiceQuestions.length) * 100).round()
        : 100;
    try {
      context.read<BookProgressCubit>().recordQuizScore(_quiz.id, score);
      if (_correctCount < _quiz.choiceQuestions.length) {
        context.read<BookProgressCubit>().recordMistake(_quiz.lessonId);
      }
    } catch (_) {}
  }

  void _resetQuiz() {
    setState(() {
      _selectedAnswers.clear();
      _submitted = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _quiz.title,
              style: AppTextStyles.titleMedium.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              'Тест с выбором ответа · Урок ${_quiz.lessonId}',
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
            // Тег идентификатора экрана для тестов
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
                  '11_knowledge_quiz',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.xs),

            // Карточка статуса / прогресса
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
                          Icons.quiz_outlined,
                          color: AppColors.primary,
                          size: 20,
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Expanded(
                          child: Text(
                            'Проверка понимания концепций',
                            style: AppTextStyles.titleSmall.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'Выберите правильный вариант ответа в каждом вопросе. '
                      'После ответа откроется экономическое пояснение.',
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                    if (_submitted) ...[
                      const Divider(height: AppSpacing.lg),
                      Row(
                        children: [
                          Icon(
                            _correctCount == _quiz.choiceQuestions.length
                                ? Icons.check_circle_outline
                                : Icons.info_outline,
                            color: _correctCount == _quiz.choiceQuestions.length
                                ? AppColors.primary
                                : AppColors.warning,
                            size: 22,
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Результат: $_correctCount из ${_quiz.choiceQuestions.length} верно',
                                  style: AppTextStyles.titleSmall.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color:
                                        _correctCount ==
                                            _quiz.choiceQuestions.length
                                        ? AppColors.primary
                                        : AppColors.textPrimary,
                                  ),
                                ),
                                Text(
                                  'Набрано: ${((_correctCount / _quiz.choiceQuestions.length) * 100).round()}% баллов',
                                  style: AppTextStyles.bodySmall.copyWith(
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          OutlinedButton(
                            onPressed: _resetQuiz,
                            child: const Text('Сначала'),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),

            // Вопросы теста
            for (var i = 0; i < _quiz.choiceQuestions.length; i++) ...[
              _buildQuestionCard(i, _quiz.choiceQuestions[i]),
              const SizedBox(height: AppSpacing.md),
            ],

            // Кнопка подтверждения / перехода
            if (!_submitted)
              FilledButton.icon(
                onPressed:
                    _selectedAnswers.length == _quiz.choiceQuestions.length
                    ? _submitQuiz
                    : null,
                icon: const Icon(Icons.check),
                label: Text(
                  _selectedAnswers.length == _quiz.choiceQuestions.length
                      ? 'Проверить ответы'
                      : 'Ответьте на все вопросы (${_selectedAnswers.length}/${_quiz.choiceQuestions.length})',
                ),
              )
            else if (_quiz.numericTasks.isNotEmpty) ...[
              FilledButton.icon(
                onPressed: () {
                  context.push('/book/quiz/numeric?quizId=${_quiz.id}');
                },
                icon: const Icon(Icons.calculate_outlined),
                label: const Text('Перейти к числовой задаче'),
              ),
              const SizedBox(height: AppSpacing.sm),
            ],

            const SizedBox(height: AppSpacing.xl),
          ],
        ),
      ),
    );
  }

  Widget _buildQuestionCard(int index, ChoiceQuestion q) {
    final selectedOption = _selectedAnswers[index];

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: AppSpacing.borderRadiusMd,
        side: BorderSide(
          color: _submitted
              ? (selectedOption == q.correctIndex
                    ? AppColors.primary
                    : AppColors.danger)
              : AppColors.cardBorder,
        ),
      ),
      child: Padding(
        padding: AppSpacing.cardPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  radius: 12,
                  backgroundColor: AppColors.surfaceSubtle,
                  child: Text(
                    '${index + 1}',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Text(
                    q.question,
                    style: AppTextStyles.titleSmall.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),

            // Варианты ответа
            for (var optIdx = 0; optIdx < q.options.length; optIdx++) ...[
              _buildOptionTile(index, q, optIdx),
            ],

            // Пояснение после отправки
            if (_submitted) ...[
              const SizedBox(height: AppSpacing.sm),
              Container(
                width: double.infinity,
                padding: AppSpacing.cardPadding,
                decoration: BoxDecoration(
                  color: selectedOption == q.correctIndex
                      ? AppColors.primaryLight
                      : AppColors.surfaceSubtle,
                  borderRadius: AppSpacing.borderRadiusSm,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          selectedOption == q.correctIndex
                              ? Icons.check_circle
                              : Icons.info_outline,
                          size: 16,
                          color: selectedOption == q.correctIndex
                              ? AppColors.primary
                              : AppColors.primaryDark,
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Text(
                          'Пояснение',
                          style: AppTextStyles.labelMedium.copyWith(
                            fontWeight: FontWeight.w700,
                            color: selectedOption == q.correctIndex
                                ? AppColors.primary
                                : AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      q.explanation,
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildOptionTile(
    int questionIndex,
    ChoiceQuestion q,
    int optionIndex,
  ) {
    final isSelected = _selectedAnswers[questionIndex] == optionIndex;
    final isCorrect = q.correctIndex == optionIndex;

    Color? tileColor;
    if (_submitted) {
      if (isCorrect) {
        tileColor = AppColors.primaryLight;
      } else if (isSelected) {
        tileColor = AppColors.dangerLight;
      }
    }

    return InkWell(
      onTap: _submitted
          ? null
          : () {
              setState(() {
                _selectedAnswers[questionIndex] = optionIndex;
              });
            },
      borderRadius: AppSpacing.borderRadiusSm,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 3),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.sm,
        ),
        decoration: BoxDecoration(
          color: tileColor,
          borderRadius: AppSpacing.borderRadiusSm,
          border: Border.all(
            color: isSelected
                ? (_submitted
                      ? (isCorrect ? AppColors.primary : AppColors.danger)
                      : AppColors.primary)
                : AppColors.cardBorder,
          ),
        ),
        child: Row(
          children: [
            Icon(
              isSelected
                  ? Icons.radio_button_checked
                  : Icons.radio_button_unchecked,
              size: 20,
              color: isSelected
                  ? (_submitted
                        ? (isCorrect ? AppColors.primary : AppColors.danger)
                        : AppColors.primary)
                  : AppColors.textSecondary,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                q.options[optionIndex],
                style: AppTextStyles.bodyMedium.copyWith(
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                  color: _submitted && isCorrect
                      ? AppColors.primaryDark
                      : AppColors.textPrimary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
