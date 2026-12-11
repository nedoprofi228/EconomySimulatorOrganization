import 'package:flutter/material.dart' hide Simulation;
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/format/date_format.dart';
import '../../../core/format/money_format.dart';
import '../../../core/widgets/app_bottom_sheet.dart';
import '../../../core/widgets/status_banner.dart';
import '../../../engine/decisions/decision.dart';
import '../../../engine/formulas/investments.dart';
import '../../../engine/model/expansion.dart';
import '../../../engine/money.dart';
import '../../../engine/simulation.dart';
import '../../simulation/bloc/simulation_bloc.dart';

/// Модальное окно покупки дополнительного оборудования (сч. 08 → 01).
class BuyEquipmentSheet extends StatefulWidget {
  final Simulation simulation;
  final VoidCallback? onGoToExpansion;

  const BuyEquipmentSheet({
    super.key,
    required this.simulation,
    this.onGoToExpansion,
  });

  @override
  State<BuyEquipmentSheet> createState() => _BuyEquipmentSheetState();
}

class _BuyEquipmentSheetState extends State<BuyEquipmentSheet> {
  late String _selectedItemId;
  bool _useLoan = false;

  @override
  void initState() {
    super.initState();
    final items = ExpansionCatalog.equipmentForIndustry(
      widget.simulation.enterprise.preset.industry,
    );
    _selectedItemId = items.first.id;
  }

