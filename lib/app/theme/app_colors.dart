import 'package:flutter/material.dart';

/// Application color palette as defined in docs/source/TZ_Economic_Lab.md §2
/// and UI mockups.
abstract final class AppColors {
  // Brand & Primary
  static const Color primary = Color(0xFF12863B);
  static const Color primaryDark = Color(0xFF075B2C);
  static const Color primaryLight = Color(0xFFE7F7EA);
  static const Color primarySurface = Color(0xFFF2F9F4);

  // Backgrounds & Surfaces
  static const Color background = Color(0xFFF7F9F8);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceSubtle = Color(0xFFF2F5F3);
  static const Color surfaceMuted = Color(0xFFEAEFEA);

  // Borders & Dividers
  static const Color cardBorder = Color(0xFFE2E8E4);
  static const Color borderSubtle = Color(0xFFEEF2EF);
  static const Color divider = Color(0xFFEAEFEA);

  // Text & Content
  static const Color textPrimary = Color(0xFF17212B);
  static const Color textSecondary = Color(0xFF5A6B78);
  static const Color textMuted = Color(0xFF8C9BA5);
  static const Color textOnPrimary = Color(0xFFFFFFFF);
  static const Color textOnPrimaryContainer = Color(0xFF075B2C);

  // Status: Warning (Янтарный — предупреждения, средний риск)
  static const Color warning = Color(0xFFD97706);
  static const Color warningDark = Color(0xFF92400E);
  static const Color warningLight = Color(0xFFFFF3DC);

  // Status: Danger / Error (Красный — кризис, просрочка, критический риск)
  static const Color danger = Color(0xFFDC2626);
  static const Color dangerDark = Color(0xFF991B1B);
  static const Color dangerLight = Color(0xFFFEECEC);

  // Status: Info (Синий — подсказки, нейтральная инфографика)
  static const Color info = Color(0xFF0284C7);
  static const Color infoDark = Color(0xFF0369A1);
  static const Color infoLight = Color(0xFFE0F2FE);

  // Scenarios for Charts (mockup 10_scenario_analysis)
  static const Color scenarioBase = Color(0xFF12863B);
  static const Color scenarioOptimistic = Color(0xFF0284C7);
  static const Color scenarioPessimistic = Color(0xFFDC2626);
  static const Color scenarioCustom = Color(0xFF7C3AED);

  // Event Category Colors & Gradients
  static const Color eventSupplyStart = Color(0xFFD97706);
  static const Color eventSupplyEnd = Color(0xFFB45309);
  static const Color eventEquipmentStart = Color(0xFFDC2626);
  static const Color eventEquipmentEnd = Color(0xFF991B1B);
  static const Color eventStaffStart = Color(0xFF0284C7);
  static const Color eventStaffEnd = Color(0xFF0369A1);
  static const Color eventFinanceStart = Color(0xFF4F46E5);
  static const Color eventFinanceEnd = Color(0xFF3730A3);

  // Overlays
  static const Color scrim = Color(0x6617212B);
  static const Color dragHandle = Color(0xFFC2CFC7);
}
