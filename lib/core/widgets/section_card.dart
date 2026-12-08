import 'package:flutter/material.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../../app/theme/app_text_styles.dart';

/// A standard card container used to segment screens into logical sections.
///
/// Implements unified header formatting, optional leading/trailing widgets,
/// divider support, and bottom caption notes (e.g. disclaimers).
class SectionCard extends StatelessWidget {
  /// Creates a section card.
  const SectionCard({
    required this.title,
    required this.child,
    this.subtitle,
    this.leading,
    this.trailing,
    this.caption,
    this.padding = AppSpacing.cardPadding,
    this.headerPadding,
    this.divider = false,
    this.titleMaxLines = 1,
    this.backgroundColor,
    this.borderColor,
    this.margin,
    super.key,
  });

  /// Main title of the section (e.g. «Параметры выпечки», «Отчёт о прибылях и убытках»).
  final String title;

  /// Maximum number of lines for the section title.
  final int titleMaxLines;

  /// Content widget hosted within the section card.
  final Widget child;

  /// Optional subtitle placed beneath the title.
  final String? subtitle;

  /// Optional widget displayed to the left of the title (e.g. an icon).
  final Widget? leading;

  /// Optional widget placed in the header on the right (e.g. `ForecastBadge`, button, chip).
  final Widget? trailing;

  /// Optional caption note displayed at the bottom of the card.
  final String? caption;

  /// Internal padding for the body content.
  final EdgeInsetsGeometry padding;

  /// Custom padding for the header row.
  final EdgeInsetsGeometry? headerPadding;

  /// Whether to display a divider line between the header and the body content.
  final bool divider;

  /// Background color of the card (defaults to [AppColors.surface]).
  final Color? backgroundColor;

  /// Border color of the card (defaults to [AppColors.cardBorder]).
  final Color? borderColor;

  /// Outer margin around the card container.
  final EdgeInsetsGeometry? margin;

  @override
  Widget build(BuildContext context) {
    final effectiveBg = backgroundColor ?? AppColors.surface;
    final effectiveBorder = borderColor ?? AppColors.cardBorder;

    final header = Padding(
      padding: headerPadding ?? EdgeInsets.zero,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          if (leading != null) ...[
            leading!,
            const SizedBox(width: AppSpacing.sm),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  style: AppTextStyles.headlineMedium,
                  maxLines: titleMaxLines,
                  overflow: TextOverflow.ellipsis,
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle!,
                    style: AppTextStyles.titleSmall,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ],
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: AppSpacing.sm),
            trailing!,
          ],
        ],
      ),
    );

    return Container(
      margin: margin,
      decoration: BoxDecoration(
        color: effectiveBg,
        borderRadius: AppSpacing.borderRadiusLg,
        border: Border.all(color: effectiveBorder, width: 1.0),
      ),
      child: Padding(
        padding: padding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            header,
            if (divider) ...[
              const SizedBox(height: AppSpacing.sm),
              const Divider(
                color: AppColors.divider,
                height: 1.0,
                thickness: 1.0,
              ),
              const SizedBox(height: AppSpacing.md),
            ] else ...[
              const SizedBox(height: AppSpacing.md),
            ],
            child,
            if (caption != null) ...[
              const SizedBox(height: AppSpacing.md),
              Text(
                caption!,
                style: AppTextStyles.labelSmall.copyWith(
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
