import 'package:flutter/material.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/format/money_format.dart';
import '../../../engine/forecast.dart';
import '../../../engine/money.dart';

/// Тип сценария анализа (макет 10_scenario_analysis).
enum ScenarioType {
  baseline,
  optimistic,
  pessimistic,
  custom;

  String get label {
    switch (this) {
      case ScenarioType.baseline:
        return 'Базовый';
      case ScenarioType.optimistic:
        return 'Оптимистичный';
      case ScenarioType.pessimistic:
        return 'Пессимистичный';
      case ScenarioType.custom:
        return 'Свой';
    }
  }

  Color get color {
    switch (this) {
      case ScenarioType.baseline:
        return AppColors.scenarioBase;
      case ScenarioType.optimistic:
        return AppColors.scenarioOptimistic;
      case ScenarioType.pessimistic:
        return AppColors.scenarioPessimistic;
      case ScenarioType.custom:
        return AppColors.scenarioCustom;
    }
  }
}

/// Определение сценария моделирования (T45).
class ScenarioDefinition {
  final ScenarioType type;
  final String name;
  final ScenarioModifiers modifiers;
  final List<String> tags;

  const ScenarioDefinition({
    required this.type,
    required this.name,
    required this.modifiers,
    required this.tags,
  });

  /// Базовый сценарий (текущие условия).
  static const ScenarioDefinition baseline = ScenarioDefinition(
    type: ScenarioType.baseline,
    name: 'Базовый',
    modifiers: ScenarioModifiers(),
    tags: ['Текущие условия'],
  );

  /// Оптимистичный сценарий: спрос +15%, стоимость сырья −5%.
  static const ScenarioDefinition optimistic = ScenarioDefinition(
    type: ScenarioType.optimistic,
    name: 'Оптимистичный',
    modifiers: ScenarioModifiers(
      demandChange: 0.15,
      rawMaterialPriceChange: -0.05,
    ),
    tags: ['Спрос +15%', 'Сырьё −5%'],
  );

  /// Пессимистичный сценарий: спрос −15%, стоимость сырья +10% (макет 10).
  static const ScenarioDefinition pessimistic = ScenarioDefinition(
    type: ScenarioType.pessimistic,
    name: 'Пессимистичный',
    modifiers: ScenarioModifiers(
      demandChange: -0.15,
      rawMaterialPriceChange: 0.10,
    ),
    tags: ['Спрос −15%', 'Сырьё +10%'],
  );

  /// Учебный кейс 1 (E06): Зарплаты +15% без роста выработки.
  static const ScenarioDefinition eduPayrollPlus15 = ScenarioDefinition(
    type: ScenarioType.custom,
    name: 'Зарплаты +15% без роста выработки',
    modifiers: ScenarioModifiers(payrollChange: 0.15),
    tags: ['ФОТ +15%'],
  );

  /// Учебный кейс 2 (E06): Отсрочка поставщиков ×0,5.
  static const ScenarioDefinition eduSupplierDeferralHalf = ScenarioDefinition(
    type: ScenarioType.custom,
    name: 'Отсрочка поставщиков ×0,5',
    modifiers: ScenarioModifiers(supplierDeferralMultiplier: 0.5),
    tags: ['Отсрочка ×0,5'],
  );

  /// Учебный кейс 3 (E06): Кредит 28 000 Br на 2-ю печь при неизменном спросе.
  static const ScenarioDefinition eduExtraOvenLoan = ScenarioDefinition(
    type: ScenarioType.custom,
    name: 'Кредит 28 000 Br на 2-ю печь',
    modifiers: ScenarioModifiers(extraEquipmentLoanAmount: Money(2800000)),
    tags: ['Кредит +28 000 Br'],
  );

  /// Список 3 учебных кейсов E06 для быстрого выбора в CustomScenarioSheet.
  static const List<ScenarioDefinition> educationalPresets = [
    eduPayrollPlus15,
    eduSupplierDeferralHalf,
    eduExtraOvenLoan,
  ];

  /// Создаёт определение пользовательского сценария на основе модификаторов.
  factory ScenarioDefinition.custom(ScenarioModifiers modifiers) {
    final tags = <String>[];
    if (modifiers.demandChange != 0.0) {
      final sign = modifiers.demandChange > 0 ? '+' : '';
      tags.add('Спрос $sign${(modifiers.demandChange * 100).round()}%');
    }
    if (modifiers.rawMaterialPriceChange != 0.0) {
      final sign = modifiers.rawMaterialPriceChange > 0 ? '+' : '';
      tags.add(
        'Сырьё $sign${(modifiers.rawMaterialPriceChange * 100).round()}%',
      );
    }
    if (modifiers.retailPriceChange != 0.0) {
      final sign = modifiers.retailPriceChange > 0 ? '+' : '';
      tags.add('Цены $sign${(modifiers.retailPriceChange * 100).round()}%');
    }
    if (modifiers.fixedCostsChange != 0.0) {
      final sign = modifiers.fixedCostsChange > 0 ? '+' : '';
      tags.add(
        'Пост. расходы $sign${(modifiers.fixedCostsChange * 100).round()}%',
      );
    }
    if (modifiers.payrollChange != 0.0) {
      final sign = modifiers.payrollChange > 0 ? '+' : '';
      tags.add('ФОТ $sign${(modifiers.payrollChange * 100).round()}%');
    }
    if (modifiers.supplierDeferralMultiplier != 1.0) {
      tags.add(
        'Отсрочка ×${modifiers.supplierDeferralMultiplier.toStringAsFixed(1).replaceAll('.', ',')}',
      );
    }
    if (modifiers.extraEquipmentLoanAmount > Money.zero) {
      final formatted = formatMoney(
        modifiers.extraEquipmentLoanAmount,
        showKopecks: false,
      ).replaceAll('\u00A0', ' ');
      tags.add('Кредит +$formatted');
    }
    if (tags.isEmpty) {
      tags.add('Без изменений');
    }

    return ScenarioDefinition(
      type: ScenarioType.custom,
      name: 'Свой',
      modifiers: modifiers,
      tags: tags,
    );
  }
}

/// Данные строки таблицы сравнения сценариев (макет 10).
class ScenarioRowData {
  final ScenarioType type;
  final String name;
  final Money revenueNet;
  final Money netProfit;
  final double returnOnSales;
  final Money endingCash;
  final Money minCash;

  const ScenarioRowData({
    required this.type,
    required this.name,
    required this.revenueNet,
    required this.netProfit,
    required this.returnOnSales,
    required this.endingCash,
    required this.minCash,
  });

  factory ScenarioRowData.fromReport({
    required ScenarioType type,
    required String name,
    required ForecastReport report,
  }) {
    return ScenarioRowData(
      type: type,
      name: name,
      revenueNet: report.totalRevenueNet,
      netProfit: report.totalNetProfit,
      returnOnSales: report.returnOnSales,
      endingCash: report.endCash,
      minCash: report.minCash,
    );
  }
}
