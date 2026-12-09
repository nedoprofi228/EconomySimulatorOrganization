import 'package:flutter/material.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_text_styles.dart';

/// Блок управления вечерней уценкой («после 18:00») на вкладке «Цены и спрос» (§2.5, §3.6, D08).
class EveningDiscountCard extends StatelessWidget {
  const EveningDiscountCard({
    required this.currentDiscount,
    required this.isFeatureEnabled,
    required this.onChanged,
    super.key,
  });

  final double currentDiscount;
  final bool isFeatureEnabled;
  final ValueChanged<double> onChanged;

  static const List<({double value, String label})> _options = [
    (value: 0.0, label: 'Выкл'),
    (value: 0.20, label: '−20%'),
    (value: 0.30, label: '−30%'),
    (value: 0.40, label: '−40%'),
  ];

  @override
  Widget build(BuildContext context) {
    final hasCannibalization = currentDiscount >= 0.30;
    final badgeText = currentDiscount <= 0.0
        ? 'Выкл'
        : '−${(currentDiscount * 100).round()}%';

    return Card(
      key: const Key('evening_discount_card'),
      child: Padding(
        padding: AppSpacing.cardPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Вечерняя уценка (после 18:00)',
                    style: AppTextStyles.titleLarge,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: hasCannibalization
                        ? AppColors.warningLight
                        : currentDiscount > 0
                        ? AppColors.primaryLight
                        : AppColors.surfaceSubtle,
                    borderRadius: AppSpacing.borderRadiusPill,
                  ),
                  child: Text(
                    badgeText,
                    style: AppTextStyles.badge.copyWith(
                      color: hasCannibalization
                          ? AppColors.warningDark
                          : currentDiscount > 0
                          ? AppColors.primaryDark
                          : AppColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              children: [
                for (final opt in _options)
                  ChoiceChip(
                    key: Key(
                      'evening_discount_chip_${(opt.value * 100).round()}',
                    ),
                    label: Text(opt.label),
                    selected: (currentDiscount - opt.value).abs() < 1e-6,
                    onSelected: (_) => onChanged(opt.value),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Container(
              padding: const EdgeInsets.all(AppSpacing.sm),
              decoration: BoxDecoration(
                color: hasCannibalization
                    ? AppColors.warningLight
                    : AppColors.surfaceSubtle,
                borderRadius: AppSpacing.borderRadiusSm,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    hasCannibalization
                        ? Icons.warning_amber_rounded
                        : Icons.info_outline_rounded,
                    size: 16,
                    color: hasCannibalization
                        ? AppColors.warningDark
                        : AppColors.textSecondary,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: Text(
                      !isFeatureEnabled
                          ? 'В режиме «По методичке» вечерняя уценка не влияет на продажи; в режиме «Живое предприятие» снижает списание остатков.'
                          : 'Снижает списание порчи, но при скидке ≥ 30% часть дневных покупателей ждёт вечера.',
                      style: AppTextStyles.bodySmall.copyWith(
                        color: hasCannibalization
                            ? AppColors.warningDark
                            : AppColors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
