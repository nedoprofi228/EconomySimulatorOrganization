import 'package:flutter/material.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../../app/theme/app_text_styles.dart';

/// Unified base bottom sheet modal container for operational actions
/// (e.g. hiring staff, purchasing raw materials, applying for loans).
///
/// Mandated by mockups `N20_hire_sheet.png`, `N21_order_sheet.png`, and `docs/SCREENS.md`.
class AppBottomSheet extends StatelessWidget {
  /// Creates an AppBottomSheet widget.
  const AppBottomSheet({
    required this.title,
    required this.child,
    this.subtitle,
    this.primaryActionLabel,
    this.onPrimaryAction,
    this.isPrimaryActionLoading = false,
    this.isPrimaryActionEnabled = true,
    this.secondaryActionLabel = 'Отмена',
    this.onSecondaryAction,
    this.showCloseButton = false,
    this.showDragHandle = true,
    this.footer,
    this.padding = AppSpacing.screenPadding,
    super.key,
  });

  /// Displays the standardized [AppBottomSheet] as a modal bottom sheet.
  static Future<T?> show<T>({
    required BuildContext context,
    required String title,
    required Widget child,
    String? subtitle,
    String? primaryActionLabel,
    VoidCallback? onPrimaryAction,
    bool isPrimaryActionLoading = false,
    bool isPrimaryActionEnabled = true,
    String secondaryActionLabel = 'Отмена',
    VoidCallback? onSecondaryAction,
    bool showCloseButton = false,
    bool showDragHandle = true,
    Widget? footer,
    EdgeInsetsGeometry padding = AppSpacing.screenPadding,
    bool isDismissible = true,
    bool enableDrag = true,
  }) {
    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      isDismissible: isDismissible,
      enableDrag: enableDrag,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => AppBottomSheet(
        title: title,
        subtitle: subtitle,
        primaryActionLabel: primaryActionLabel,
        onPrimaryAction: onPrimaryAction,
        isPrimaryActionLoading: isPrimaryActionLoading,
        isPrimaryActionEnabled: isPrimaryActionEnabled,
        secondaryActionLabel: secondaryActionLabel,
        onSecondaryAction:
            onSecondaryAction ?? () => Navigator.of(sheetContext).pop(),
        showCloseButton: showCloseButton,
        showDragHandle: showDragHandle,
        footer: footer,
        padding: padding,
        child: child,
      ),
    );
  }

  /// Title of the action sheet (e.g. «Нанять сотрудника», «Заказ сырья»).
  final String title;

  /// Optional subtitle (e.g. «Пекарня «Успех» · 15 апреля 2026»).
  final String? subtitle;

  /// Scrollable body content (inputs, previews, calculations).
  final Widget child;

  /// Label for the primary action button (e.g. «+ Нанять», «✓ Оформить заказ»).
  final String? primaryActionLabel;

  /// Callback when primary action button is pressed.
  final VoidCallback? onPrimaryAction;

  /// Whether the primary action button is displaying a loading spinner.
  final bool isPrimaryActionLoading;

  /// Whether the primary action button is enabled.
  final bool isPrimaryActionEnabled;

  /// Label for the secondary / cancel action button (defaults to «Отмена»).
  final String secondaryActionLabel;

  /// Callback when secondary action button is pressed (defaults to pop).
  final VoidCallback? onSecondaryAction;

  /// Whether to display a close button in the header.
  final bool showCloseButton;

  /// Whether to display the top drag handle.
  final bool showDragHandle;

  /// Custom bottom action bar replacing default primary/secondary buttons.
  final Widget? footer;

  /// Padding for the scrollable child body.
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final maxHeight = mediaQuery.size.height * 0.9;
    final bottomInset = mediaQuery.viewInsets.bottom;

    return Container(
      constraints: BoxConstraints(maxHeight: maxHeight),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppSpacing.bottomSheetRadius,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showDragHandle) ...[
            const SizedBox(height: AppSpacing.sm),
            Container(
              width: 38,
              height: 4,
              decoration: const BoxDecoration(
                color: AppColors.dragHandle,
                borderRadius: AppSpacing.borderRadiusPill,
              ),
            ),
          ],
          Padding(
            padding: const EdgeInsets.only(
              left: AppSpacing.lg,
              right: AppSpacing.lg,
              top: AppSpacing.md,
              bottom: AppSpacing.sm,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        title,
                        style: AppTextStyles.headlineLarge,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (subtitle != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          subtitle!,
                          style: AppTextStyles.titleSmall,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ],
                  ),
                ),
                if (showCloseButton) ...[
                  const SizedBox(width: AppSpacing.sm),
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    color: AppColors.textSecondary,
                    onPressed: () => Navigator.of(context).maybePop(),
                  ),
                ],
              ],
            ),
          ),
          const Divider(color: AppColors.divider, height: 1.0),
          Flexible(
            child: SingleChildScrollView(padding: padding, child: child),
          ),
          const Divider(color: AppColors.divider, height: 1.0),
          SafeArea(
            top: false,
            child: Padding(
              padding: EdgeInsets.only(
                left: AppSpacing.lg,
                right: AppSpacing.lg,
                top: AppSpacing.md,
                bottom: AppSpacing.md + bottomInset,
              ),
              child: footer ?? _buildDefaultFooter(context),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDefaultFooter(BuildContext context) {
    final hasPrimary = primaryActionLabel != null;

    return Row(
      children: [
        if (secondaryActionLabel.isNotEmpty)
          Expanded(
            child: OutlinedButton(
              onPressed:
                  onSecondaryAction ?? () => Navigator.of(context).maybePop(),
              child: Text(secondaryActionLabel),
            ),
          ),
        if (secondaryActionLabel.isNotEmpty && hasPrimary)
          const SizedBox(width: AppSpacing.md),
        if (hasPrimary)
          Expanded(
            child: FilledButton(
              onPressed: isPrimaryActionEnabled && !isPrimaryActionLoading
                  ? onPrimaryAction
                  : null,
              child: isPrimaryActionLoading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.0,
                        color: Colors.white,
                      ),
                    )
                  : Text(primaryActionLabel!),
            ),
          ),
      ],
    );
  }
}

/// Convenience standalone function alias for [AppBottomSheet.show].
Future<T?> showAppBottomSheet<T>({
  required BuildContext context,
  required String title,
  required Widget child,
  String? subtitle,
  String? primaryActionLabel,
  VoidCallback? onPrimaryAction,
  bool isPrimaryActionLoading = false,
  bool isPrimaryActionEnabled = true,
  String secondaryActionLabel = 'Отмена',
  VoidCallback? onSecondaryAction,
  bool showCloseButton = false,
  bool showDragHandle = true,
  Widget? footer,
  EdgeInsetsGeometry padding = AppSpacing.screenPadding,
  bool isDismissible = true,
  bool enableDrag = true,
}) {
  return AppBottomSheet.show<T>(
    context: context,
    title: title,
    subtitle: subtitle,
    primaryActionLabel: primaryActionLabel,
    onPrimaryAction: onPrimaryAction,
    isPrimaryActionLoading: isPrimaryActionLoading,
    isPrimaryActionEnabled: isPrimaryActionEnabled,
    secondaryActionLabel: secondaryActionLabel,
    onSecondaryAction: onSecondaryAction,
    showCloseButton: showCloseButton,
    showDragHandle: showDragHandle,
    footer: footer,
    padding: padding,
    isDismissible: isDismissible,
    enableDrag: enableDrag,
    child: child,
  );
}
