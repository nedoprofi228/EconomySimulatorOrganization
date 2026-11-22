import 'package:flutter/material.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/format/money_format.dart';
import '../../../engine/reports/operation_feed.dart';

/// Карточка ленты операций предприятия (макеты 03_business_dashboard и N14).
class OperationFeedCard extends StatelessWidget {
  final List<FeedItem> items;

  const OperationFeedCard({super.key, required this.items});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      shape: const RoundedRectangleBorder(
        borderRadius: AppSpacing.borderRadiusMd,
        side: BorderSide(color: AppColors.cardBorder),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Лента операций', style: AppTextStyles.titleMedium),
            const SizedBox(height: AppSpacing.md),
            if (items.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                child: Center(
                  child: Text(
                    'Пока нет совершённых операций',
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: AppColors.textMuted,
                    ),
                  ),
                ),
              )
            else
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: items.take(8).length,
                separatorBuilder: (context, index) => const Divider(
                  height: AppSpacing.md,
                  thickness: 0.5,
                  color: AppColors.cardBorder,
                ),
                itemBuilder: (context, index) {
                  final item = items[index];
                  return _FeedRow(item: item);
                },
              ),
          ],
        ),
      ),
    );
  }
}

class _FeedRow extends StatelessWidget {
  final FeedItem item;

  const _FeedRow({required this.item});

  @override
  Widget build(BuildContext context) {
    final iconData = switch (item.type) {
      FeedItemType.sales => Icons.receipt_long,
      FeedItemType.supplies => Icons.local_shipping,
      FeedItemType.payroll => Icons.badge_outlined,
      FeedItemType.tax => Icons.account_balance_outlined,
      FeedItemType.credit => Icons.credit_score,
      FeedItemType.fixedExpense => Icons.business,
      FeedItemType.maintenance => Icons.build_outlined,
      FeedItemType.penalty => Icons.error_outline,
      FeedItemType.other => Icons.swap_horiz,
    };

    final isExpense = item.type != FeedItemType.sales;
    final iconBgColor = item.type == FeedItemType.penalty
        ? AppColors.dangerLight
        : (item.type == FeedItemType.sales
              ? AppColors.primaryLight
              : AppColors.surfaceSubtle);

    final iconColor = item.type == FeedItemType.penalty
        ? AppColors.danger
        : (item.type == FeedItemType.sales
              ? AppColors.primary
              : AppColors.textSecondary);

    return Row(
      children: [
        // Иконка типа
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: iconBgColor,
            borderRadius: AppSpacing.borderRadiusSm,
          ),
          child: Icon(iconData, size: 16, color: iconColor),
        ),
        const SizedBox(width: AppSpacing.sm),

        // Дата / Метка времени
        SizedBox(
          width: 60,
          child: Text(
            '${item.date.day} ${_monthNameShort(item.date.month)}',
            style: AppTextStyles.labelSmall.copyWith(
              color: AppColors.textMuted,
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.xs),

        // Заголовок
        Expanded(
          child: Text(
            item.title,
            style: AppTextStyles.bodyMedium.copyWith(
              fontWeight: FontWeight.w500,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(width: AppSpacing.sm),

        // Сумма
        Text(
          '${isExpense ? "−" : "+"}${formatMoney(item.amount)}',
          style: AppTextStyles.labelLarge.copyWith(
            fontWeight: FontWeight.w600,
            color: item.type == FeedItemType.penalty
                ? AppColors.danger
                : (item.type == FeedItemType.sales
                      ? AppColors.primary
                      : AppColors.textPrimary),
          ),
        ),
      ],
    );
  }

  String _monthNameShort(int month) {
    return switch (month) {
      1 => 'янв.',
      2 => 'февр.',
      3 => 'мар.',
      4 => 'апр.',
      5 => 'мая',
      6 => 'июн.',
      7 => 'июл.',
      8 => 'авг.',
      9 => 'сент.',
      10 => 'окт.',
      11 => 'нояб.',
      12 => 'дек.',
      _ => '',
    };
  }
}
