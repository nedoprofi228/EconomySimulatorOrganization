import 'package:flutter/material.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/format/money_format.dart';
import '../../../core/widgets/section_card.dart';
import '../../../engine/money.dart';
import '../models/scenario_definition.dart';

/// Таблица сравнительного анализа 4 сценариев (макет 10_scenario_analysis).
class ScenarioComparisonTableCard extends StatelessWidget {
  final List<ScenarioRowData> rows;
  final ScenarioType selectedType;
  final ValueChanged<ScenarioType> onScenarioSelected;

  const ScenarioComparisonTableCard({
    super.key,
    required this.rows,
    required this.selectedType,
    required this.onScenarioSelected,
  });

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      title: 'Сравнение сценариев',
      trailing: Text(
        'Br · за 30 дней',
        style: AppTextStyles.bodySmall.copyWith(color: AppColors.textSecondary),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          horizontalMargin: 8,
          columnSpacing: 16,
          headingRowHeight: 38,
          dataRowMinHeight: 44,
          dataRowMaxHeight: 48,
          columns: [
            DataColumn(
              label: Text(
                'Сценарий',
                style: AppTextStyles.labelSmall.copyWith(
                  fontWeight: FontWeight.bold,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
            DataColumn(
              numeric: true,
              label: Text(
                'Выручка\nбез НДС',
                textAlign: TextAlign.right,
                style: AppTextStyles.labelSmall.copyWith(
                  fontWeight: FontWeight.bold,
                  color: AppColors.textSecondary,
                  fontSize: 10,
                ),
              ),
            ),
            DataColumn(
              numeric: true,
              label: Text(
                'Чистая\nприбыль',
                textAlign: TextAlign.right,
                style: AppTextStyles.labelSmall.copyWith(
                  fontWeight: FontWeight.bold,
                  color: AppColors.textSecondary,
                  fontSize: 10,
                ),
              ),
            ),
            DataColumn(
              numeric: true,
              label: Text(
                'Рент.\nпродаж',
                textAlign: TextAlign.right,
                style: AppTextStyles.labelSmall.copyWith(
                  fontWeight: FontWeight.bold,
                  color: AppColors.textSecondary,
                  fontSize: 10,
                ),
              ),
            ),
            DataColumn(
              numeric: true,
              label: Text(
                'Деньги\nна конец',
                textAlign: TextAlign.right,
                style: AppTextStyles.labelSmall.copyWith(
                  fontWeight: FontWeight.bold,
                  color: AppColors.textSecondary,
                  fontSize: 10,
                ),
              ),
            ),
            DataColumn(
              numeric: true,
              label: Text(
                'Мин.\nостаток\nденег',
                textAlign: TextAlign.right,
                style: AppTextStyles.labelSmall.copyWith(
                  fontWeight: FontWeight.bold,
                  color: AppColors.textSecondary,
                  fontSize: 10,
                ),
              ),
            ),
          ],
          rows: rows.map((r) {
            final isSelected = r.type == selectedType;
            final isMinCashNegative = r.minCash < Money.zero;
            final isProfitNegative = r.netProfit < Money.zero;

            final rosPct = (r.returnOnSales * 100)
                .toStringAsFixed(1)
                .replaceAll('.', ',');

            return DataRow(
              selected: isSelected,
              onSelectChanged: (_) => onScenarioSelected(r.type),
              color: WidgetStateProperty.resolveWith<Color?>((states) {
                if (isSelected) {
                  return AppColors.primary.withValues(alpha: 0.09);
                }
                return null;
              }),
              cells: [
                DataCell(
                  Text(
                    r.name,
                    style: AppTextStyles.bodyMedium.copyWith(
                      fontWeight: isSelected
                          ? FontWeight.bold
                          : FontWeight.w500,
                      color: isSelected
                          ? AppColors.primary
                          : AppColors.textPrimary,
                    ),
                  ),
                ),
                DataCell(
                  Text(
                    formatMoney(r.revenueNet, showKopecks: false, symbol: ''),
                    style: AppTextStyles.bodyMedium.copyWith(
                      fontWeight: isSelected
                          ? FontWeight.bold
                          : FontWeight.normal,
                    ),
                  ),
                ),
                DataCell(
                  Text(
                    formatMoney(r.netProfit, showKopecks: false, symbol: ''),
                    style: AppTextStyles.bodyMedium.copyWith(
                      fontWeight: FontWeight.bold,
                      color: isProfitNegative
                          ? AppColors.danger
                          : (isSelected
                                ? AppColors.primary
                                : AppColors.textPrimary),
                    ),
                  ),
                ),
                DataCell(
                  Text(
                    '$rosPct%',
                    style: AppTextStyles.bodyMedium.copyWith(
                      fontWeight: isSelected
                          ? FontWeight.bold
                          : FontWeight.normal,
                      color: isProfitNegative
                          ? AppColors.danger
                          : AppColors.textPrimary,
                    ),
                  ),
                ),
                DataCell(
                  Text(
                    formatMoney(r.endingCash, showKopecks: false, symbol: ''),
                    style: AppTextStyles.bodyMedium.copyWith(
                      fontWeight: isSelected
                          ? FontWeight.bold
                          : FontWeight.normal,
                    ),
                  ),
                ),
                DataCell(
                  Text(
                    formatMoney(r.minCash, showKopecks: false, symbol: ''),
                    style: AppTextStyles.bodyMedium.copyWith(
                      fontWeight: isSelected
                          ? FontWeight.bold
                          : FontWeight.normal,
                      color: isMinCashNegative
                          ? AppColors.danger
                          : AppColors.textPrimary,
                    ),
                  ),
                ),
              ],
            );
          }).toList(),
        ),
      ),
    );
  }
}