  @override
  Widget build(BuildContext context) {
    final enterprise = widget.simulation.enterprise;
    final items = ExpansionCatalog.equipmentForIndustry(
      enterprise.preset.industry,
    );
    final selected = items.firstWhere(
      (i) => i.id == _selectedItemId,
      orElse: () => items.first,
    );

    final usedSlots = enterprise.usedEquipmentSlots;
    final maxSlots = enterprise.maxEquipmentSlots;
    final hasFreeSlot = usedSlots < maxSlots;

    final isVatEnabled = enterprise.settings.tax.effectiveVatEnabled;
    final vat = (isVatEnabled && selected.vatRateBp > 0)
        ? selected.priceGross.vatFromGross(selected.vatRateBp)
        : Money.zero;
    final netCost = selected.priceGross - vat;
    final monthlyDepr = Money(
      (netCost.kopecks / (selected.usefulLifeYears * 12)).round(),
    );

    final effectiveLoanRate =
        ExpansionCatalog.investmentLoanRate +
        (enterprise.newLoansRateModifier / 100.0);
    final annuityRes = monthlyAnnuityPayment(
      principal: selected.priceGross,
      annualInterestRate: effectiveLoanRate,
      termMonths: selected.loanTermMonths,
    );
    final monthlyLoanPayment = annuityRes.isDefined
        ? annuityRes.valueOrThrow
        : Money.zero;

    final hasEnoughCash = enterprise.availableCash >= selected.priceGross;
    final canPurchase = hasFreeSlot && (_useLoan || hasEnoughCash);

    return AppBottomSheet(
      title: 'Купить оборудование',
      subtitle:
          '${enterprise.preset.enterpriseName} · ${formatSimDate(enterprise.currentDate)}',
      primaryActionLabel: _useLoan
          ? 'Купить в кредит (${formatMoney(selected.priceGross)})'
          : 'Заказать (${formatMoney(selected.priceGross)})',
      onPrimaryAction: canPurchase
          ? () {
              context.read<SimulationBloc>().add(
                DecisionSubmitted(
                  BuyEquipment(
                    date: enterprise.currentDate,
                    catalogItemId: selected.id,
                    useLoan: _useLoan,
                  ),
                ),
              );
              Navigator.of(context).pop();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    'Заказано: ${selected.name}. Ввод через ${selected.deliveryDays} дн.',
                  ),
                  duration: const Duration(seconds: 3),
                ),
              );
            }
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Статус слотов площади
          Container(
            padding: const EdgeInsets.all(AppSpacing.sm),
            decoration: BoxDecoration(
              color: hasFreeSlot
                  ? AppColors.primarySurface
                  : AppColors.dangerLight,
              borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
              border: Border.all(
                color: hasFreeSlot
                    ? AppColors.primary.withValues(alpha: 0.3)
                    : AppColors.danger.withValues(alpha: 0.4),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  hasFreeSlot
                      ? Icons.check_circle_outline_rounded
                      : Icons.warning_amber_rounded,
                  size: 18,
                  color: hasFreeSlot ? AppColors.primary : AppColors.danger,
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Text(
                    hasFreeSlot
                        ? 'Слоты по площади (${enterprise.totalAreaSqm} м²): занято $usedSlots из $maxSlots'
                        : 'Свободных слотов нет ($usedSlots / $maxSlots на ${enterprise.totalAreaSqm} м²). Расширьте площадь во вкладке «Развитие».',
                    style: AppTextStyles.bodySmall.copyWith(
                      color: hasFreeSlot
                          ? AppColors.primaryDark
                          : AppColors.danger,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (!hasFreeSlot && widget.onGoToExpansion != null) ...[
                  const SizedBox(width: AppSpacing.xs),
                  TextButton(
                    onPressed: () {
                      Navigator.of(context).pop();
                      widget.onGoToExpansion!();
                    },
                    child: const Text('Развитие →'),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),

          // Выбор позиции оборудования
          const Text('Выберите оборудование', style: AppTextStyles.labelMedium),
          const SizedBox(height: AppSpacing.xs),
          ...items.map((item) {
            final isSelected = item.id == selected.id;
            return Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: Material(
                color: isSelected
                    ? AppColors.primarySurface
                    : AppColors.surface,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                  side: BorderSide(
                    color: isSelected
                        ? AppColors.primary
                        : AppColors.cardBorder,
                    width: isSelected ? 1.5 : 1.0,
                  ),
                ),
                child: InkWell(
                  key: Key('buy_eq_item_${item.id}'),
                  borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                  onTap: () => setState(() => _selectedItemId = item.id),
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                item.name,
                                style: AppTextStyles.titleSmall.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            Text(
                              formatMoney(item.priceGross),
                              style: AppTextStyles.titleSmall.copyWith(
                                color: AppColors.primary,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          item.shortEffect,
                          style: AppTextStyles.labelSmall.copyWith(
                            color: AppColors.primaryDark,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          item.description,
                          style: AppTextStyles.bodySmall.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Доставка и монтаж: ${item.deliveryDays} дн. · СПИ: ${item.usefulLifeYears} лет',
                          style: AppTextStyles.bodySmall.copyWith(
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }),

          const SizedBox(height: AppSpacing.sm),

          // Выбор способа оплаты
          const Text('Способ финансирования', style: AppTextStyles.labelMedium),
          const SizedBox(height: AppSpacing.xs),
          Row(
            children: [
              Expanded(
                child: _PaymentModeCard(
                  key: const Key('buy_eq_pay_cash'),
                  title: 'Со счёта',
                  subtitle:
                      'Доступно: ${formatMoney(enterprise.availableCash)}',
                  selected: !_useLoan,
                  onTap: () => setState(() => _useLoan = false),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _PaymentModeCard(
                  key: const Key('buy_eq_pay_loan'),
                  title: 'Инвест-кредит',
                  subtitle:
                      '${selected.loanTermMonths} мес. · ${formatMoney(monthlyLoanPayment)}/мес',
                  selected: _useLoan,
                  onTap: () => setState(() => _useLoan = true),
                ),
              ),
            ],
          ),

          if (!_useLoan && !hasEnoughCash) ...[
            const SizedBox(height: AppSpacing.sm),
            StatusBanner(
              type: StatusBannerType.warning,
              title: 'Недостаточно средств на счёте',
              message:
                  'Для оплаты со счёта нужно ${formatMoney(selected.priceGross)}. Переключитесь на «Инвест-кредит» или накопите средства.',
            ),
          ],

          const SizedBox(height: AppSpacing.md),

          // Бухгалтерская и экономическая сводка
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: AppColors.surfaceSubtle,
              borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
              border: Border.all(color: AppColors.cardBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Учёт вложений (РБ): Дт 08 → Дт 01 через ${selected.deliveryDays} дн.',
                  style: AppTextStyles.labelMedium.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  '• Балансовая стоимость ОС (без НДС): ${formatMoney(netCost)}',
                  style: AppTextStyles.bodySmall,
                ),
                if (vat > Money.zero)
                  Text(
                    '• Входной НДС к зачёту (сч. 18): ${formatMoney(vat)}',
                    style: AppTextStyles.bodySmall,
                  ),
                Text(
                  '• Ежемесячная амортизация: +${formatMoney(monthlyDepr)}/мес',
                  style: AppTextStyles.bodySmall,
                ),
                if (_useLoan)
                  Text(
                    '• Платёж по кредиту 5-го числа (${(effectiveLoanRate * 100).toStringAsFixed(1)}%): ${formatMoney(monthlyLoanPayment)}/мес',
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.warning,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PaymentModeCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  const _PaymentModeCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.primarySurface : AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
        side: BorderSide(
          color: selected ? AppColors.primary : AppColors.cardBorder,
          width: selected ? 1.5 : 1.0,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.sm),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    selected
                        ? Icons.radio_button_checked
                        : Icons.radio_button_unchecked,
                    size: 16,
                    color: selected ? AppColors.primary : AppColors.textMuted,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      title,
                      style: AppTextStyles.labelMedium.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: AppTextStyles.bodySmall.copyWith(
                  color: AppColors.textMuted,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
