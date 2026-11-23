import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/format/date_format.dart';
import '../../../engine/calendar.dart';

/// Детальный экран управленческого решения или события (макет 05_decision_result / detail).
class DecisionDetailPage extends StatelessWidget {
  final Map<String, dynamic>? data;

  const DecisionDetailPage({super.key, this.data});

  @override
  Widget build(BuildContext context) {
    final title = data?['title'] as String? ?? 'Управленческое решение';
    final variant = data?['variant'] as String? ?? 'Принятые параметры';
    final effectDescription =
        data?['effectDescription'] as String? ??
        'Решение вступило в силу и отражено в показателях предприятия.';
    final date = data?['date'] is SimDate
        ? data!['date'] as SimDate
        : const SimDate(2026, 1, 1);
    final lessonId = data?['lessonId'] as String?;
    final isNegative = data?['isNegative'] as bool? ?? false;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Разбор решения', style: AppTextStyles.titleMedium),
        elevation: 0,
        actions: const [
          Offstage(offstage: true, child: Text('decision_detail')),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: AppSpacing.screenPadding,
          children: [
            // Карточка статуса решения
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
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.sm,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: isNegative
                                ? AppColors.dangerLight
                                : AppColors.primaryLight,
                            borderRadius: AppSpacing.borderRadiusSm,
                          ),
                          child: Text(
                            isNegative ? 'Высокий риск' : 'Утверждено',
                            style: AppTextStyles.labelSmall.copyWith(
                              color: isNegative
                                  ? AppColors.danger
                                  : AppColors.primaryDark,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        Text(
                          formatSimDate(date),
                          style: AppTextStyles.labelSmall.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(title, style: AppTextStyles.headlineMedium),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'Выбранный вариант / действие: $variant',
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),

            // Экономический эффект и последствия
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
                    const Text(
                      'Экономический эффект',
                      style: AppTextStyles.titleMedium,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      effectDescription,
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: AppColors.textPrimary,
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Container(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      decoration: const BoxDecoration(
                        color: AppColors.surfaceSubtle,
                        borderRadius: AppSpacing.borderRadiusSm,
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.info_outline,
                            size: 20,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: Text(
                              'Все финансовые результаты отражены в бухгалтерских регистрах и отчётах предприятия.',
                              style: AppTextStyles.bodySmall.copyWith(
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),

            if (lessonId != null) ...[
              FilledButton.icon(
                icon: const Icon(Icons.menu_book_outlined),
                label: const Text('Открыть тему в учебнике'),
                onPressed: () => context.push('/book/lesson?id=$lessonId'),
              ),
              const SizedBox(height: AppSpacing.sm),
            ],

            OutlinedButton(
              onPressed: () => Navigator.of(context).maybePop(),
              child: const Text('Вернуться в историю решений'),
            ),
          ],
        ),
      ),
    );
  }
}
