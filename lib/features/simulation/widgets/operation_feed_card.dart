import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/format/date_format.dart';
import '../../../core/format/money_format.dart';
import '../../../core/widgets/app_bottom_sheet.dart';
import '../../../core/widgets/value_row.dart';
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
                  height: AppSpacing.sm,
                  thickness: 0.5,
                  color: AppColors.cardBorder,
                ),
                itemBuilder: (context, index) {
                  final item = items[index];
                  return _FeedRow(
                    item: item,
                    onTap: () => _showOperationDetails(context, item),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }

  void _showOperationDetails(BuildContext context, FeedItem item) {
    final isExpense = item.type != FeedItemType.sales;
    final categoryName = _categoryLabel(item.type);
    final relatedLessonId = _relatedLessonId(item.type);

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) => AppBottomSheet(
        title: item.title,
        subtitle: '$categoryName · ${formatSimDate(item.date)}',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Сумма операции
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: item.type == FeedItemType.penalty
                    ? AppColors.dangerLight
                    : (item.type == FeedItemType.sales
                          ? AppColors.primaryLight
                          : AppColors.surfaceSubtle),
                borderRadius: AppSpacing.borderRadiusMd,
                border: Border.all(
                  color: item.type == FeedItemType.penalty
                      ? AppColors.danger.withValues(alpha: 0.3)
                      : (item.type == FeedItemType.sales
                            ? AppColors.primary.withValues(alpha: 0.3)
                            : AppColors.cardBorder),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      isExpense
                          ? 'Сумма расхода / списания'
                          : 'Сумма поступления',
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Text(
                    '${isExpense ? "−" : "+"}${formatMoney(item.amount)}',
                    style: AppTextStyles.titleLarge.copyWith(
                      fontWeight: FontWeight.w700,
                      color: item.type == FeedItemType.penalty
                          ? AppColors.danger
                          : (item.type == FeedItemType.sales
                                ? AppColors.primaryDark
                                : AppColors.textPrimary),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),

            // Детали проводки
            ValueRow(label: 'Дата операции', value: formatSimDate(item.date)),
            const SizedBox(height: AppSpacing.xs),
            ValueRow(label: 'Категория', value: categoryName),
            if (item.debitAccount != null && item.creditAccount != null) ...[
              const SizedBox(height: AppSpacing.sm),
              Container(
                padding: const EdgeInsets.all(AppSpacing.sm),
                decoration: BoxDecoration(
                  color: AppColors.surfaceSubtle,
                  borderRadius: AppSpacing.borderRadiusSm,
                  border: Border.all(color: AppColors.cardBorder),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Проводка (План счетов РБ)',
                      style: AppTextStyles.labelSmall.copyWith(
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Дт ${item.debitAccount}',
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Кт ${item.creditAccount}',
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const Divider(height: AppSpacing.lg, color: AppColors.divider),

            // Описание
            Text(
              'Описание операции',
              style: AppTextStyles.labelMedium.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              item.description.isNotEmpty ? item.description : item.title,
              style: AppTextStyles.bodyMedium.copyWith(height: 1.45),
            ),

            if (relatedLessonId != null) ...[
              const SizedBox(height: AppSpacing.lg),
              OutlinedButton.icon(
                onPressed: () {
                  Navigator.of(sheetCtx).pop();
                  context.push('/book/lesson?id=$relatedLessonId');
                },
                icon: const Icon(Icons.menu_book_outlined, size: 18),
                label: const Text('Открыть теорию в книге'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  static String _categoryLabel(FeedItemType type) {
    return switch (type) {
      FeedItemType.sales => 'Выручка и продажи',
      FeedItemType.supplies => 'Закупки и поставщики',
      FeedItemType.payroll => 'Оплата труда и взносы',
      FeedItemType.tax => 'Налоги и бюджет',
      FeedItemType.credit => 'Кредит и проценты',
      FeedItemType.fixedExpense => 'Постоянные расходы',
      FeedItemType.maintenance => 'ТО и ремонт оборудования',
      FeedItemType.penalty => 'Пени и просрочка',
      FeedItemType.other => 'Бухгалтерская операция',
    };
  }

  static String? _relatedLessonId(FeedItemType type) {
    return switch (type) {
      FeedItemType.sales => 'L07_profit',
      FeedItemType.supplies => '3.3',
      FeedItemType.payroll => 'L06_labor_payroll',
      FeedItemType.tax => '8.3',
      FeedItemType.credit => '10.2',
      FeedItemType.fixedExpense => 'L01_cost_price',
      FeedItemType.maintenance => '2.3',
      FeedItemType.penalty => '11.2',
      FeedItemType.other => '9.2',
    };
  }
}

class _FeedRow extends StatelessWidget {
  final FeedItem item;
  final VoidCallback onTap;

  const _FeedRow({required this.item, required this.onTap});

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

    return InkWell(
      onTap: onTap,
      borderRadius: AppSpacing.borderRadiusSm,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
        child: Row(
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
              width: 56,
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
            const SizedBox(width: AppSpacing.xs),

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
            const SizedBox(width: 2),
            const Icon(
              Icons.chevron_right,
              size: 16,
              color: AppColors.textMuted,
            ),
          ],
        ),
      ),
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
