import 'package:flutter/material.dart' hide Simulation;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/format/money_format.dart';
import '../../../core/widgets/section_card.dart';
import '../../../core/widgets/value_row.dart';
import '../../../engine/accounting/accounts.dart';
import '../../../engine/calendar.dart';
import '../../../engine/formulas/investments.dart';
import '../../../engine/money.dart';
import '../../../engine/simulation.dart';
import '../../simulation/bloc/simulation_bloc.dart';
import '../cubit/management_cubit.dart';
import '../cubit/management_state.dart';
import 'loan_sheet.dart';

/// Вкладка «Финансы и кредиты» экрана управления (макет N08_finance_loans, SCREENS.md §27).
class FinanceTab extends StatelessWidget {
  final Simulation simulation;
  final ManagementState state;
  final ManagementCubit cubit;

  const FinanceTab({
    super.key,
    required this.simulation,
    required this.state,
    required this.cubit,
  });

  @override
  Widget build(BuildContext context) {
    final enterprise = simulation.enterprise;
    final preset = enterprise.preset;

    final bal67 = enterprise.ledger.getBalance(Account.a67);
    final bal66 = enterprise.ledger.getBalance(Account.a66);
    final totalDebt =
        (bal67.credit - bal67.debit) + (bal66.credit - bal66.debit);
    final availableCash = enterprise.availableCash;

    // График платежей по пресетному кредиту
    final scheduleResult = annuityLoanSchedule(
      principal: preset.loanAmount,
      annualInterestRate: preset.loanAnnualRate,
      termMonths: preset.loanTermMonths,
    );
    final fullSchedule = scheduleResult.valueOrNull ?? const [];

    // Ближайшие предстоящие платежи (до 4 месяцев)
    final paymentsMade = enterprise.loanPaymentsMade;
    final upcomingPayments = fullSchedule.skip(paymentsMade).take(4).toList();

    return SingleChildScrollView(
      padding: AppSpacing.screenPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 1. Сводная карточка кредитных обязательств
          SectionCard(
            title: 'Кредитные обязательства',
            subtitle: 'Задолженность по счетам 66 и 67',
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: const Icon(
                    Icons.help_outline_rounded,
                    size: 20,
                    color: AppColors.primary,
                  ),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  tooltip: 'Теория: Кредиты и аннуитет',
                  onPressed: () => context.push('/book/lesson?id=10.2'),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: AppSpacing.xs,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                    '14% годовых',
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            child: Column(
              children: [
                ValueRow(
                  label: 'Остаток основного долга',
                  value: formatMoney(
                    totalDebt > Money.zero ? totalDebt : Money.zero,
                  ),
                  isEmphasized: true,
                ),
                const SizedBox(height: AppSpacing.xs),
                ValueRow(
                  label: 'Ежемесячный платёж (5-го числа)',
                  value: formatMoney(preset.loanMonthlyAnnuity),
                ),
                const SizedBox(height: AppSpacing.xs),
                ValueRow(
                  label: 'Доступно на расчётном счёте',
                  value: formatMoney(availableCash),
                ),
              ],
            ),
          ),

          const SizedBox(height: AppSpacing.lg),

          // 2. Карточка текущего кредита
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.cardBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Кредит на открытие бизнеса',
                      style: AppTextStyles.titleMedium.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      '$paymentsMade/${preset.loanTermMonths} мес.',
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: paymentsMade / preset.loanTermMonths,
                    minHeight: 6,
                    backgroundColor: AppColors.borderSubtle,
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      AppColors.primary,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                ValueRow(
                  label: 'Первоначальная сумма',
                  value: formatMoney(preset.loanAmount),
                ),
                const SizedBox(height: AppSpacing.xs),
                ValueRow(
                  label: 'Погашено основного долга',
                  value: formatMoney(enterprise.accumulatedLoanPrincipalRepaid),
                ),
                const SizedBox(height: AppSpacing.xs),
                ValueRow(
                  label: 'Уплачено процентов',
                  value: formatMoney(enterprise.accumulatedLoanInterest),
                ),
                const SizedBox(height: AppSpacing.xs),
                ValueRow(
                  label: 'Остаток долга',
                  value: formatMoney(enterprise.loanPrincipal),
                  isEmphasized: true,
                ),
              ],
            ),
          ),

          const SizedBox(height: AppSpacing.lg),

          // 3. Предстоящие платежи
          const Text(
            'Ближайшие платежи по графику',
            style: AppTextStyles.titleMedium,
          ),
          const SizedBox(height: AppSpacing.sm),

          if (upcomingPayments.isEmpty) ...[
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: Text(
                'Все платежи по кредиту выполнены!',
                style: AppTextStyles.bodyMedium.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ] else ...[
            Container(
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: Column(
                children: [
                  for (var i = 0; i < upcomingPayments.length; i++) ...[
                    if (i > 0) const Divider(height: 1),
                    _buildPaymentItem(
                      upcomingPayments[i],
                      paymentsMade + i + 1,
                      simulation.currentDate,
                    ),
                  ],
                ],
              ),
            ),
          ],

          const SizedBox(height: AppSpacing.lg),

          // 4. Обучающая плашка о процентах и теле кредита (макет N08)
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: AppColors.primaryLight.withValues(alpha: 0.35),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: AppColors.primary.withValues(alpha: 0.2),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.info_outline,
                  color: AppColors.primary,
                  size: 22,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Проценты vs Основной долг',
                        style: AppTextStyles.titleSmall.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        'В бухгалтерском учёте только проценты по кредиту признаются расходом (Дт 91 Кт 51) и уменьшают налогооблагаемую прибыль. Погашение основного долга (Дт 67 Кт 51) расходом не является — это возврат заёмных средств, уменьшающий обязательство на балансе, но требующий реальных денег.',
                        style: AppTextStyles.bodySmall.copyWith(
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: AppSpacing.lg),

          // 5. Кнопки «Взять кредит» и «Досрочное погашение»
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  key: const Key('take_loan_button'),
                  onPressed: () {
                    final simBloc = context.read<SimulationBloc>();
                    showModalBottomSheet<void>(
                      context: context,
                      isScrollControlled: true,
                      backgroundColor: Colors.transparent,
                      builder: (ctx) => BlocProvider<SimulationBloc>.value(
                        value: simBloc,
                        child: LoanSheet(
                          simulation: simulation,
                          initialIsRepayment: false,
                        ),
                      ),
                    );
                  },
                  icon: const Icon(Icons.add, color: AppColors.primary),
                  label: Text(
                    'Взять кредит',
                    style: AppTextStyles.titleMedium.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(
                      color: AppColors.primary,
                      width: 1.5,
                    ),
                    minimumSize: const Size.fromHeight(48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: FilledButton.icon(
                  key: const Key('repay_loan_button'),
                  onPressed: () {
                    final simBloc = context.read<SimulationBloc>();
                    showModalBottomSheet<void>(
                      context: context,
                      isScrollControlled: true,
                      backgroundColor: Colors.transparent,
                      builder: (ctx) => BlocProvider<SimulationBloc>.value(
                        value: simBloc,
                        child: LoanSheet(
                          simulation: simulation,
                          initialIsRepayment: true,
                        ),
                      ),
                    );
                  },
                  icon: const Icon(Icons.payment, color: Colors.white),
                  label: Text(
                    'Погасить',
                    style: AppTextStyles.titleMedium.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    minimumSize: const Size.fromHeight(48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 80),
        ],
      ),
    );
  }

  Widget _buildPaymentItem(
    LoanRepaymentScheduleItem item,
    int paymentIndex,
    SimDate currentDate,
  ) {
    // Дата 5-го числа соответствующего месяца
    final paymentMonth =
        (currentDate.month +
        paymentIndex -
        1 -
        simulation.enterprise.loanPaymentsMade);
    final yearOffset = (paymentMonth - 1) ~/ 12;
    final actualMonth = ((paymentMonth - 1) % 12) + 1;
    final year = currentDate.year + yearOffset;
    const monthNames = [
      '',
      'янв',
      'фев',
      'мар',
      'апр',
      'май',
      'июн',
      'июл',
      'авг',
      'сен',
      'окт',
      'ноя',
      'дек',
    ];
    final dateStr = '5 ${monthNames[actualMonth]} $year';

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.surfaceSubtle,
              borderRadius: BorderRadius.circular(8),
            ),
            alignment: Alignment.center,
            child: Text(
              '#$paymentIndex',
              style: AppTextStyles.bodySmall.copyWith(
                fontWeight: FontWeight.bold,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  dateStr,
                  style: AppTextStyles.titleSmall.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  'тело: ${formatMoney(item.principalPaid)} · %: ${formatMoney(item.interest)}',
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                formatMoney(item.payment),
                style: AppTextStyles.titleSmall.copyWith(
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              Text(
                'долг: ${formatMoney(item.remainingDebt)}',
                style: AppTextStyles.bodySmall.copyWith(
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
