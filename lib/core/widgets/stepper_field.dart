import 'package:flutter/material.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../../app/theme/app_text_styles.dart';

/// An interactive numeric stepper control with «−» and «+» buttons.
///
/// Follows design patterns from mockup `N15_management_prices.png` and
/// `06_business_management.png`. Prevents floating point accumulation errors
/// and disables stepper buttons at [min] and [max] bounds.
class StepperField extends StatelessWidget {
  /// Creates a stepper field.
  const StepperField({
    required this.value,
    required this.onChanged,
    this.step = 1.0,
    this.min = 0.0,
    this.max = double.infinity,
    this.label,
    this.formatter,
    this.unit,
    this.enabled = true,
    this.height = 40.0,
    super.key,
  });

  /// Current numeric parameter value.
  final num value;

  /// Callback when parameter value changes.
  final ValueChanged<num> onChanged;

  /// Amount to increment/decrement per button press.
  final num step;

  /// Minimum allowable value (disables «−» button at or below this value).
  final num min;

  /// Maximum allowable value (disables «+» button at or above this value).
  final num max;

  /// Optional label displayed to the left of the stepper controls.
  final String? label;

  /// Custom formatter converting [value] to display string.
  final String Function(num value)? formatter;

  /// Unit suffix (e.g. «Br», «чел.», «кг», «шт.»).
  final String? unit;

  /// Whether the stepper is enabled for user interaction.
  final bool enabled;

  /// Height of the stepper buttons and container.
  final double height;

  bool get _canDecrement => enabled && value > min;
  bool get _canIncrement => enabled && value < max;

  num _roundStep(num val) {
    final stepStr = step.toString();
    final decimals = stepStr.contains('.') ? stepStr.split('.')[1].length : 0;
    if (decimals > 0) {
      return num.parse(val.toStringAsFixed(decimals));
    }
    return val.round();
  }

  void _onDecrement() {
    if (!_canDecrement) return;
    final next = _roundStep(value - step);
    onChanged(next < min ? min : next);
  }

  void _onIncrement() {
    if (!_canIncrement) return;
    final next = _roundStep(value + step);
    onChanged(next > max ? max : next);
  }

  String _formatDisplayValue() {
    if (formatter != null) {
      return formatter!(value);
    }
    String formattedNumber;
    if (value is int && step is int) {
      formattedNumber = value.toString();
    } else {
      final stepStr = step.toString();
      final stepDecimals = stepStr.contains('.')
          ? stepStr.split('.')[1].length
          : 0;
      final decimals = stepDecimals > 2 ? stepDecimals : 2;
      formattedNumber = value.toStringAsFixed(decimals).replaceAll('.', ',');
    }

    if (unit != null && unit!.isNotEmpty) {
      return '$formattedNumber\u00A0$unit';
    }
    return formattedNumber;
  }

  @override
  Widget build(BuildContext context) {
    final controls = Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        _StepperButton(
          icon: Icons.remove_rounded,
          tooltip: 'Уменьшить',
          isEnabled: _canDecrement,
          size: height,
          onPressed: _canDecrement ? _onDecrement : null,
        ),
        ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 70.0),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
            child: Text(
              _formatDisplayValue(),
              style: AppTextStyles.metricMedium,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
        _StepperButton(
          icon: Icons.add_rounded,
          tooltip: 'Увеличить',
          isEnabled: _canIncrement,
          size: height,
          onPressed: _canIncrement ? _onIncrement : null,
        ),
      ],
    );

    if (label != null) {
      return Row(
        children: [
          Expanded(child: Text(label!, style: AppTextStyles.bodyMedium)),
          const SizedBox(width: AppSpacing.md),
          controls,
        ],
      );
    }

    return controls;
  }
}

class _StepperButton extends StatelessWidget {
  const _StepperButton({
    required this.icon,
    required this.tooltip,
    required this.isEnabled,
    required this.size,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final bool isEnabled;
  final double size;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: isEnabled ? AppColors.surfaceSubtle : AppColors.borderSubtle,
        borderRadius: AppSpacing.borderRadiusSm,
        border: Border.all(
          color: isEnabled ? AppColors.cardBorder : AppColors.borderSubtle,
          width: 1.0,
        ),
      ),
      child: IconButton(
        icon: Icon(
          icon,
          size: 18.0,
          color: isEnabled ? AppColors.textPrimary : AppColors.textMuted,
        ),
        tooltip: isEnabled ? tooltip : null,
        padding: EdgeInsets.zero,
        constraints: BoxConstraints.tightFor(width: size, height: size),
        splashRadius: size / 2,
        onPressed: onPressed,
      ),
    );
  }
}
