import 'package:flutter/material.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../../app/theme/app_text_styles.dart';

/// Standard top header for screens across the application.
///
/// Follows the general UI rule from `SCREENS.md`: «кнопка назад + заголовок +
/// подзаголовок (предприятие, дата или период)».
/// Can be used as a standalone widget in body or as [AppBar] via [PreferredSizeWidget].
class PageHeader extends StatelessWidget implements PreferredSizeWidget {
  /// Creates a page header.
  const PageHeader({
    required this.title,
    this.subtitle,
    this.subtitleMaxLines = 2,
    this.showBackButton = true,
    this.onBackPressed,
    this.trailing,
    this.actions,
    this.padding = const EdgeInsets.symmetric(
      horizontal: AppSpacing.lg,
      vertical: AppSpacing.sm,
    ),
    super.key,
  });

  /// Screen title (e.g. «Панель предприятия», «Отчёты», «Управление ценами»).
  final String title;

  /// Optional subtitle: enterprise name, date, or period
  /// (e.g. «Пекарня «Успех» · 15 апреля 2026»).
  final String? subtitle;

  /// Maximum lines for subtitle (defaults to 2).
  final int subtitleMaxLines;

  /// Whether to show the 44x44 square back button.
  final bool showBackButton;

  /// Custom callback when back button is pressed. If null, invokes `Navigator.maybePop()`.
  final VoidCallback? onBackPressed;

  /// Single trailing widget displayed on the right.
  final Widget? trailing;

  /// Multiple action widgets displayed on the right (alternative to [trailing]).
  final List<Widget>? actions;

  /// Outer padding for the header row.
  final EdgeInsetsGeometry padding;

  @override
  Size get preferredSize =>
      Size.fromHeight(subtitle != null && subtitleMaxLines > 1 ? 84.0 : 68.0);

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: padding,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            if (showBackButton) ...[
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: AppSpacing.borderRadiusMd,
                  border: Border.all(color: AppColors.cardBorder, width: 1.0),
                ),
                child: IconButton(
                  icon: const Icon(
                    Icons.arrow_back_rounded,
                    color: AppColors.textPrimary,
                    size: 20,
                  ),
                  tooltip: 'Назад',
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints.tightFor(
                    width: 44,
                    height: 44,
                  ),
                  onPressed:
                      onBackPressed ?? () => Navigator.of(context).maybePop(),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(
                      title,
                      style: AppTextStyles.displayMedium,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Flexible(
                      child: Text(
                        subtitle!,
                        style: AppTextStyles.titleSmall,
                        maxLines: subtitleMaxLines,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (trailing != null) ...[
              const SizedBox(width: AppSpacing.sm),
              trailing!,
            ],
            if (actions != null && actions!.isNotEmpty) ...[
              const SizedBox(width: AppSpacing.sm),
              Row(mainAxisSize: MainAxisSize.min, children: actions!),
            ],
          ],
        ),
      ),
    );
  }
}
