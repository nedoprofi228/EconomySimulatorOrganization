import 'package:economic_lab/app/theme/app_colors.dart';
import 'package:economic_lab/app/theme/app_spacing.dart';
import 'package:economic_lab/app/theme/app_text_styles.dart';
import 'package:economic_lab/app/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AppColors', () {
    test('brand and background colors match design specifications', () {
      expect(AppColors.primary, equals(const Color(0xFF12863B)));
      expect(AppColors.primaryDark, equals(const Color(0xFF075B2C)));
      expect(AppColors.primaryLight, equals(const Color(0xFFE7F7EA)));
      expect(AppColors.background, equals(const Color(0xFFF7F9F8)));
      expect(AppColors.surface, equals(const Color(0xFFFFFFFF)));
      expect(AppColors.textPrimary, equals(const Color(0xFF17212B)));
    });

    test('semantic status colors match design specifications', () {
      expect(AppColors.warning, equals(const Color(0xFFD97706)));
      expect(AppColors.warningDark, equals(const Color(0xFF92400E)));
      expect(AppColors.warningLight, equals(const Color(0xFFFFF3DC)));

      expect(AppColors.danger, equals(const Color(0xFFDC2626)));
      expect(AppColors.dangerDark, equals(const Color(0xFF991B1B)));
      expect(AppColors.dangerLight, equals(const Color(0xFFFEECEC)));

      expect(AppColors.info, equals(const Color(0xFF0284C7)));
      expect(AppColors.infoDark, equals(const Color(0xFF0369A1)));
      expect(AppColors.infoLight, equals(const Color(0xFFE0F2FE)));
    });

    test('chart scenario colors match design specifications', () {
      expect(AppColors.scenarioBase, equals(const Color(0xFF12863B)));
      expect(AppColors.scenarioOptimistic, equals(const Color(0xFF0284C7)));
      expect(AppColors.scenarioPessimistic, equals(const Color(0xFFDC2626)));
      expect(AppColors.scenarioCustom, equals(const Color(0xFF7C3AED)));
    });
  });

  group('AppSpacing', () {
    test('radii scale is consistent', () {
      expect(AppSpacing.radiusXs, equals(4.0));
      expect(AppSpacing.radiusSm, equals(8.0));
      expect(AppSpacing.radiusMd, equals(12.0));
      expect(AppSpacing.radiusLg, equals(16.0));
      expect(AppSpacing.radiusXl, equals(20.0));
      expect(AppSpacing.radiusXxl, equals(24.0));
      expect(AppSpacing.radiusPill, equals(100.0));
    });

    test('spacing dimensions are consistent', () {
      expect(AppSpacing.xs, equals(4.0));
      expect(AppSpacing.sm, equals(8.0));
      expect(AppSpacing.md, equals(12.0));
      expect(AppSpacing.lg, equals(16.0));
      expect(AppSpacing.xl, equals(20.0));
      expect(AppSpacing.xxl, equals(24.0));
      expect(AppSpacing.xxxl, equals(32.0));
    });
  });

  group('AppTextStyles', () {
    test('metric and display typography are defined with correct weights', () {
      expect(AppTextStyles.displayLarge.fontSize, equals(28));
      expect(AppTextStyles.displayLarge.fontWeight, equals(FontWeight.w700));

      expect(AppTextStyles.metricLarge.fontSize, equals(22));
      expect(AppTextStyles.metricLarge.fontWeight, equals(FontWeight.w700));

      expect(AppTextStyles.metricMedium.fontSize, equals(18));
      expect(AppTextStyles.metricMedium.fontWeight, equals(FontWeight.w700));

      expect(AppTextStyles.metricSmall.fontSize, equals(15));
      expect(AppTextStyles.metricSmall.fontWeight, equals(FontWeight.w600));

      expect(AppTextStyles.badge.fontSize, equals(12));
      expect(AppTextStyles.badge.fontWeight, equals(FontWeight.w600));
    });
  });

  group('AppTheme', () {
    test('lightTheme initializes Material 3 with required color scheme', () {
      final theme = AppTheme.lightTheme;
      expect(theme.useMaterial3, isTrue);
      expect(theme.brightness, equals(Brightness.light));
      expect(theme.scaffoldBackgroundColor, equals(AppColors.background));

      final scheme = theme.colorScheme;
      expect(scheme.primary, equals(AppColors.primary));
      expect(scheme.primaryContainer, equals(AppColors.primaryLight));
      expect(scheme.onPrimaryContainer, equals(AppColors.primaryDark));
      expect(scheme.error, equals(AppColors.danger));
      expect(scheme.surface, equals(AppColors.surface));
    });

    test('cardTheme has flat elevation and 1px border with radius 16', () {
      final cardTheme = AppTheme.lightTheme.cardTheme;
      expect(cardTheme.elevation, equals(0));
      expect(cardTheme.color, equals(AppColors.surface));

      final shape = cardTheme.shape as RoundedRectangleBorder?;
      expect(shape, isNotNull);
      expect(shape!.borderRadius, equals(AppSpacing.borderRadiusLg));
      expect(shape.side.color, equals(AppColors.cardBorder));
      expect(shape.side.width, equals(1.0));
    });

    test('appBarTheme has zero elevation and scaffold matching background', () {
      final appBarTheme = AppTheme.lightTheme.appBarTheme;
      expect(appBarTheme.elevation, equals(0));
      expect(appBarTheme.scrolledUnderElevation, equals(0));
      expect(appBarTheme.backgroundColor, equals(AppColors.background));
      expect(appBarTheme.centerTitle, isFalse);
    });

    test('navigationBarTheme has light green indicator and white surface', () {
      final navTheme = AppTheme.lightTheme.navigationBarTheme;
      expect(navTheme.backgroundColor, equals(AppColors.surface));
      expect(navTheme.indicatorColor, equals(AppColors.primaryLight));
      expect(navTheme.surfaceTintColor, equals(Colors.transparent));
    });
  });
}
