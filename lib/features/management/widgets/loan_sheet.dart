import 'package:flutter/material.dart' hide Simulation;
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/format/money_format.dart';
import '../../../core/widgets/app_bottom_sheet.dart';
import '../../../core/widgets/forecast_badge.dart';
import '../../../core/widgets/segmented_tabs.dart';
import '../../../core/widgets/stepper_field.dart';
import '../../../core/widgets/value_row.dart';
import '../../../engine/accounting/accounts.dart';
import '../../../engine/decisions/decision.dart';
import '../../../engine/formulas/investments.dart';
import '../../../engine/money.dart';
import '../../../engine/simulation.dart';
import '../../simulation/bloc/simulation_bloc.dart';

/// Диалог оформления кредита или досрочного погашения (макет N08 / N21, SCREENS.md §69).
class LoanSheet extends StatefulWidget {
  final Simulation simulation;
  final bool initialIsRepayment;

  const LoanSheet({
    super.key,
    required this.simulation,
    this.initialIsRepayment = false,
  });

  @override
  State<LoanSheet> createState() => _LoanSheetState();
}

class _LoanSheetState extends State<LoanSheet> {
  late bool _isRepayment;

  // Поля для оформления нового кредита
  double _takeLoanAmountByn = 10000;
  int _termMonths = 12;
  static const int _annualRateBp = 1400; // 14% годовых
  static const double _annualRate = 0.14;

  // Поля для досрочного погашения
  late double _repayAmountByn;

  @override
  void initState() {
    super.initState();
    _isRepayment = widget.initialIsRepayment;

    final enterprise = widget.simulation.enterprise;
    final bal67 = enterprise.ledger.getBalance(Account.a67);
    final bal66 = enterprise.ledger.getBalance(Account.a66);
    final totalDebt =
        (bal67.credit - bal67.debit) + (bal66.credit - bal66.debit);
    final available = enterprise.availableCash;

    final maxRepayKopecks = totalDebt < available
        ? totalDebt.kopecks
        : available.kopecks;
    final initKopecks = maxRepayKopecks > 100000
        ? 100000
        : (maxRepayKopecks > 0 ? maxRepayKopecks : 0);
    _repayAmountByn = (initKopecks / 100).toDouble();
  }

  Money get _currentDebt {
    final enterprise = widget.simulation.enterprise;
    final bal67 = enterprise.ledger.getBalance(Account.a67);
    final bal66 = enterprise.ledger.getBalance(Account.a66);
    final debt = (bal67.credit - bal67.debit) + (bal66.credit - bal66.debit);
    return debt > Money.zero ? debt : Money.zero;
  }

