import 'package:flutter/material.dart';
import 'package:flutter_math_fork/flutter_math.dart';
import 'package:go_router/go_router.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_text_styles.dart';

/// Экран пошагового разбора формулы урока (макет N23_lesson_breakdown).
class LessonBreakdownPage extends StatelessWidget {
  const LessonBreakdownPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Разбор по шагам', style: AppTextStyles.titleMedium),
            Text(
              'Пошаговый расчёт себестоимости F148',
              style: AppTextStyles.labelSmall.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
        actions: [
          Container(
            margin: const EdgeInsets.symmetric(vertical: 12),
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: 2,
            ),
            decoration: const BoxDecoration(
              color: AppColors.primaryLight,
              borderRadius: AppSpacing.borderRadiusSm,
            ),
            child: Text(
              'N23_lesson_breakdown',
              style: AppTextStyles.labelSmall.copyWith(
                color: AppColors.primaryDark,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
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
                    onPressed: () => context.go('/book/lesson/simulation'),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  ActionChip(
                    avatar: const Icon(Icons.menu_book_rounded, size: 16),
                    label: const Text('Теория урока'),
                    onPressed: () => context.go('/book/lesson'),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  ActionChip(
                    avatar: const Icon(Icons.quiz_outlined, size: 16),
                    label: const Text('Тест'),
                    onPressed: () => context.go('/book/quiz'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),

            // Карточка формулы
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
                        const Text(
                          'Формула расчёта',
                          style: AppTextStyles.titleMedium,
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
                            'F148',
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
                      child: Math.tex(
                        r'C_{ед} = V + \frac{F}{Q}',
                        textStyle: AppTextStyles.headlineMedium,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),

            // Шаг 1
            _buildStepCard(
              stepNumber: 1,
              title: 'Определение исходных данных пекарни',
              content:
                  '• Переменные затраты на батон: V = 0,53 Br\n'
                  '• Постоянные затраты в день: F = 296,00 Br\n'
                  '• Дневной план выпечки: Q = 650 шт.',
            ),
            const SizedBox(height: AppSpacing.sm),

            // Шаг 2
            _buildStepCard(
              stepNumber: 2,
              title: 'Распределение постоянных затрат на единицу',
              content:
                  'Находим долю постоянных расходов в одном изделии:\n'
                  'F / Q = 296 / 650 = 0,455 Br/шт.',
              mathTex:
                  r'\frac{F}{Q} = \frac{296}{650} \approx 0{,}455\text{ Br}',
            ),
            const SizedBox(height: AppSpacing.sm),

            // Шаг 3
            _buildStepCard(
              stepNumber: 3,
              title: 'Сложение с переменными затратами',
              content:
                  'Суммируем прямые затраты на сырьё и долю постоянных расходов:\n'
                  'C_ед = 0,53 + 0,455 = 0,985 Br (округлённо 0,99 Br).',
              mathTex: r'C_{ед} = 0{,}53 + 0{,}455 = 0{,}985\text{ Br}',
            ),
            const SizedBox(height: AppSpacing.md),

            // Итоговый вывод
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
            const SizedBox(height: AppSpacing.lg),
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
