import 'package:flutter/material.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/format/date_format.dart';
import '../../../core/format/money_format.dart';
import '../../../engine/model/obligation.dart';
import 'payment_detail_sheet.dart';

/// Карточка обязательства в календаре платежей.
class PaymentObligationCard extends StatelessWidget {
  final CalendarPaymentMeta meta;
  final VoidCallback? onTap;

  const PaymentObligationCard({super.key, required this.meta, this.onTap});

  @override
  Widget build(BuildContext context) {
    final ob = meta.obligation;

    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: AppSpacing.borderRadiusMd,
        side: BorderSide(
          color: meta.status == PaymentCalendarStatus.overdue
              ? AppColors.danger
              : AppColors.cardBorder,
          width: meta.status == PaymentCalendarStatus.overdue ? 1.5 : 1,
        ),
      ),
      child: InkWell(
        borderRadius: AppSpacing.borderRadiusMd,
        onTap:
            onTap ??
            () {
              showModalBottomSheet<void>(
                context: context,
                isScrollControlled: true,
                backgroundColor: Colors.transparent,
                builder: (ctx) => PaymentDetailSheet(meta: meta),
              );
            },
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // 1. Иконка категории
              _buildCategoryIcon(ob.type),
              const SizedBox(width: AppSpacing.md),

              // 2. Описание и счёт
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      ob.description,
                      style: AppTextStyles.titleSmall.copyWith(
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      '${formatSimDateShort(ob.dueDate)} · ${meta.accountInfo}',
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),

              // 3. Сумма и статус
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    formatMoney(ob.originalAmount),
                    style: AppTextStyles.titleMedium.copyWith(
                      fontWeight: FontWeight.w700,
                      color: meta.status == PaymentCalendarStatus.overdue
                          ? AppColors.danger
                          : AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  _buildStatusBadge(meta.status),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCategoryIcon(ObligationType type) {
    IconData icon;
    Color bgColor;
    Color iconColor;

    switch (type) {
      case ObligationType.payrollSalary:
      case ObligationType.payrollAdvance:
        icon = Icons.people_alt_outlined;
        bgColor = AppColors.primaryLight;
        iconColor = AppColors.primaryDark;
        break;

      case ObligationType.payrollIncomeTax:
      case ObligationType.payrollFszn:
      case ObligationType.payrollInsurance:
      case ObligationType.vatTax:
      case ObligationType.profitTax:
        icon = Icons.account_balance_outlined;
        bgColor = AppColors.warningLight;
        iconColor = AppColors.warningDark;
        break;

      case ObligationType.loanAnnuity:
        icon = Icons.payments_outlined;
        bgColor = AppColors.primaryLight;
        iconColor = AppColors.primaryDark;
        break;

      case ObligationType.rent:
        icon = Icons.storefront_outlined;
        bgColor = AppColors.surfaceSubtle;
        iconColor = AppColors.textPrimary;
        break;

      case ObligationType.utilities:
        icon = Icons.bolt_outlined;
        bgColor = AppColors.surfaceSubtle;
        iconColor = AppColors.textPrimary;
        break;

      case ObligationType.accountingService:
      case ObligationType.telecomAndSoftware:
        icon = Icons.business_center_outlined;
        bgColor = AppColors.surfaceSubtle;
        iconColor = AppColors.textSecondary;
        break;

      case ObligationType.marketing:
        icon = Icons.campaign_outlined;
        bgColor = AppColors.primaryLight;
        iconColor = AppColors.primaryDark;
        break;

      case ObligationType.maintenance:
        icon = Icons.build_outlined;
        bgColor = AppColors.surfaceSubtle;
        iconColor = AppColors.textSecondary;
        break;

      case ObligationType.supplierOrder:
        icon = Icons.local_shipping_outlined;
        bgColor = AppColors.primaryLight;
        iconColor = AppColors.primaryDark;
        break;

      case ObligationType.custom:
        icon = Icons.receipt_long_outlined;
        bgColor = AppColors.surfaceSubtle;
        iconColor = AppColors.textSecondary;
        break;
    }

    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: AppSpacing.borderRadiusSm,
      ),
      child: Icon(icon, color: iconColor, size: 22),
    );
  }

  Widget _buildStatusBadge(PaymentCalendarStatus status) {
    switch (status) {
      case PaymentCalendarStatus.paid:
        return Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xs + 2,
            vertical: 2,
          ),
          decoration: const BoxDecoration(
            color: AppColors.primaryLight,
            borderRadius: AppSpacing.borderRadiusSm,
          ),
          child: Text(
            'Оплачено',
            style: AppTextStyles.labelSmall.copyWith(
              color: AppColors.primaryDark,
              fontWeight: FontWeight.w600,
            ),
          ),
        );

      case PaymentCalendarStatus.today:
        return Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xs + 2,
            vertical: 2,
          ),
          decoration: const BoxDecoration(
            color: AppColors.infoLight,
            borderRadius: AppSpacing.borderRadiusSm,
          ),
          child: Text(
            'Сегодня',
            style: AppTextStyles.labelSmall.copyWith(
              color: AppColors.infoDark,
              fontWeight: FontWeight.w600,
            ),
          ),
        );

      case PaymentCalendarStatus.overdue:
        return Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xs + 2,
            vertical: 2,
          ),
          decoration: const BoxDecoration(
            color: AppColors.dangerLight,
            borderRadius: AppSpacing.borderRadiusSm,
          ),
          child: Text(
            'Просрочено',
            style: AppTextStyles.labelSmall.copyWith(
              color: AppColors.dangerDark,
              fontWeight: FontWeight.w700,
            ),
          ),
        );

      case PaymentCalendarStatus.scheduled:
        return Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xs + 2,
            vertical: 2,
          ),
          decoration: BoxDecoration(
            color: AppColors.surfaceSubtle,
            borderRadius: AppSpacing.borderRadiusSm,
            border: Border.all(color: AppColors.cardBorder),
          ),
          child: Text(
            'К оплате',
            style: AppTextStyles.labelSmall.copyWith(
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w500,
            ),
          ),
        );
    }
  }
}