  @override
  Widget build(BuildContext context) {
    final availableCash = widget.simulation.enterprise.availableCash;
    final simDate = widget.simulation.currentDate;
    final effectiveDate = simDate.addDays(1);

    return AppBottomSheet(
      title: _isRepayment
          ? 'Досрочное погашение кредита'
          : 'Оформить банковский кредит',
      subtitle: _isRepayment
          ? 'Погашение основного долга со следующего дня'
          : 'Кредитование бизнеса под 14% годовых',
      primaryActionLabel: _isRepayment ? 'Погасить кредит' : 'Взять кредит',
      secondaryActionLabel: 'Отмена',
      onSecondaryAction: () => Navigator.of(context).pop(),
      onPrimaryAction: _canSubmit(availableCash)
          ? () {
              final simBloc = context.read<SimulationBloc>();
              if (_isRepayment) {
                final repayMoney = Money((_repayAmountByn * 100).round());
                simBloc.add(
                  DecisionSubmitted(
                    RepayLoanEarly(date: effectiveDate, amount: repayMoney),
                  ),
                );
                Navigator.of(context).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'Заявка на досрочное погашение (${formatMoney(repayMoney)}) принята со следующего дня',
                    ),
                  ),
                );
              } else {
                final loanMoney = Money((_takeLoanAmountByn * 100).round());
                simBloc.add(
                  DecisionSubmitted(
                    TakeLoan(
                      date: effectiveDate,
                      amount: loanMoney,
                      termMonths: _termMonths,
                      annualRateBp: _annualRateBp,
                    ),
                  ),
                );
                Navigator.of(context).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'Решение о получении кредита (${formatMoney(loanMoney)}) принято со следующего дня',
                    ),
                  ),
                );
              }
            }
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Переключатель режима: Оформить / Погасить
          SegmentedTabs(
            items: const ['Взять кредит', 'Досрочное погашение'],
            selectedIndex: _isRepayment ? 1 : 0,
            onSelected: (idx) {
              setState(() {
                _isRepayment = idx == 1;
              });
            },
          ),

          const SizedBox(height: AppSpacing.md),

          if (!_isRepayment)
            _buildTakeLoanContent(availableCash, effectiveDate)
          else
            _buildRepayLoanContent(availableCash, effectiveDate),
        ],
      ),
    );
  }

  bool _canSubmit(Money availableCash) {
    if (_isRepayment) {
      final repayMoney = Money((_repayAmountByn * 100).round());
      return repayMoney > Money.zero &&
          repayMoney <= availableCash &&
          repayMoney <= _currentDebt;
    } else {
      return _takeLoanAmountByn >= 1000;
    }
  }

  Widget _buildTakeLoanContent(Money availableCash, dynamic effectiveDate) {
    final loanMoney = Money((_takeLoanAmountByn * 100).round());
    final annuityResult = monthlyAnnuityPayment(
      principal: loanMoney,
      annualInterestRate: _annualRate,
      termMonths: _termMonths,
    );
    final annuity = annuityResult.valueOrNull ?? Money.zero;
    final totalPayment = annuity * _termMonths;
    final overpayment = totalPayment - loanMoney;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 1. Сумма кредита
        StepperField(
          label: 'Сумма кредита',
          value: _takeLoanAmountByn,
          unit: 'Br',
          step: 1000,
          min: 1000,
          max: 100000,
          formatter: (val) => val.toInt().toString(),
          onChanged: (val) {
            setState(() {
              _takeLoanAmountByn = val.toDouble();
            });
          },
        ),

        const SizedBox(height: AppSpacing.md),

        // 2. Срок кредита
        Text(
          'Срок кредитования',
          style: AppTextStyles.bodyMedium.copyWith(
            color: AppColors.textSecondary,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        SegmentedTabs(
          items: const ['6 мес', '12 мес', '24 мес', '36 мес'],
          selectedIndex: [6, 12, 24, 36].indexOf(_termMonths),
          onSelected: (idx) {
            setState(() {
              _termMonths = [6, 12, 24, 36][idx];
            });
          },
        ),

        const SizedBox(height: AppSpacing.md),

        // 3. Параметры кредита и расчёт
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
              const Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Расчёт аннуитета', style: AppTextStyles.titleMedium),
                  ForecastBadge(),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              const ValueRow(
                label: 'Процентная ставка',
                value: '14,0% годовых',
              ),
              const SizedBox(height: AppSpacing.xs),
              ValueRow(
                label: 'Ежемесячный платёж (аннуитет)',
                value: formatMoney(annuity),
                isEmphasized: true,
              ),
              const SizedBox(height: AppSpacing.xs),
              ValueRow(
                label: 'Переплата по процентам',
                value: formatMoney(overpayment),
              ),
              const SizedBox(height: AppSpacing.xs),
              ValueRow(
                label: 'Всего к возврату',
                value: formatMoney(totalPayment),
              ),
              const Divider(height: AppSpacing.lg),
              ValueRow(
                label: 'Поступление на счёт (Дт 51)',
                value: '+${formatMoney(loanMoney)}',
              ),
              const SizedBox(height: AppSpacing.xs),
              ValueRow(
                label: 'Остаток денег после зачисления',
                value: formatMoney(availableCash + loanMoney),
                isEmphasized: true,
              ),
            ],
          ),
        ),

        const SizedBox(height: AppSpacing.md),

        // Подсказка об учёте
        Container(
          padding: const EdgeInsets.all(AppSpacing.sm),
          decoration: BoxDecoration(
            color: AppColors.primaryLight.withValues(alpha: 0.35),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.info_outline,
                color: AppColors.primary,
                size: 20,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  'Деньги зачисляются на расчётный счёт со следующего дня (Дт 51 Кт ${_termMonths <= 12 ? "66" : "67"}). Ежемесячные платежи списываются 5-го числа.',
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildRepayLoanContent(Money availableCash, dynamic effectiveDate) {
    final currentDebt = _currentDebt;
    final maxAllowedKopecks = currentDebt < availableCash
        ? currentDebt.kopecks
        : availableCash.kopecks;
    final maxAllowedByn = (maxAllowedKopecks / 100).toDouble();

    final repayMoney = Money((_repayAmountByn * 100).round());
    final remainingDebtAfter = currentDebt - repayMoney;
    final remainingCashAfter = availableCash - repayMoney;

    final hasNoDebt = currentDebt <= Money.zero;
    final hasNoCash = availableCash <= Money.zero;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (hasNoDebt) ...[
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: AppColors.primaryLight.withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Row(
              children: [
                Icon(Icons.check_circle_outline, color: AppColors.primary),
                SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    'У предприятия нет активных кредитных обязательств.',
                    style: AppTextStyles.bodyMedium,
                  ),
                ),
              ],
            ),
          ),
        ] else ...[
          // Сумма досрочного погашения
          StepperField(
            label: 'Сумма погашения',
            value: _repayAmountByn,
            unit: 'Br',
            step: 500,
            min: maxAllowedByn > 0 ? 100 : 0,
            max: maxAllowedByn > 0 ? maxAllowedByn : 100,
            formatter: (val) => val.toInt().toString(),
            onChanged: (val) {
              setState(() {
                _repayAmountByn = val.toDouble();
              });
            },
          ),

          const SizedBox(height: AppSpacing.md),

          // Карточка расчёта досрочного погашения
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
                const Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Эффект погашения', style: AppTextStyles.titleMedium),
                    ForecastBadge(),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                ValueRow(
                  label: 'Текущий остаток долга',
                  value: formatMoney(currentDebt),
                ),
                const SizedBox(height: AppSpacing.xs),
                ValueRow(
                  label: 'Сумма досрочного погашения',
                  value: formatMoney(repayMoney),
                  isEmphasized: true,
                ),
                const SizedBox(height: AppSpacing.xs),
                ValueRow(
                  label: 'Остаток долга после выплаты',
                  value: formatMoney(remainingDebtAfter),
                ),
                const Divider(height: AppSpacing.lg),
                ValueRow(
                  label: 'Доступно на счёте 51',
                  value: formatMoney(availableCash),
                ),
                const SizedBox(height: AppSpacing.xs),
                ValueRow(
                  label: 'Остаток денег после платежа',
                  value: formatMoney(remainingCashAfter),
                  isEmphasized: true,
                ),
              ],
            ),
          ),

          const SizedBox(height: AppSpacing.md),

          if (hasNoCash) ...[
            Container(
              padding: const EdgeInsets.all(AppSpacing.sm),
              decoration: BoxDecoration(
                color: AppColors.danger.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: AppColors.danger.withValues(alpha: 0.3),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.error_outline,
                    color: AppColors.danger,
                    size: 20,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      'Недостаточно средств на расчётном счёте для досрочного погашения.',
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.danger,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
          ],

          // Образовательная подсказка о погашении
          Container(
            padding: const EdgeInsets.all(AppSpacing.sm),
            decoration: BoxDecoration(
              color: AppColors.primaryLight.withValues(alpha: 0.35),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.info_outline,
                  color: AppColors.primary,
                  size: 20,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    'Погашение основного долга уменьшает кредиторскую задолженность (Дт 67/66 Кт 51), не являясь расходом периода, но снижает ежемесячные процентные выплаты.',
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
