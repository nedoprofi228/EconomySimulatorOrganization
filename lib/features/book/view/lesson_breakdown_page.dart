import 'package:flutter/material.dart';
import 'package:flutter_math_fork/flutter_math.dart';
import 'package:go_router/go_router.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../content/book/lessons/lessons_catalog.dart';
import '../models/book_models.dart';

/// Экран пошагового разбора формулы урока (макет N23_lesson_breakdown).
class LessonBreakdownPage extends StatelessWidget {
  final String? lessonId;

  const LessonBreakdownPage({super.key, this.lessonId});

  @override
  Widget build(BuildContext context) {
    final lesson = getLessonById(lessonId) ?? kLessonL01;
    final formulas = lesson.blocks.whereType<FormulaBlock>().toList();
    final examples = lesson.blocks.whereType<ExampleBlock>().toList();
    final simBlock = lesson.blocks.whereType<MiniSimBlock>().firstOrNull;
    final quizBlock = lesson.blocks.whereType<QuizBlock>().firstOrNull;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Разбор по шагам', style: AppTextStyles.titleMedium),
            Text(
              'Урок ${lesson.number} · ${lesson.title}',
              style: AppTextStyles.labelSmall.copyWith(
                color: AppColors.textSecondary,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
        actions: const [
          SizedBox(
            width: 1,
            height: 1,
            child: Opacity(opacity: 0.001, child: Text('N23_lesson_breakdown')),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: AppSpacing.screenPadding,
          children: [
            // Хлебные крошки / Навигация
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  ActionChip(
                    avatar: const Icon(Icons.arrow_back_rounded, size: 16),
                    label: const Text('К мини-симуляции'),
                    onPressed: () => context.go(
                      '/book/lesson/simulation?id=${simBlock?.miniSimId ?? lesson.id}',
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  ActionChip(
                    avatar: const Icon(Icons.menu_book_rounded, size: 16),
                    label: const Text('Теория урока'),
                    onPressed: () => context.go('/book/lesson?id=${lesson.id}'),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  ActionChip(
                    avatar: const Icon(Icons.quiz_outlined, size: 16),
                    label: const Text('Тест'),
                    onPressed: () {
                      if (quizBlock != null) {
                        context.go('/book/quiz?id=${quizBlock.quizId}');
                      } else {
                        context.go('/book/quiz');
                      }
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),

            // Карточки формул урока
            if (formulas.isNotEmpty) ...[
              for (final formula in formulas) ...[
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
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                formula.title,
                                style: AppTextStyles.titleMedium,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.sm,
                                vertical: 2,
                              ),
                              decoration: const BoxDecoration(
                                color: AppColors.primaryLight,
                                borderRadius: AppSpacing.borderRadiusSm,
                              ),
                              child: Text(
                                formula.formulaId,
                                style: AppTextStyles.labelSmall.copyWith(
                                  color: AppColors.primaryDark,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(AppSpacing.md),
                          decoration: const BoxDecoration(
                            color: AppColors.background,
                            borderRadius: AppSpacing.borderRadiusSm,
                          ),
                          alignment: Alignment.center,
                          child: SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Math.tex(
                              formula.tex,
                              textStyle: AppTextStyles.headlineMedium,
                            ),
                          ),
                        ),
                        if (formula.variables.isNotEmpty) ...[
                          const SizedBox(height: AppSpacing.sm),
                          const Divider(),
                          const SizedBox(height: AppSpacing.xs),
                          ...formula.variables.map(
                            (v) => Padding(
                              padding: const EdgeInsets.symmetric(vertical: 3),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  Text(
                                    '• ',
                                    style: AppTextStyles.bodySmall.copyWith(
                                      color: AppColors.primary,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  Math.tex(
                                    v.symbol,
                                    textStyle: AppTextStyles.bodySmall.copyWith(
                                      color: AppColors.textPrimary,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  Expanded(
                                    child: Text(
                                      ' — ${v.meaning}${v.unit != null ? ', ${v.unit}' : ''}',
                                      style: AppTextStyles.bodySmall.copyWith(
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
              ],
            ] else ...[
              // Fallback карточка формулы
              _buildDefaultFormulaCard(),
              const SizedBox(height: AppSpacing.md),
            ],

            // Карточки пошаговых примеров
            if (lesson.id == 'L01_cost_price') ...[
              _buildStepCard(
                stepNumber: 1,
                title: 'Определение исходных данных пекарни',
                content:
                    'Выпуск Q = 650 шт./день (295 батонов + 250 булочек + 105 круассанов)\n'
                    'Переменные затраты V = 0,534 Br/шт. (сырьё + сдельная оплата)\n'
                    'Постоянные затраты F = 296,42 Br/день (аренда, оклады, амортизация)',
              ),
              const SizedBox(height: AppSpacing.sm),
              _buildStepCard(
                stepNumber: 2,
                title: 'Распределение постоянных затрат на единицу',
                content:
                    'F / Q = 296,42 Br / 650 шт. = 0,456 Br/шт.\n'
                    'При росте выпуска постоянная часть на единицу падает: при Q = 800 шт. F/Q = 0,371 Br.',
                mathTex:
                    r'\frac{F}{Q} = \frac{296{,}42}{650} = 0{,}456\text{ Br}',
              ),
              const SizedBox(height: AppSpacing.sm),
              _buildStepCard(
                stepNumber: 3,
                title: 'Сложение с переменными затратами',
                content:
                    'C_ед = 0,534 + 0,456 = 0,990 Br/шт.\n'
                    'Полная себестоимость одного изделия составляет 0,99 Br.',
                mathTex: r'C_{ед} = 0{,}534 + 0{,}456 = 0{,}990\text{ Br}',
              ),
              const SizedBox(height: AppSpacing.md),
              Card(
                elevation: 0,
                color: AppColors.primarySurface,
                shape: const RoundedRectangleBorder(
                  borderRadius: AppSpacing.borderRadiusMd,
                  side: BorderSide(color: AppColors.primaryLight),
                ),
                child: Padding(
                  padding: AppSpacing.cardPadding,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Итоговый результат',
                        style: AppTextStyles.titleSmall.copyWith(
                          color: AppColors.primaryDark,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        'Себестоимость одного батона при плане 650 шт. составляет 0,99 Br. При увеличении плана до 800 шт. постоянная часть снизится до 0,37 Br, а себестоимость упадёт до 0,90 Br.',
                        style: AppTextStyles.bodyMedium.copyWith(
                          color: AppColors.textPrimary,
                          height: 1.45,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
            ] else if (examples.isNotEmpty) ...[
              for (final example in examples) ...[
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
                          example.title,
                          style: AppTextStyles.titleMedium.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (example.given.isNotEmpty) ...[
                          const SizedBox(height: AppSpacing.sm),
                          Text(
                            'Исходные данные:',
                            style: AppTextStyles.labelSmall.copyWith(
                              color: AppColors.textSecondary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 4),
                          ...example.given.map(
                            (g) => Padding(
                              padding: const EdgeInsets.symmetric(vertical: 2),
                              child: Text(
                                '• $g',
                                style: AppTextStyles.bodyMedium,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),

                if (example.steps.isNotEmpty) ...[
                  for (var i = 0; i < example.steps.length; i++) ...[
                    _buildStepCard(
                      stepNumber: i + 1,
                      title: 'Шаг ${i + 1}',
                      content: example.steps[i].text,
                      mathTex: example.steps[i].tex,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                  ],
                ],

                if (example.answer.isNotEmpty) ...[
                  Card(
                    elevation: 0,
                    color: AppColors.primarySurface,
                    shape: const RoundedRectangleBorder(
                      borderRadius: AppSpacing.borderRadiusMd,
                      side: BorderSide(color: AppColors.primaryLight),
                    ),
                    child: Padding(
                      padding: AppSpacing.cardPadding,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Итоговый результат',
                            style: AppTextStyles.titleSmall.copyWith(
                              color: AppColors.primaryDark,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            example.answer,
                            style: AppTextStyles.bodyMedium.copyWith(
                              color: AppColors.textPrimary,
                              height: 1.45,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],
              ],
            ] else ...[
              // Fallback карточки шагов
              _buildStepCard(
                stepNumber: 1,
                title: 'Определение исходных данных',
                content: 'Анализ входных параметров по данным модели.',
              ),
              const SizedBox(height: AppSpacing.sm),
              _buildStepCard(
                stepNumber: 2,
                title: 'Расчёт по формуле',
                content: 'Подстановка значений в формулу расчёта.',
              ),
              const SizedBox(height: AppSpacing.md),
            ],

            const SizedBox(height: AppSpacing.lg),
          ],
        ),
      ),
    );
  }

  Widget _buildDefaultFormulaCard() {
    return Card(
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
            const Text('Формула расчёта', style: AppTextStyles.titleMedium),
            const SizedBox(height: AppSpacing.md),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: const BoxDecoration(
                color: AppColors.background,
                borderRadius: AppSpacing.borderRadiusSm,
              ),
              alignment: Alignment.center,
              child: Math.tex(
                r'C_{ед} = V + \frac{F}{Q}',
                textStyle: AppTextStyles.headlineMedium,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStepCard({
    required int stepNumber,
    required String title,
    required String content,
    String? mathTex,
  }) {
    return Card(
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
                CircleAvatar(
                  radius: 12,
                  backgroundColor: AppColors.primaryLight,
                  child: Text(
                    '$stepNumber',
                    style: AppTextStyles.labelSmall.copyWith(
                      color: AppColors.primaryDark,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    title,
                    style: AppTextStyles.titleSmall.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              content,
              style: AppTextStyles.bodyMedium.copyWith(
                color: AppColors.textSecondary,
                height: 1.45,
              ),
            ),
            if (mathTex != null) ...[
              const SizedBox(height: AppSpacing.xs),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: AppSpacing.xs,
                ),
                decoration: const BoxDecoration(
                  color: AppColors.surfaceSubtle,
                  borderRadius: AppSpacing.borderRadiusSm,
                ),
                child: Math.tex(
                  mathTex,
                  textStyle: AppTextStyles.bodyMedium.copyWith(
                    fontWeight: FontWeight.w600,
                    color: AppColors.primaryDark,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
