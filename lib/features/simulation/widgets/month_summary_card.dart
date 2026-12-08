import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/format/date_format.dart';
import '../../../engine/reports/month_summary.dart';

/// Компактная карточка автоматических выводов «Итоги месяца» на панели предприятия.
class MonthSummaryCard extends StatefulWidget {
  final MonthSummary summary;

  const MonthSummaryCard({super.key, required this.summary});

  @override
  State<MonthSummaryCard> createState() => _MonthSummaryCardState();
}

class _MonthSummaryCardState extends State<MonthSummaryCard> {
  bool _expanded = true;

  @override
  Widget build(BuildContext context) {
    final s = widget.summary;
    final periodTitle = formatSimMonthYear(s.month);
    final accentColor = s.isProfitable ? AppColors.primary : AppColors.danger;
    final accentBg = s.isProfitable
        ? AppColors.primarySurface
        : AppColors.dangerLight;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      child: Container(
        key: const Key('month_summary_card'),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: AppSpacing.borderRadiusLg,
          border: Border.all(color: accentColor.withAlpha(90)),
        ),
        child: Padding(
          padding: AppSpacing.cardPadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              InkWell(
                onTap: () => setState(() => _expanded = !_expanded),
                borderRadius: AppSpacing.borderRadiusSm,
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: accentBg,
                        borderRadius: AppSpacing.borderRadiusSm,
                      ),
                      child: Icon(
                        s.isProfitable
                            ? Icons.insights_rounded
                            : Icons.warning_amber_rounded,
                        color: accentColor,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Итоги месяца · $periodTitle',
                            style: AppTextStyles.titleSmall.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            s.headline,
                            style: AppTextStyles.bodySmall.copyWith(
                              color: accentColor,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      _expanded
                          ? Icons.keyboard_arrow_up_rounded
                          : Icons.keyboard_arrow_down_rounded,
                      color: AppColors.textSecondary,
                    ),
                  ],
                ),
              ),
              if (_expanded) ...[
                const SizedBox(height: AppSpacing.sm),
                const Divider(height: 1, color: AppColors.divider),
                const SizedBox(height: AppSpacing.sm),
                _buildBullet(
                  icon: Icons.analytics_outlined,
                  label: 'Почему так вышло:',
                  text: s.mainFactorNote,
                ),
                const SizedBox(height: AppSpacing.xs),
                _buildBullet(
                  icon: Icons.account_balance_wallet_outlined,
                  label: 'Прибыль и деньги:',
                  text: s.profitVsCashNote,
                ),
                const SizedBox(height: AppSpacing.xs),
                _buildBullet(
                  icon: Icons.lightbulb_outline_rounded,
                  label: 'Что проверить:',
                  text: s.recommendation,
                ),
                const SizedBox(height: AppSpacing.sm),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: () {
                      final router = GoRouter.maybeOf(context);
                      router?.go(AppRoutePaths.reports);
                    },
                    icon: const Icon(Icons.assessment_outlined, size: 16),
                    label: const Text('Открыть отчёты'),
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      foregroundColor: AppColors.primary,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBullet({
    required IconData icon,
    required String label,
    required String text,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Icon(icon, size: 15, color: AppColors.textSecondary),
        ),
        const SizedBox(width: AppSpacing.xs),
        Expanded(
          child: Text.rich(
            TextSpan(
              style: AppTextStyles.bodySmall.copyWith(
                color: AppColors.textSecondary,
                height: 1.35,
              ),
              children: [
                TextSpan(
                  text: '$label ',
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                TextSpan(text: text),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
