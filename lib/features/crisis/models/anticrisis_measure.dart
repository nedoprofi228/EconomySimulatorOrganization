import 'package:flutter/material.dart';

import '../../../app/theme/app_colors.dart';
import '../../../engine/calendar.dart';
import '../../../engine/crisis/anticrisis_applier.dart';
import '../../../engine/model/enterprise.dart';
import '../../../engine/money.dart';

/// Описание одной доступной антикризисной меры (макет N16_anticrisis_measures).
class AnticrisisMeasure {
  final String id;
  final String title;
  final String description;
  final Money cashImpact30Days;
  final String riskLabel;
  final Color riskColor;
  final Money profitImpactPerMonth;
  final bool isAvailable;

  const AnticrisisMeasure({
    required this.id,
    required this.title,
    required this.description,
    required this.cashImpact30Days,
    required this.riskLabel,
    this.riskColor = AppColors.warning,
    required this.profitImpactPerMonth,
    this.isAvailable = true,
  });

  /// Все 6 стандартных мер из макета N16_anticrisis_measures (статический fallback).
  static const List<AnticrisisMeasure> all = [
    AnticrisisMeasure(
      id: 'overdraft',
      title: 'Овердрафт 10 000 Br',
      description: '16% годовых · проценты ≈ 133 Br/мес.',
      cashImpact30Days: Money(1000000),
      riskLabel: 'Средний риск',
      riskColor: AppColors.warning,
      profitImpactPerMonth: Money(-13300),
    ),
    AnticrisisMeasure(
      id: 'supplier_deferral',
      title: 'Отсрочка оплаты муки',
      description: 'На 14 дней · доплата не задана',
      cashImpact30Days: Money(140000),
      riskLabel: 'Средний риск',
      riskColor: AppColors.warning,
      profitImpactPerMonth: Money.zero,
    ),
    AnticrisisMeasure(
      id: 'reduce_plan',
      title: 'Сократить план на 10%',
      description: 'Ниже выпуск · прямой платёж 0 Br',
      cashImpact30Days: Money(42000),
      riskLabel: 'Средний риск',
      riskColor: AppColors.warning,
      profitImpactPerMonth: Money(-15000),
    ),
    AnticrisisMeasure(
      id: 'clearance_sale',
      title: 'Распродажа остатков',
      description: 'Скидка 30% на остатки',
      cashImpact30Days: Money(18000),
      riskLabel: 'Низкий риск',
      riskColor: AppColors.primary,
      profitImpactPerMonth: Money(18000),
    ),
    AnticrisisMeasure(
      id: 'sell_equipment',
      title: 'Продать расстоечный шкаф',
      description: 'Остаточная стоимость 5 717 Br',
      cashImpact30Days: Money(500000),
      riskLabel: 'Мощность −50%',
      riskColor: AppColors.danger,
      profitImpactPerMonth: Money.zero,
    ),
    AnticrisisMeasure(
      id: 'cut_cleaner',
      title: 'Сократить уборщика',
      description: 'Пособие 600 Br · экономия 808 Br/мес.',
      cashImpact30Days: Money(20800),
      riskLabel: 'Низкий риск',
      riskColor: AppColors.primary,
      profitImpactPerMonth: Money(20800),
    ),
  ];

  /// Создаёт список мер с динамическим расчётом доступности и эффектов из движка.
  static List<AnticrisisMeasure> forEnterprise(Enterprise enterprise) {
    final infos = AnticrisisApplier.getAvailableMeasures(enterprise);
    return infos.map((info) {
      Color color;
      switch (info.riskLabel) {
        case 'Низкий риск':
          color = AppColors.primary;
        case 'Мощность −50%':
          color = AppColors.danger;
        default:
          color = AppColors.warning;
      }
      return AnticrisisMeasure(
        id: info.id,
        title: info.title,
        description: info.description,
        cashImpact30Days: info.cashImpact30Days,
        riskLabel: info.riskLabel,
        riskColor: color,
        profitImpactPerMonth: info.profitImpactPerMonth,
        isAvailable: info.isAvailable,
      );
    }).toList();
  }

  /// Делегирует применение мер в движковый [AnticrisisApplier] (без прямой бухгалтерии в UI!).
  static void applyMeasures(
    Enterprise enterprise,
    List<String> measureIds, [
    DateTime? date,
  ]) {
    AnticrisisApplier.applyMeasures(
      enterprise: enterprise,
      measureIds: measureIds,
      date: date != null ? SimDate(date.year, date.month, date.day) : null,
    );
  }
}
