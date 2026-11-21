import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'router.dart';
import 'theme/app_colors.dart';
import 'theme/app_spacing.dart';
import 'theme/app_text_styles.dart';

/// Reusable placeholder screen for routes defined in docs/SCREENS.md.
class StubScreen extends StatelessWidget {
  const StubScreen({
    required this.title,
    required this.subtitle,
    required this.screenId,
    this.isOverlay = false,
    this.actions = const <Widget>[],
    super.key,
  });

  final String title;
  final String subtitle;
  final String screenId;
  final bool isOverlay;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final canPop = Navigator.of(context).canPop();

    return PopScope(
      canPop: canPop,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          context.go(AppRoutePaths.home);
        }
      },
      child: Scaffold(
        appBar: AppBar(
          leading: (canPop || isOverlay)
              ? IconButton(
                  icon: Icon(isOverlay ? Icons.close : Icons.arrow_back),
                  tooltip: isOverlay ? 'Закрыть' : 'Назад',
                  onPressed: () {
                    if (Navigator.of(context).canPop()) {
                      Navigator.of(context).pop();
                    } else {
                      context.go(AppRoutePaths.home);
                    }
                  },
                )
              : null,
          title: Text(title, style: AppTextStyles.titleLarge),
          actions: actions,
        ),
        body: SafeArea(
          child: ListView(
            padding: AppSpacing.screenPadding,
            children: [
              Card(
                child: Padding(
                  padding: AppSpacing.cardPadding,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.sm,
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.sm,
                              vertical: AppSpacing.xs,
                            ),
                            decoration: const BoxDecoration(
                              color: AppColors.primaryLight,
                              borderRadius: AppSpacing.borderRadiusSm,
                            ),
                            child: Text(
                              screenId,
                              style: AppTextStyles.labelSmall.copyWith(
                                color: AppColors.primaryDark,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.sm,
                              vertical: AppSpacing.xs,
                            ),
                            decoration: BoxDecoration(
                              color: isOverlay
                                  ? AppColors.warningLight
                                  : AppColors.surfaceSubtle,
                              borderRadius: AppSpacing.borderRadiusSm,
                            ),
                            child: Text(
                              isOverlay
                                  ? 'Полноэкранный оверлей'
                                  : 'Экран-заглушка',
                              style: AppTextStyles.labelSmall.copyWith(
                                color: isOverlay
                                    ? AppColors.warningDark
                                    : AppColors.textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Text(title, style: AppTextStyles.headlineMedium),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        subtitle,
                        style: AppTextStyles.bodyMedium.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
