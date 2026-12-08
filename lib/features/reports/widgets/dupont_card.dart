import 'package:flutter/material.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/widgets/section_card.dart';
import '../../../engine/formulas/costs.dart';
import '../../../engine/formulas/result.dart';

/// Наглядная карточка-пирамида факторного разложения ROE по модели Дюпона.
class DupontCard extends StatelessWidget {
  final FormulaResult<DupontBreakdown> dupont;
  final VoidCallback? onHelpTap;

  const DupontCard({super.key, required this.dupont, this.onHelpTap});

  String _fmt(double value, int decimals) {
    final fixed = value.toStringAsFixed(decimals);
    final normalized = fixed.startsWith('-0.') && value.abs() < 0.0001
        ? fixed.substring(1)
        : fixed;
    return normalized.replaceAll('.', ',');
  }

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      title: 'Модель Дюпона (факторное разложение ROE)',
      titleMaxLines: 2,
      trailing: onHelpTap != null
          ? IconButton(
              icon: const Icon(
                Icons.help_outline_rounded,
                size: 20,
                color: AppColors.primary,
              ),
              tooltip: 'Открыть урок',
              onPressed: onHelpTap,
            )
          : null,
      caption:
          'Модель Дюпона связывает прибыль (ОПиУ), эффективность активов и структуру капитала (Баланс)',
      child: switch (dupont) {
        FormulaValue(:final value) => _buildPyramid(value),
        FormulaUndefined(:final reason) => _buildUndefined(reason),
      },
    );
  }

  Widget _buildUndefined(String reason) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surfaceSubtle,
        borderRadius: AppSpacing.borderRadiusMd,
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'ROE = —',
            style: AppTextStyles.titleMedium.copyWith(
              color: AppColors.textSecondary,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            reason,
            style: AppTextStyles.bodySmall.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPyramid(DupontBreakdown b) {
    final isRoePositive = b.roePercent >= 0;
    final roeBg = isRoePositive
        ? AppColors.primaryLight
        : AppColors.dangerLight;
    final roeColor = isRoePositive ? AppColors.primaryDark : AppColors.danger;

    return Column(
      children: [
        // Вершина пирамиды — итоговый ROE
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.md,
          ),
          decoration: BoxDecoration(
            color: roeBg,
            borderRadius: AppSpacing.borderRadiusMd,
            border: Border.all(
              color: isRoePositive ? AppColors.primary : AppColors.danger,
            ),
          ),
          child: Column(
            children: [
              Text(
                'Рентабельность собственного капитала (ROE)',
                textAlign: TextAlign.center,
                style: AppTextStyles.labelMedium.copyWith(color: roeColor),
              ),
              const SizedBox(height: AppSpacing.xs),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  '= ${_fmt(b.roePercent, 1)}% годовых',
                  style: AppTextStyles.headlineMedium.copyWith(
                    color: roeColor,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        const Icon(
          Icons.keyboard_arrow_up_rounded,
          color: AppColors.textMuted,
          size: 20,
        ),
        const SizedBox(height: AppSpacing.xs),

        // Три сомножителя Дюпона
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _FactorTile(
                  title: 'Чистая ROS',
                  value: '${_fmt(b.netRosPercent, 1)}%',
                  formula: 'Пч / В',
                  accentColor: AppColors.primary,
                ),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: AppSpacing.xs),
                child: Center(
                  child: Text(
                    '×',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ),
              Expanded(
                child: _FactorTile(
                  title: 'Оборачиваемость активов',
                  value: _fmt(b.assetTurnover, 2),
                  formula: 'В / Аср',
                  accentColor: AppColors.info,
                ),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: AppSpacing.xs),
                child: Center(
                  child: Text(
                    '×',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ),
              Expanded(
                child: _FactorTile(
                  title: 'Мультипликатор (А/СК)',
                  value: _fmt(b.equityMultiplier, 2),
                  formula: 'Аср / СКср',
                  accentColor: AppColors.scenarioCustom,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _FactorTile extends StatelessWidget {
  final String title;
  final String value;
  final String formula;
  final Color accentColor;

  const _FactorTile({
    required this.title,
    required this.value,
    required this.formula,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xs,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: AppColors.surfaceSubtle,
        borderRadius: AppSpacing.borderRadiusMd,
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final word in title.split(' '))
                  Text(
                    word,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    softWrap: false,
                    style: AppTextStyles.labelSmall.copyWith(
                      color: AppColors.textSecondary,
                      fontSize: 10.5,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: AppTextStyles.titleMedium.copyWith(
                color: accentColor,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            formula,
            textAlign: TextAlign.center,
            style: AppTextStyles.labelSmall.copyWith(
              color: AppColors.textMuted,
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }
}
