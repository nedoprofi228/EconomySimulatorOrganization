import 'package:flutter/material.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_text_styles.dart';

/// Карточка выбора отчётного периода со стрелками назад/вперёд (макеты N02, N17, N18, N19).
class PeriodSelectorCard extends StatelessWidget {
  final String periodLabel;
  final String title;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;

  const PeriodSelectorCard({
    super.key,
    required this.periodLabel,
    this.title = 'Отчётный период',
    this.onPrevious,
    this.onNext,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.cardBorder),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.md,
        ),
        child: Row(
          children: [
            IconButton(
              icon: const Icon(Icons.arrow_back),
              color: onPrevious != null
                  ? AppColors.textPrimary
                  : AppColors.textMuted,
              onPressed: onPrevious,
              tooltip: 'Предыдущий период',
            ),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    style: AppTextStyles.labelSmall.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    periodLabel,
                    style: AppTextStyles.titleMedium.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
            IconButton(
              icon: const Icon(Icons.arrow_forward),
              color: onNext != null
                  ? AppColors.textPrimary
                  : AppColors.textMuted,
              onPressed: onNext,
              tooltip: 'Следующий период',
            ),
          ],
        ),
      ),
    );
  }
}
