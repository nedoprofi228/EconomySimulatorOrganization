import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../app/router.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/format/date_format.dart';
import '../../../core/format/money_format.dart';
import '../../../core/layout/breakpoints.dart';
import '../../../core/widgets/section_card.dart';
import '../../../engine/accounting/accounts.dart';
import '../../../engine/calendar.dart';
import '../../../engine/money.dart';
import '../../simulation/bloc/simulation_bloc.dart';

/// Экран "Зарплата и налоги" (макет N03_payroll_taxes).
class PayrollTaxesPage extends StatelessWidget {
  final bool embedded;

  const PayrollTaxesPage({super.key, this.embedded = false});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SimulationBloc, SimulationState>(
      builder: (context, state) {
        final sim = context.read<SimulationBloc>().simulation;
        final enterprise = sim?.enterprise;
        final currentDate =
            enterprise?.currentDate ?? const SimDate(2026, 4, 30);
        final businessName = 'Пекарня «Успех»';
        final periodTitle =
            '${formatSimMonthYear(currentDate)} · $businessName';

        // Данные сотрудников
        final employees = enterprise?.employees ?? const [];

        // Расчёт расчётной ведомости
        int totalGrossKopecks = 0;
        int totalIncomeTaxKopecks = 0;
        int totalFszn1Kopecks = 0;
        int totalNetSalaryKopecks = 0;

        final payrollRows = employees.map((emp) {
          final gross = emp.monthlySalary;
          final grossKopecks = gross.kopecks;

          // Подоходный налог 13% (1300 bp)
          final incomeTaxKopecks = (grossKopecks * 1300 / 10000).round();
          // ФСЗН 1% (100 bp)
          final fszn1Kopecks = (grossKopecks * 100 / 10000).round();
          // К выплате "на руки"
          final netKopecks = grossKopecks - incomeTaxKopecks - fszn1Kopecks;

          totalGrossKopecks += grossKopecks;
          totalIncomeTaxKopecks += incomeTaxKopecks;
          totalFszn1Kopecks += fszn1Kopecks;
          totalNetSalaryKopecks += netKopecks;

          return _PayrollEmployeeItem(
            name: emp.position,
            baseSalary: gross,
            accrued: gross,
            incomeTax: Money(incomeTaxKopecks),
            fszn1: Money(fszn1Kopecks),
            netSalary: Money(netKopecks),
          );
        }).toList();

        final totalGross = Money(totalGrossKopecks);
        final totalIncomeTax = Money(totalIncomeTaxKopecks);
        final totalFszn1 = Money(totalFszn1Kopecks);
        final totalNetSalary = Money(totalNetSalaryKopecks);

        // Взносы нанимателя: ФСЗН 34% (3400 bp), Белгосстрах 0.6% (60 bp), Итого 34.6%
        final employerFsznKopecks = (totalGrossKopecks * 3400 / 10000).round();
        final belgossstrahKopecks = (totalGrossKopecks * 60 / 10000).round();
        final totalEmployerContributionsKopecks =
            employerFsznKopecks + belgossstrahKopecks;

        final employerFszn = Money(employerFsznKopecks);
        final belgossstrah = Money(belgossstrahKopecks);
        final totalEmployerContributions = Money(
          totalEmployerContributionsKopecks,
        );

        // Реальные налоги предприятия из учётного журнала (сч. 68.НДС − сч. 18, сч. 68.Прибыль)
        final vat68Credit = enterprise != null
            ? enterprise.ledger.getBalance(Account.a68Vat).credit
            : Money.zero;
        final vat18Debit = enterprise != null
            ? enterprise.ledger.getBalance(Account.a18).debit
            : Money.zero;
        final fixedVat = enterprise?.vatPayableForClosedPeriod ?? Money.zero;
        final unfixedVat = vat68Credit > fixedVat
            ? vat68Credit - fixedVat
            : Money.zero;
        final currentPeriodVat = unfixedVat > vat18Debit
            ? unfixedVat - vat18Debit
            : Money.zero;
        final vatPayable = fixedVat + currentPeriodVat;

        final vatEnabled = enterprise?.settings.tax.isVatEnabled ?? true;
        final vatPeriodTitle =
            (enterprise?.settings.tax.vatPeriodQuarter ?? true)
            ? 'Поквартально · уплата до 22-го числа'
            : 'Ежемесячно · уплата до 22-го числа';
        final vatStatusNote = !vatEnabled
            ? 'НДС отключён в настройках'
            : fixedVat > Money.zero
            ? 'Зафиксировано к уплате за закрытый период'
            : 'Сальдо по сч. 68.НДС за вычетом сч. 18';

        final fixedProfitTax =
            enterprise?.incomeTaxPayableForClosedPeriod ?? Money.zero;
        final ledgerProfitTax = enterprise != null
            ? enterprise.ledger.getBalance(Account.a68IncomeTax).credit
            : Money.zero;
        final profitTax = fixedProfitTax > Money.zero
            ? fixedProfitTax
            : ledgerProfitTax;
        final incomeTaxRatePct =
            (enterprise?.settings.tax.incomeTaxRateBp ?? 2000) ~/ 100;
        final profitTaxStatusNote = fixedProfitTax > Money.zero
            ? 'К уплате до 22-го числа по закрытому кварталу'
            : ledgerProfitTax > Money.zero
            ? 'Сальдо по сч. 68.Прибыль'
            : 'Начисляется в конце квартала (по налоговой базе)';

        final desktop = isDesktopLayout(context);
        final listView = ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            // Карточка "Расчётная ведомость"
            SectionCard(
              title: 'Расчётная ведомость',
              trailing: Text(
                'Br · ${formatSimMonthYear(currentDate).toLowerCase()}',
                style: AppTextStyles.labelSmall.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: DataTable(
                      columnSpacing: 16,
                      horizontalMargin: 4,
                      headingRowHeight: 36,
                      dataRowMinHeight: 32,
                      dataRowMaxHeight: 40,
                      columns: const [
                        DataColumn(
                          label: Text(
                            'Сотрудник',
                            style: AppTextStyles.labelSmall,
                          ),
                        ),
                        DataColumn(
                          numeric: true,
                          label: Text('Оклад', style: AppTextStyles.labelSmall),
                        ),
                        DataColumn(
                          numeric: true,
                          label: Text(
                            'Начислено',
                            style: AppTextStyles.labelSmall,
                          ),
                        ),
                        DataColumn(
                          numeric: true,
                          label: Text(
                            'Подоходный 13%',
                            style: AppTextStyles.labelSmall,
                          ),
                        ),
                        DataColumn(
                          numeric: true,
                          label: Text(
                            'ФСЗН 1%',
                            style: AppTextStyles.labelSmall,
                          ),
                        ),
                        DataColumn(
                          numeric: true,
                          label: Text(
                            'К выплате',
                            style: AppTextStyles.labelSmall,
                          ),
                        ),
                      ],
                      rows: [
                        ...payrollRows.map((item) {
                          return DataRow(
                            cells: [
                              DataCell(
                                Text(item.name, style: AppTextStyles.bodySmall),
                              ),
                              DataCell(
                                Text(
                                  formatMoney(
                                    item.baseSalary,
                                    showKopecks: false,
                                    symbol: '',
                                  ),
                                  style: AppTextStyles.bodySmall,
                                ),
                              ),
                              DataCell(
                                Text(
                                  formatMoney(
                                    item.accrued,
                                    showKopecks: false,
                                    symbol: '',
                                  ),
                                  style: AppTextStyles.bodySmall,
                                ),
                              ),
                              DataCell(
                                Text(
                                  formatMoney(
                                    item.incomeTax,
                                    showKopecks: false,
                                    symbol: '',
                                  ),
                                  style: AppTextStyles.bodySmall,
                                ),
                              ),
                              DataCell(
                                Text(
                                  formatMoney(
                                    item.fszn1,
                                    showKopecks: false,
                                    symbol: '',
                                  ),
                                  style: AppTextStyles.bodySmall,
                                ),
                              ),
                              DataCell(
                                Text(
                                  formatMoney(
                                    item.netSalary,
                                    showKopecks: false,
                                    symbol: '',
                                  ),
                                  style: AppTextStyles.bodySmall,
                                ),
                              ),
                            ],
                          );
                        }),
                        // Строка Итого
                        DataRow(
                          color: WidgetStateProperty.all(
                            AppColors.primaryLight,
                          ),
                          cells: [
                            DataCell(
                              Text(
                                'Итого',
                                style: AppTextStyles.titleSmall.copyWith(
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            DataCell(
                              Text(
                                formatMoney(
                                  totalGross,
                                  showKopecks: false,
                                  symbol: '',
                                ),
                                style: AppTextStyles.titleSmall.copyWith(
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            DataCell(
                              Text(
                                formatMoney(
                                  totalGross,
                                  showKopecks: false,
                                  symbol: '',
                                ),
                                style: AppTextStyles.titleSmall.copyWith(
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            DataCell(
                              Text(
                                formatMoney(
                                  totalIncomeTax,
                                  showKopecks: false,
                                  symbol: '',
                                ),
                                style: AppTextStyles.titleSmall.copyWith(
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            DataCell(
                              Text(
                                formatMoney(
                                  totalFszn1,
                                  showKopecks: false,
                                  symbol: '',
                                ),
                                style: AppTextStyles.titleSmall.copyWith(
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            DataCell(
                              Text(
                                formatMoney(
                                  totalNetSalary,
                                  showKopecks: false,
                                  symbol: '',
                                ),
                                style: AppTextStyles.titleSmall.copyWith(
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'К выплате за месяц, до учёта аванса.',
                    style: AppTextStyles.labelSmall.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),

            // Карточка "Взносы нанимателя"
            SectionCard(
              title: 'Взносы нанимателя',
              child: Column(
                children: [
                  _buildRow('ФСЗН · 34%', employerFszn),
                  _buildRow('Белгосстрах · 0,6%', belgossstrah),
                  const Divider(height: AppSpacing.sm),
                  _buildHighlightRow(
                    'Итого · 34,6%',
                    totalEmployerContributions,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),

            // Карточка "Налоги предприятия"
            SectionCard(
              title: 'Налоги предприятия',
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'НДС к уплате',
                                style: AppTextStyles.bodyMedium,
                              ),
                              Text(
                                vatPeriodTitle,
                                style: AppTextStyles.labelSmall,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                formatMoney(vatPayable),
                                style: AppTextStyles.titleSmall.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                vatStatusNote,
                                style: AppTextStyles.labelSmall,
                                textAlign: TextAlign.end,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: AppSpacing.md),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Налог на прибыль · $incomeTaxRatePct%',
                                style: AppTextStyles.bodyMedium,
                              ),
                              const Text(
                                'Уплата по итогам квартала',
                                style: AppTextStyles.labelSmall,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                formatMoney(profitTax),
                                style: AppTextStyles.titleSmall.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                profitTaxStatusNote,
                                style: AppTextStyles.labelSmall,
                                textAlign: TextAlign.end,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xxl),
          ],
        );

        final body = SafeArea(
          child: desktop
              ? Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1120),
                    child: listView,
                  ),
                )
              : listView,
        );
        if (embedded) return body;
        return Scaffold(
          appBar: AppBar(
            leading: IconButton(
              icon: const Icon(Icons.arrow_back),
              onPressed: () => _handleBack(context),
            ),
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Зарплата и налоги',
                  style: AppTextStyles.titleMedium,
                ),
                Text(
                  periodTitle,
                  style: AppTextStyles.labelSmall.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
            actions: [
              IconButton(
                icon: const Icon(
                  Icons.help_outline_rounded,
                  size: 20,
                  color: AppColors.primary,
                ),
                tooltip: 'Открыть урок',
                onPressed: () => context.push('/book/lesson?id=L06'),
              ),
              const SizedBox(
                width: 1,
                height: 1,
                child: Opacity(
                  opacity: 0.001,
                  child: Text('N03_payroll_taxes'),
                ),
              ),
            ],
          ),
          body: body,
        );
      },
    );
  }

  Widget _buildRow(String label, Money amount) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(child: Text(label, style: AppTextStyles.bodyMedium)),
          Text(
            formatMoney(amount),
            style: AppTextStyles.bodyMedium.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHighlightRow(String label, Money amount) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: 8,
      ),
      decoration: BoxDecoration(
        color: AppColors.primaryLight,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              label,
              style: AppTextStyles.titleSmall.copyWith(
                color: AppColors.primary,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          Text(
            formatMoney(amount),
            style: AppTextStyles.titleSmall.copyWith(
              color: AppColors.primary,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  void _handleBack(BuildContext context) {
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    } else {
      try {
        context.go(AppRoutePaths.analytics);
      } catch (_) {}
    }
  }
}

class _PayrollEmployeeItem {
  final String name;
  final Money baseSalary;
  final Money accrued;
  final Money incomeTax;
  final Money fszn1;
  final Money netSalary;

  const _PayrollEmployeeItem({
    required this.name,
    required this.baseSalary,
    required this.accrued,
    required this.incomeTax,
    required this.fszn1,
    required this.netSalary,
  });
}
