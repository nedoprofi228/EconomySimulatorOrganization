import 'package:flutter/material.dart' hide Simulation;
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/format/date_format.dart';
import '../../../core/format/money_format.dart';
import '../../../core/widgets/app_bottom_sheet.dart';
import '../../../core/widgets/section_card.dart';
import '../../../core/widgets/value_row.dart';
import '../../../engine/decisions/decision.dart';
import '../../../engine/formulas/investments.dart';
import '../../../engine/model/enterprise.dart';
import '../../../engine/model/expansion.dart';
import '../../../engine/money.dart';
import '../../../engine/simulation.dart';
import '../../simulation/bloc/simulation_bloc.dart';
import '../cubit/management_cubit.dart';
import '../cubit/management_state.dart';
import 'buy_equipment_sheet.dart';

/// Вкладка «Развитие и филиалы»: площади (м²), лимиты персонала и оборудования,
/// расширение аренды, постройка собственного помещения и открытие филиалов.
class ExpansionTab extends StatelessWidget {
  final Simulation simulation;
  final ManagementState state;
  final ManagementCubit cubit;

  const ExpansionTab({
    super.key,
    required this.simulation,
    required this.state,
    required this.cubit,
  });

  @override
  Widget build(BuildContext context) {
    final enterprise = simulation.enterprise;
    final options = ExpansionCatalog.premisesOptionsForIndustry(
      enterprise.preset.industry,
    );
    final hqOptions = options
        .where(
          (o) =>
              o.kind == InvestmentKind.expandRent ||
              o.kind == InvestmentKind.buildOwnHq,
        )
        .toList();
    final branchOptions = options
        .where(
          (o) =>
              o.kind == InvestmentKind.openRentBranch ||
              o.kind == InvestmentKind.buildOwnBranch,
        )
        .toList();

    final usedEq = enterprise.usedEquipmentSlots;
    final maxEq = enterprise.maxEquipmentSlots;
    final usedStaff = enterprise.usedStaffSlots;
    final maxStaff = enterprise.maxStaffSlots;
    final demandBonusPct = ((enterprise.expansionDemandMultiplier - 1.0) * 100)
        .round();
    final pendingNewBranches = enterprise.pendingInvestments
        .where(
          (i) =>
              i.kind == InvestmentKind.openRentBranch ||
              i.kind == InvestmentKind.buildOwnBranch,
        )
        .length;
    final totalBranchesPlanned =
        enterprise.branches.length + pendingNewBranches;
    final canOpenMoreBranches =
        totalBranchesPlanned < ExpansionCatalog.maxBranches;

    return SingleChildScrollView(
      key: const Key('expansion_tab_scroll'),
      padding: AppSpacing.screenPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 1. Сводка площадей, слотов и масштаба сети
          SectionCard(
            title: 'Площади и масштаб предприятия',
            subtitle:
                '${enterprise.totalAreaSqm} м² · ${enterprise.effectivePremises.length} ${_pointsWord(enterprise.effectivePremises.length)}',
            trailing: FilledButton.icon(
              key: const Key('expansion_buy_equipment_btn'),
              onPressed: () => _openBuyEquipment(context),
              icon: const Icon(Icons.add_shopping_cart_rounded, size: 16),
              label: const Text('Купить оборудование'),
              style: FilledButton.styleFrom(
                minimumSize: const Size(0, 34),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                textStyle: AppTextStyles.labelSmall.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _CapacityBarRow(
                  label: 'Слоты оборудования по площади',
                  valueText: '$usedEq / $maxEq ед.',
                  ratio: maxEq > 0 ? usedEq / maxEq : 1.0,
                ),
                const SizedBox(height: AppSpacing.sm),
                _CapacityBarRow(
                  label: 'Штат по площади (с учётом найма)',
                  valueText: '$usedStaff / $maxStaff чел.',
                  ratio: maxStaff > 0 ? usedStaff / maxStaff : 1.0,
                ),
                const Divider(height: AppSpacing.lg),
                ValueRow(
                  label: 'Головное помещение',
                  valueWidget: Text(
                    enterprise.isHqOwned
                        ? 'В собственности (аренда 0 Br)'
                        : 'Аренда',
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: enterprise.isHqOwned
                          ? AppColors.primary
                          : AppColors.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                ValueRow(
                  label: 'Прирост спроса сети и витрин',
                  valueWidget: Text(
                    demandBonusPct > 0 ? '+$demandBonusPct%' : 'Базовый',
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: demandBonusPct > 0
                          ? AppColors.primary
                          : AppColors.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                ValueRow(
                  label: 'Вместимость склада сырья',
                  value:
                      '×${enterprise.warehouseCapacityMultiplier.toStringAsFixed(2)}',
                ),
                const SizedBox(height: AppSpacing.xs),
                ValueRow(
                  label: 'Суточная мощность цеха',
                  value:
                      '${enterprise.totalNominalMachineCapacity.toStringAsFixed(0)} у.е./день',
                  isEmphasized: true,
                ),
              ],
            ),
          ),

          // 2. Инвестиции в процессе (сч. 08 / ремонт / стройка)
          if (enterprise.pendingInvestments.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.lg),
            SectionCard(
              title: 'Инвестиции в процессе (сч. 08)',
              subtitle:
                  'Объекты на доставке, ремонте или стройке — вводятся автоматически',
              child: Column(
                children: enterprise.pendingInvestments.map((inv) {
                  final total = inv.totalDays();
                  final rem = inv.daysRemaining(enterprise.currentDate);
                  final progress = total > 0
                      ? ((total - rem) / total).clamp(0.0, 1.0)
                      : 1.0;
                  return Container(
                    margin: const EdgeInsets.only(bottom: AppSpacing.sm),
                    padding: const EdgeInsets.all(AppSpacing.sm),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceSubtle,
                      borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                      border: Border.all(color: AppColors.cardBorder),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                inv.title,
                                style: AppTextStyles.titleSmall.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            Text(
                              'осталось $rem дн.',
                              style: AppTextStyles.labelSmall.copyWith(
                                color: AppColors.primary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: progress,
                            minHeight: 6,
                            backgroundColor: AppColors.cardBorder,
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Ввод в эксплуатацию: ${formatSimDate(inv.completionDate)}'
                          '${inv.netCost > Money.zero ? ' · на сч. 08: ${formatMoney(inv.netCost)}' : ''}',
                          style: AppTextStyles.bodySmall.copyWith(
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ),
          ],

          // 3. Действующие помещения и филиалы
          const SizedBox(height: AppSpacing.lg),
          SectionCard(
            title: 'Ваши помещения и филиалы',
            subtitle: 'Каждая точка даёт площадь, слоты и долю спроса',
            child: Column(
              children: enterprise.effectivePremises.map((p) {
                final buyoutPending = enterprise.pendingInvestments.any(
                  (i) =>
                      i.kind == InvestmentKind.buyoutBranch &&
                      i.targetBranchId == p.id,
                );
                final buyoutCost = !p.isHeadquarters && !p.isOwned
                    ? ExpansionCatalog.branchBuyoutCostGross(
                        p,
                        enterprise.preset.industry,
                      )
                    : Money.zero;
                return Container(
                  margin: const EdgeInsets.only(bottom: AppSpacing.sm),
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                    border: Border.all(color: AppColors.cardBorder),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              p.name,
                              style: AppTextStyles.titleSmall.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: p.isOwned
                                  ? AppColors.primarySurface
                                  : AppColors.warningLight,
                              borderRadius: AppSpacing.borderRadiusPill,
                            ),
                            child: Text(
                              p.isOwned ? 'Собственность' : 'Аренда',
                              style: AppTextStyles.labelSmall.copyWith(
                                color: p.isOwned
                                    ? AppColors.primaryDark
                                    : AppColors.warning,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: AppSpacing.md,
                        runSpacing: 4,
                        children: [
                          Text(
                            'Площадь: ${p.areaSqm} м²',
                            style: AppTextStyles.bodySmall,
                          ),
                          Text(
                            'Оборудование: до ${p.equipmentSlots} ед.',
                            style: AppTextStyles.bodySmall,
                          ),
                          Text(
                            'Персонал: до ${p.staffSlots} чел.',
                            style: AppTextStyles.bodySmall,
                          ),
                          if (p.demandBonusFactor > 0)
                            Text(
                              'Спрос: +${(p.demandBonusFactor * 100).round()}%',
                              style: AppTextStyles.bodySmall.copyWith(
                                color: AppColors.primary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                        ],
                      ),
                      if (!p.isHeadquarters && !p.isOwned) ...[
                        const SizedBox(height: 6),
                        Text(
                          'Аренда: ${formatMoney(p.monthlyRentGross)}/мес · Коммуналка: ${formatMoney(p.monthlyUtilitiesExtraGross)}/мес',
                          style: AppTextStyles.bodySmall.copyWith(
                            color: AppColors.textMuted,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        if (buyoutPending)
                          Text(
                            'Идёт строительство собственного здания для этого филиала...',
                            style: AppTextStyles.labelSmall.copyWith(
                              color: AppColors.primary,
                            ),
                          )
                        else
                          Wrap(
                            spacing: AppSpacing.sm,
                            runSpacing: AppSpacing.xs,
                            children: [
                              OutlinedButton(
                                onPressed:
                                    enterprise.availableCash >= buyoutCost
                                    ? () => _submitBranchBuyout(
                                        context,
                                        enterprise,
                                        p,
                                        useLoan: false,
                                      )
                                    : null,
                                child: Text(
                                  'Выкупить здание (${formatMoney(buyoutCost)})',
                                ),
                              ),
                              OutlinedButton(
                                onPressed: () => _submitBranchBuyout(
                                  context,
                                  enterprise,
                                  p,
                                  useLoan: true,
                                ),
                                child: const Text(
                                  'Выкупить в кредит (60 мес.)',
                                ),
                              ),
                            ],
                          ),
                      ],
                    ],
                  ),
                );
              }).toList(),
            ),
          ),

          // 4. Расширение или постройка головного помещения
          const SizedBox(height: AppSpacing.lg),
          SectionCard(
            title: 'Головное помещение: аренда или стройка',
            subtitle:
                'Увеличьте площадь для новых печей/станков и персонала либо постройте своё здание',
            child: Column(
              children: hqOptions
                  .map(
                    (opt) => _PremisesOptionCard(
                      enterprise: enterprise,
                      option: opt,
                      isDisabled:
                          opt.kind == InvestmentKind.buildOwnHq &&
                          (enterprise.isHqOwned ||
                              enterprise.pendingInvestments.any(
                                (i) => i.kind == InvestmentKind.buildOwnHq,
                              )),
                      disabledReason: enterprise.isHqOwned
                          ? 'Помещение уже в собственности (аренда 0 Br)'
                          : 'Стройка уже запущена',
                      onAction: (useLoan) => _submitExpandHq(
                        context,
                        enterprise,
                        opt,
                        useLoan: useLoan,
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),

          // 5. Открытие новых филиалов
          const SizedBox(height: AppSpacing.lg),
          SectionCard(
            title:
                'Открытие филиалов ($totalBranchesPlanned / ${ExpansionCatalog.maxBranches})',
            subtitle:
                'Новые точки расширяют рынок сбыта (+35–60% спроса), площадь и лимиты сети',
            child: Column(
              children: branchOptions
                  .map(
                    (opt) => _PremisesOptionCard(
                      enterprise: enterprise,
                      option: opt,
                      isDisabled: !canOpenMoreBranches,
                      disabledReason:
                          'Достигнут лимит сети (${ExpansionCatalog.maxBranches} филиала)',
                      onAction: (useLoan) => _submitOpenBranch(
                        context,
                        enterprise,
                        opt,
                        useLoan: useLoan,
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),

          const SizedBox(height: AppSpacing.xl),
        ],
      ),
    );
  }

  void _openBuyEquipment(BuildContext context) {
    final simBloc = context.read<SimulationBloc>();
    showAdaptiveActionSheet<void>(
      context: context,
      builder: (ctx) => BlocProvider<SimulationBloc>.value(
        value: simBloc,
        child: BuyEquipmentSheet(simulation: simulation),
      ),
    );
  }

  void _submitExpandHq(
    BuildContext context,
    Enterprise enterprise,
    PremisesOption option, {
    required bool useLoan,
  }) {
    context.read<SimulationBloc>().add(
      DecisionSubmitted(
        ExpandPremises(
          date: enterprise.currentDate,
          optionId: option.id,
          useLoan: useLoan,
        ),
      ),
    );
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Запущено: ${option.title}. Ввод через ${option.leadDays} дн.',
        ),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  void _submitOpenBranch(
    BuildContext context,
    Enterprise enterprise,
    PremisesOption option, {
    required bool useLoan,
  }) {
    context.read<SimulationBloc>().add(
      DecisionSubmitted(
        OpenBranch(
          date: enterprise.currentDate,
          optionId: option.id,
          useLoan: useLoan,
        ),
      ),
    );
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Запущено: ${option.title}. Открытие через ${option.leadDays} дн.',
        ),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  void _submitBranchBuyout(
    BuildContext context,
    Enterprise enterprise,
    PremisesState branch, {
    required bool useLoan,
  }) {
    context.read<SimulationBloc>().add(
      DecisionSubmitted(
        OpenBranch(
          date: enterprise.currentDate,
          optionId: 'buyout_branch',
          useLoan: useLoan,
          targetBranchId: branch.id,
        ),
      ),
    );
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Запущена постройка здания для ${branch.name}. Ввод через 45 дн.',
        ),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  String _pointsWord(int n) {
    if (n == 1) return 'точка';
    if (n >= 2 && n <= 4) return 'точки';
    return 'точек';
  }
}

class _CapacityBarRow extends StatelessWidget {
  final String label;
  final String valueText;
  final double ratio;

  const _CapacityBarRow({
    required this.label,
    required this.valueText,
    required this.ratio,
  });

  @override
  Widget build(BuildContext context) {
    final color = ratio >= 1.0
        ? AppColors.danger
        : (ratio >= 0.8 ? AppColors.warning : AppColors.primary);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(child: Text(label, style: AppTextStyles.bodySmall)),
            Text(
              valueText,
              style: AppTextStyles.labelMedium.copyWith(
                color: color,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: ratio.clamp(0.0, 1.0),
            minHeight: 6,
            backgroundColor: AppColors.cardBorder,
            color: color,
          ),
        ),
      ],
    );
  }
}

class _PremisesOptionCard extends StatelessWidget {
  final Enterprise enterprise;
  final PremisesOption option;
  final bool isDisabled;
  final String disabledReason;
  final ValueChanged<bool> onAction;

  const _PremisesOptionCard({
    required this.enterprise,
    required this.option,
    required this.isDisabled,
    required this.disabledReason,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final hasCash = enterprise.availableCash >= option.costGross;
    final rate =
        ExpansionCatalog.investmentLoanRate +
        (enterprise.newLoansRateModifier / 100.0);
    final annuity = option.allowLoan
        ? monthlyAnnuityPayment(
            principal: option.costGross,
            annualInterestRate: rate,
            termMonths: option.loanTermMonths,
          ).valueOrNull
        : null;

    return Container(
      key: Key('premises_option_${option.id}'),
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: isDisabled ? AppColors.surfaceSubtle : AppColors.surface,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  option.title,
                  style: AppTextStyles.titleSmall.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                formatMoney(option.costGross),
                style: AppTextStyles.titleSmall.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            option.subtitle,
            style: AppTextStyles.bodySmall.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: AppSpacing.md,
            runSpacing: 4,
            children: [
              Text(
                'Срок ввода: ${option.leadDays} дн.',
                style: AppTextStyles.bodySmall.copyWith(
                  color: AppColors.textMuted,
                ),
              ),
              if (option.monthlyRentGrossDelta > Money.zero)
                Text(
                  'Аренда: +${formatMoney(option.monthlyRentGrossDelta)}/мес',
                  style: AppTextStyles.bodySmall
                      .copyWith(color: AppColors.textMuted)
                      .copyWith(color: AppColors.warning),
                )
              else
                Text(
                  'Аренда: 0 Br/мес',
                  style: AppTextStyles.bodySmall
                      .copyWith(color: AppColors.textMuted)
                      .copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w600,
                      ),
                ),
              if (option.monthlyUtilitiesGrossDelta > Money.zero)
                Text(
                  'Коммуналка: +${formatMoney(option.monthlyUtilitiesGrossDelta)}/мес',
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.textMuted,
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          if (isDisabled)
            Text(
              disabledReason,
              style: AppTextStyles.labelSmall.copyWith(
                color: AppColors.textMuted,
                fontWeight: FontWeight.w600,
              ),
            )
          else
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              children: [
                FilledButton(
                  key: Key('premises_cash_${option.id}'),
                  onPressed: hasCash ? () => onAction(false) : null,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 36),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                  ),
                  child: Text(
                    hasCash ? 'Оплатить со счёта' : 'Мало средств на счёте',
                  ),
                ),
                if (option.allowLoan && annuity != null)
                  OutlinedButton(
                    key: Key('premises_loan_${option.id}'),
                    onPressed: () => onAction(true),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 36),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                    ),
                    child: Text(
                      'В кредит ${option.loanTermMonths} мес. (${formatMoney(annuity)}/мес)',
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}
