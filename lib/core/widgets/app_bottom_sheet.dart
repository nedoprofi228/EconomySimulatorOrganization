import 'package:flutter/material.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../../app/theme/app_text_styles.dart';
import '../layout/breakpoints.dart';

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
    final desktop = isDesktopLayout(context);
    final maxHeight = mediaQuery.size.height * (desktop ? 0.86 : 0.9);
    final bottomInset = mediaQuery.viewInsets.bottom;

    return Container(
      constraints: BoxConstraints(maxHeight: maxHeight),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: desktop
            ? AppSpacing.borderRadiusLg
            : AppSpacing.bottomSheetRadius,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showDragHandle && !desktop) ...[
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
            padding: EdgeInsets.only(
              left: AppSpacing.lg,
              right: (desktop && !showCloseButton) ? 48 : AppSpacing.lg,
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

/// Адаптивное отображение модального окна операционного действия:
/// - `< 960px` — [showModalBottomSheet] на всю ширину снизу;
/// - `≥ 960px` — центрированный [Dialog] (`maxWidth: 560px`, скругление 16px, кнопка закрытия `×`).
Future<T?> showAdaptiveActionSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool isDismissible = true,
}) {
  if (isDesktopLayout(context)) {
    return showDialog<T>(
      context: context,
      barrierDismissible: isDismissible,
      builder: (dialogContext) => Dialog(
        key: const Key('adaptive_desktop_action_dialog'),
        backgroundColor: AppColors.surface,
        elevation: 4,
        clipBehavior: Clip.antiAlias,
        shape: const RoundedRectangleBorder(
          borderRadius: AppSpacing.borderRadiusLg,
          side: BorderSide(color: AppColors.cardBorder, width: 1),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560, maxHeight: 740),
          child: Stack(
            children: [
              builder(dialogContext),
              Positioned(
                top: 10,
                right: 10,
                child: IconButton(
                  key: const Key('adaptive_dialog_close_btn'),
                  tooltip: 'Закрыть (Esc)',
                  icon: const Icon(
                    Icons.close_rounded,
                    color: AppColors.textSecondary,
                  ),
                  onPressed: () => Navigator.of(dialogContext).maybePop(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    isDismissible: isDismissible,
    backgroundColor: Colors.transparent,
    builder: builder,
  );
}
