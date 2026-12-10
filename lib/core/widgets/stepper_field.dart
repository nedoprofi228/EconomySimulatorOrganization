import 'package:flutter/material.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../../app/theme/app_text_styles.dart';

/// An interactive numeric stepper control with «−» and «+» buttons.
///
/// Clicking/tapping the center value opens a direct numeric input dialog so
/// desktop and mobile users can jump directly to any value without repeated clicks.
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

  Future<void> _showDirectInputDialog(BuildContext context) async {
    if (!enabled) return;
    final isInteger = value is int && step is int && min == min.roundToDouble();
    final stepStr = step.toString();
    final stepDecimals = stepStr.contains('.')
        ? stepStr.split('.')[1].length
        : 0;
    final decimals = isInteger ? 0 : (stepDecimals > 2 ? stepDecimals : 2);
    final initialText = isInteger
        ? value.round().toString()
        : value.toStringAsFixed(decimals);

    await showDialog<void>(
      context: context,
      builder: (dialogCtx) => _StepperInputDialog(
        title: label ?? 'Введите значение',
        initialText: initialText,
        unit: unit,
        isInteger: isInteger,
        min: min,
        max: max,
        decimals: decimals,
        minText: _formatBound(min, decimals),
        maxText: max.isFinite ? _formatBound(max, decimals) : null,
        onApply: (parsed) {
          final result = isInteger ? parsed.round() : _roundStep(parsed);
          onChanged(result);
        },
      ),
    );
  }

  String _formatBound(num val, int decimals) {
    if (decimals == 0) return val.round().toString();
    return val.toStringAsFixed(decimals).replaceAll('.', ',');
  }

  @override
  Widget build(BuildContext context) {
    final centerText = ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 74.0),
      child: Tooltip(
        message: enabled ? 'Нажмите, чтобы ввести число с клавиатуры' : '',
        child: InkWell(
          onTap: enabled ? () => _showDirectInputDialog(context) : null,
          borderRadius: AppSpacing.borderRadiusSm,
          child: Container(
            height: height,
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
            decoration: BoxDecoration(
              color: enabled ? AppColors.surfaceSubtle : Colors.transparent,
              borderRadius: AppSpacing.borderRadiusSm,
              border: Border.all(
                color: enabled ? AppColors.borderSubtle : Colors.transparent,
              ),
            ),
            child: Text(
              _formatDisplayValue(),
              style: AppTextStyles.metricMedium,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
      ),
    );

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
        const SizedBox(width: 4),
        MouseRegion(
          cursor: enabled ? SystemMouseCursors.text : SystemMouseCursors.basic,
          child: centerText,
        ),
        const SizedBox(width: 4),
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

class _StepperInputDialog extends StatefulWidget {
  const _StepperInputDialog({
    required this.title,
    required this.initialText,
    required this.unit,
    required this.isInteger,
    required this.min,
    required this.max,
    required this.decimals,
    required this.minText,
    required this.maxText,
    required this.onApply,
  });

  final String title;
  final String initialText;
  final String? unit;
  final bool isInteger;
  final num min;
  final num max;
  final int decimals;
  final String minText;
  final String? maxText;
  final ValueChanged<double> onApply;

  @override
  State<_StepperInputDialog> createState() => _StepperInputDialogState();
}

class _StepperInputDialogState extends State<_StepperInputDialog> {
  late final TextEditingController _controller;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialText)
      ..selection = TextSelection(
        baseOffset: 0,
        extentOffset: widget.initialText.length,
      );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final raw = _controller.text
        .trim()
        .replaceAll(',', '.')
        .replaceAll(' ', '');
    final parsed = widget.isInteger ? int.tryParse(raw) : double.tryParse(raw);
    if (parsed == null) {
      setState(() => _errorText = 'Введите корректное число');
      return;
    }
    var clamped = parsed.toDouble();
    if (clamped < widget.min.toDouble()) clamped = widget.min.toDouble();
    if (widget.max.isFinite && clamped > widget.max.toDouble()) {
      clamped = widget.max.toDouble();
    }
    Navigator.of(context).pop();
    widget.onApply(clamped);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title, style: AppTextStyles.titleLarge),
      content: SizedBox(
        width: 280,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              key: const Key('stepper_direct_input_field'),
              controller: _controller,
              autofocus: true,
              keyboardType: TextInputType.numberWithOptions(
                decimal: !widget.isInteger,
              ),
              decoration: InputDecoration(
                suffixText: widget.unit,
                errorText: _errorText,
                helperText: widget.maxText != null
                    ? 'Допустимо: от ${widget.minText} до ${widget.maxText}'
                    : 'Минимум: ${widget.minText}',
                border: const OutlineInputBorder(),
              ),
              onSubmitted: (_) => _submit(),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Отмена'),
        ),
        FilledButton(
          key: const Key('stepper_direct_input_submit'),
          onPressed: _submit,
          child: const Text('Применить'),
        ),
      ],
    );
  }
}
