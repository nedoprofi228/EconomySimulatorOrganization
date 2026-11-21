import 'package:flutter/material.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../../app/theme/app_text_styles.dart';

/// A reusable placeholder widget displayed when lists or screens contain no data.
///
/// Follows design patterns from mockups `N12_saves.png`, `N13_notifications.png`,
/// and `N09_decision_history.png`.
class EmptyState extends StatelessWidget {
  /// Creates an empty state placeholder.
  const EmptyState({
    required this.title,
    this.description,
    this.message,
    this.icon = Icons.inbox_outlined,
    this.iconWidget,
    this.actionLabel,
    this.onAction,
    this.action,
    this.compact = false,
    this.padding = AppSpacing.cardPadding,
    super.key,
  });

  /// Main title of the empty state (e.g. «История решений пуста», «Нет сохранений»).
  final String title;

  /// Explanatory description text.
  final String? description;

  /// Alias for [description].
  final String? message;

  /// IconData displayed inside the icon circle.
  final IconData icon;

  /// Custom icon widget overriding [icon].
  final Widget? iconWidget;

  /// Label for primary action button (e.g. «Начать симуляцию», «Обновить»).
  final String? actionLabel;

  /// Callback when [actionLabel] button is tapped.
  final VoidCallback? onAction;

  /// Custom action widget overriding [actionLabel] button.
  final Widget? action;

  /// Compact mode for embedding inside smaller cards and section blocks.
  final bool compact;

  /// Outer padding around the empty state content.
  final EdgeInsetsGeometry padding;

  String? get _effectiveDescription => description ?? message;

  @override
  Widget build(BuildContext context) {
    final effectiveDesc = _effectiveDescription;
    final iconContainerSize = compact ? 48.0 : 64.0;
    final iconSize = compact ? 24.0 : 32.0;

    return Center(
      child: Padding(
        padding: padding,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              width: iconContainerSize,
              height: iconContainerSize,
              decoration: const BoxDecoration(
                color: AppColors.surfaceSubtle,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child:
                  iconWidget ??
                  Icon(icon, size: iconSize, color: AppColors.textSecondary),
            ),
            SizedBox(height: compact ? AppSpacing.sm : AppSpacing.lg),
            Text(
              title,
              style: compact
                  ? AppTextStyles.titleMedium
                  : AppTextStyles.headlineMedium,
              textAlign: TextAlign.center,
            ),
            if (effectiveDesc != null) ...[
              const SizedBox(height: AppSpacing.xs),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 320.0),
                child: Text(
                  effectiveDesc,
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: AppColors.textSecondary,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ],
            if (action != null) ...[
              SizedBox(height: compact ? AppSpacing.md : AppSpacing.xl),
              action!,
            ] else if (actionLabel != null && onAction != null) ...[
              SizedBox(height: compact ? AppSpacing.md : AppSpacing.xl),
              FilledButton(onPressed: onAction, child: Text(actionLabel!)),
            ],
          ],
        ),
      ),
    );
  }
}
