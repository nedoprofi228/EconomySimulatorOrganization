import '../money.dart';
import '../settings/sim_settings.dart';
import 'decision.dart';

/// Применяет управленческие решения к сущностям симуляции (ARCHITECTURE.md §3).
class DecisionApplier {
  const DecisionApplier();

  /// Применяет [ChangeSetting] к объекту настроек [SimSettings].
  SimSettings applySettingChange(SimSettings settings, ChangeSetting change) {
    final path = change.path;
    final value = change.value;

    switch (path) {
      // Время
      case 'time.dayDurationSeconds':
        return settings.copyWith(
          time: settings.time.copyWith(
            dayDurationSeconds: (value as num).toInt(),
          ),
        );
      case 'time.pauseOnEvents':
        return settings.copyWith(
          time: settings.time.copyWith(pauseOnEvents: value as bool),
        );
      case 'time.pauseOnCashGap':
        return settings.copyWith(
          time: settings.time.copyWith(pauseOnCashGap: value as bool),
        );
      case 'time.pauseOnOverdue':
        return settings.copyWith(
          time: settings.time.copyWith(pauseOnOverdue: value as bool),
        );
      case 'time.restoreSpeedAfterDecision':
        return settings.copyWith(
          time: settings.time.copyWith(
            restoreSpeedAfterDecision: value as bool,
          ),
        );

      // Симуляция
      case 'simulation.seed':
        return settings.copyWith(
          simulation: settings.simulation.copyWith(
            seed: (value as num?)?.toInt(),
          ),
        );
      case 'simulation.demandNoise':
        return settings.copyWith(
          simulation: settings.simulation.copyWith(
            demandNoise: (value as num).toDouble(),
          ),
        );
      case 'simulation.eventFrequency':
        return settings.copyWith(
          simulation: settings.simulation.copyWith(
            eventFrequency: (value as num).toDouble(),
          ),
        );
      case 'simulation.purchaseInflationYearly':
        return settings.copyWith(
          simulation: settings.simulation.copyWith(
            purchaseInflationYearly: (value as num).toDouble(),
          ),
        );

      // Валюта
      case 'currency.symbol':
        return settings.copyWith(
          currency: settings.currency.copyWith(symbol: value as String),
        );

      // Налоги
      case 'tax.isVatEnabled':
        return settings.copyWith(
          tax: settings.tax.copyWith(isVatEnabled: value as bool),
        );
      case 'tax.vatRateReducedBp':
        return settings.copyWith(
          tax: settings.tax.copyWith(vatRateReducedBp: (value as num).toInt()),
        );
      case 'tax.vatRateStandardBp':
        return settings.copyWith(
          tax: settings.tax.copyWith(vatRateStandardBp: (value as num).toInt()),
        );
      case 'tax.vatPaymentDay':
        return settings.copyWith(
          tax: settings.tax.copyWith(vatPaymentDay: (value as num).toInt()),
        );
      case 'tax.vatPeriodQuarter':
        return settings.copyWith(
          tax: settings.tax.copyWith(vatPeriodQuarter: value as bool),
        );
      case 'tax.incomeTaxRateBp':
        return settings.copyWith(
          tax: settings.tax.copyWith(incomeTaxRateBp: (value as num).toInt()),
        );
      case 'tax.incomeTaxHighRateBp':
        return settings.copyWith(
          tax: settings.tax.copyWith(
            incomeTaxHighRateBp: (value as num).toInt(),
          ),
        );
      case 'tax.incomeTaxHighThreshold':
        final threshold = value is Money
            ? value
            : Money((value as num).toInt());
        return settings.copyWith(
          tax: settings.tax.copyWith(incomeTaxHighThreshold: threshold),
        );
      case 'tax.lossCarryforward':
        return settings.copyWith(
          tax: settings.tax.copyWith(lossCarryforward: value as bool),
        );
      case 'tax.taxSystem':
        return settings.copyWith(
          tax: settings.tax.copyWith(taxSystem: value as String),
        );

      // Зарплата и ФОТ
      case 'payroll.advanceDay':
        return settings.copyWith(
          payroll: settings.payroll.copyWith(
            advanceDay: (value as num).toInt(),
          ),
        );
      case 'payroll.advanceShare':
        return settings.copyWith(
          payroll: settings.payroll.copyWith(
            advanceShare: (value as num).toDouble(),
          ),
        );
      case 'payroll.settlementDay':
        return settings.copyWith(
          payroll: settings.payroll.copyWith(
            settlementDay: (value as num).toInt(),
          ),
        );
      case 'payroll.nightShiftBonus':
        return settings.copyWith(
          payroll: settings.payroll.copyWith(
            nightShiftBonus: (value as num).toDouble(),
          ),
        );
      case 'payroll.holidayMultiplier':
        return settings.copyWith(
          payroll: settings.payroll.copyWith(
            holidayMultiplier: (value as num).toDouble(),
          ),
        );
      case 'payroll.minSalary':
        final minSal = value is Money ? value : Money((value as num).toInt());
        return settings.copyWith(
          payroll: settings.payroll.copyWith(minSalary: minSal),
        );
      case 'payroll.fsznEmployerPensionBp':
        return settings.copyWith(
          payroll: settings.payroll.copyWith(
            fsznEmployerPensionBp: (value as num).toInt(),
          ),
        );
      case 'payroll.fsznEmployerSocialBp':
        return settings.copyWith(
          payroll: settings.payroll.copyWith(
            fsznEmployerSocialBp: (value as num).toInt(),
          ),
        );
      case 'payroll.fsznEmployeeBp':
        return settings.copyWith(
          payroll: settings.payroll.copyWith(
            fsznEmployeeBp: (value as num).toInt(),
          ),
        );
      case 'payroll.belgosstrakhBp':
        return settings.copyWith(
          payroll: settings.payroll.copyWith(
            belgosstrakhBp: (value as num).toInt(),
          ),
        );
      case 'payroll.pitRateBaseBp':
        return settings.copyWith(
          payroll: settings.payroll.copyWith(
            pitRateBaseBp: (value as num).toInt(),
          ),
        );
      case 'payroll.pitRateMidBp':
        return settings.copyWith(
          payroll: settings.payroll.copyWith(
            pitRateMidBp: (value as num).toInt(),
          ),
        );
      case 'payroll.pitRateHighBp':
        return settings.copyWith(
          payroll: settings.payroll.copyWith(
            pitRateHighBp: (value as num).toInt(),
          ),
        );
      case 'payroll.standardDeductionEnabled':
        return settings.copyWith(
          payroll: settings.payroll.copyWith(
            standardDeductionEnabled: value as bool,
          ),
        );

      // Амортизация
      case 'depreciation.fixedAssetThreshold':
        final thresh = value is Money ? value : Money((value as num).toInt());
        return settings.copyWith(
          depreciation: settings.depreciation.copyWith(
            fixedAssetThreshold: thresh,
          ),
        );
      case 'depreciation.defaultMethod':
        return settings.copyWith(
          depreciation: settings.depreciation.copyWith(
            defaultMethod: value as String,
          ),
        );
      case 'depreciation.acceleratedCoefficient':
        return settings.copyWith(
          depreciation: settings.depreciation.copyWith(
            acceleratedCoefficient: (value as num).toDouble(),
          ),
        );

      // Учёт
      case 'accounting.inventoryValuation':
        return settings.copyWith(
          accounting: settings.accounting.copyWith(
            inventoryValuation: value as String,
          ),
        );
      case 'accounting.costingMethod':
        return settings.copyWith(
          accounting: settings.accounting.copyWith(
            costingMethod: value as String,
          ),
        );

      // Финансы
      case 'finance.refinancingRate':
        return settings.copyWith(
          finance: settings.finance.copyWith(
            refinancingRate: (value as num).toDouble(),
          ),
        );
      case 'finance.overdraftLimit':
        final limit = value is Money ? value : Money((value as num).toInt());
        return settings.copyWith(
          finance: settings.finance.copyWith(overdraftLimit: limit),
        );
      case 'finance.overdraftRate':
        return settings.copyWith(
          finance: settings.finance.copyWith(
            overdraftRate: (value as num).toDouble(),
          ),
        );

      // Кризис
      case 'crisis.daysOverdueBeforeCrash':
        return settings.copyWith(
          crisis: settings.crisis.copyWith(
            daysOverdueBeforeCrash: (value as num).toInt(),
          ),
        );
      case 'crisis.overdueThresholdAmount':
        final amount = value is Money ? value : Money((value as num).toInt());
        return settings.copyWith(
          crisis: settings.crisis.copyWith(overdueThresholdAmount: amount),
        );
      case 'crisis.penaltyDailyRateFraction':
        return settings.copyWith(
          crisis: settings.crisis.copyWith(
            penaltyDailyRateFraction: (value as num).toDouble(),
          ),
        );

      default:
        // Неизвестный путь игнорируем или бросаем исключение
        return settings;
    }
  }
}
