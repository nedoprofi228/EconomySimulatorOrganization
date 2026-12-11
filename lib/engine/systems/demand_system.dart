import 'dart:math' as math;

import '../formulas/pricing.dart';
import '../model/enterprise.dart';
import '../rng.dart';
import '../settings/realism_settings.dart';
import 'base_system.dart';

/// Подсистема 5: Спрос (F196: расчет суточного спроса по каждому продукту).
class DemandSystem implements SimulationSubsystem {
  const DemandSystem();

  @override
  String get name => 'Demand';

  @override
  void step(Enterprise enterprise, int dayIndex, int seed) {
    final realism = enterprise.settings.realism;

    // Снимаем вчерашние данные по якорному товару ДО очистки dailyDemand (§3.3)
    final anchorId = enterprise.preset.anchorProductId;
    final yesterdayAnchorDemand = anchorId != null
        ? (enterprise.dailyDemand[anchorId] ?? 0)
        : 0;
    final yesterdayAnchorUnmet = anchorId != null
        ? (enterprise.dailyUnmetDemand[anchorId] ?? 0)
        : 0;
    final hasAnchorBatonPenalty =
        anchorId != null &&
        realism.reputationMemory &&
        yesterdayAnchorDemand > 0 &&
        (yesterdayAnchorUnmet / yesterdayAnchorDemand) > 0.30;

    enterprise.dailyDemand.clear();

    final date = enterprise.currentDate;
    final dowCoeff = dayOfWeekDemandCoeff(date.dayOfWeek);
    final seasonCoeff =
        enterprise.preset.customSeasonality?[date.month] ??
        seasonDemandCoeff(date.month);
    final holidayCoeff = holidayDemandCoeff(date.isPreHoliday);
    final repCoeff = enterprise.reputationCoeff;

    // Механика 1: холодный старт спроса (§3.2)
    var rampCoeff = 1.0;
    if (realism.coldStartRampUp) {
      final baseRamp = realism.difficulty == SimDifficulty.hard ? 0.55 : 0.62;
      final rampDays = _computeRampUpDays(enterprise);
      final progress = (dayIndex / rampDays).clamp(0.0, 1.0);
      rampCoeff = math.min(1.0, baseRamp + (1.0 - baseRamp) * progress);
    }

    // Механика 5: погода дня и каннибализация вечерней уценкой (§3.6)
    var weatherCoeff = 1.0;
    if (realism.weatherAndEveningDiscount) {
      final weatherRng = Rng.forDay(seed, dayIndex, 'weather');
      final roll = weatherRng.nextDouble();
      if (roll < 0.75) {
        enterprise.weatherToday = WeatherType.normal;
        weatherCoeff = 1.0;
      } else if (roll < 0.90) {
        enterprise.weatherToday = WeatherType.bad;
        weatherCoeff = 0.84;
      } else {
        enterprise.weatherToday = WeatherType.good;
        weatherCoeff = 1.10;
      }
    } else {
      enterprise.weatherToday = WeatherType.normal;
    }

    final cannibalizationCoeff =
        (realism.weatherAndEveningDiscount &&
            enterprise.eveningDiscountPercent >= 0.30)
        ? (1.0 - (enterprise.eveningDiscountPercent - 0.20) * 0.5)
        : 1.0;

    // ГПСЧ для шума спроса: поток 'demand' (§7, ARCHITECTURE.md §5)
    final rng = Rng.forDay(seed, dayIndex, 'demand');
    final noiseLevel = enterprise.settings.simulation.demandNoise;

    for (final product in enterprise.preset.products) {
      final price =
          enterprise.retailPrices[product.id] ?? product.retailPriceWithVat;

      // Калибруем кривую спроса по опорной точке пресета с учётом модификаторов эластичности
      final elasticityMult =
          (enterprise.elasticityMultipliers[product.id] ??
          enterprise.elasticityMultipliers['all'] ??
          1.0);
      final effectiveElasticity = product.priceElasticity * elasticityMult;

      final curveResult = LinearDemandCurve.fromReferencePoint(
        q0: product.baseDemandDaily,
        p0: product.retailPriceWithVat,
        elasticity: effectiveElasticity,
      );

      final curve = curveResult.valueOrThrow;

      // Шум: равномерный в диапазоне [-noiseLevel, noiseLevel]
      final noise = noiseLevel > 0.0
          ? rng.uniform(-noiseLevel, noiseLevel)
          : 0.0;

      final demand = calculateDailyDemand(
        demandCurve: curve,
        price: price,
        dayOfWeekCoeff: dowCoeff,
        seasonCoeff: seasonCoeff,
        holidayCoeff: holidayCoeff,
        reputationCoeff: repCoeff,
        noise: noise,
      );

      final anchorCoeff = (hasAnchorBatonPenalty && product.id != anchorId)
          ? 0.90
          : 1.0;

      final mult =
          (enterprise.demandMultipliers['all'] ?? 1.0) *
          (enterprise.demandMultipliers[product.id] ?? 1.0) *
          enterprise.expansionDemandMultiplier *
          rampCoeff *
          weatherCoeff *
          cannibalizationCoeff *
          anchorCoeff;
      final finalDemand = mult == 1.0 ? demand : (demand * mult).round();

      enterprise.dailyDemand[product.id] = finalDemand > 0 ? finalDemand : 0;
    }
  }

  double _computeRampUpDays(Enterprise enterprise) {
    var marketingKopecks = 0;
    for (final exp in enterprise.preset.fixedExpenses) {
      if (exp.name.toLowerCase().contains('маркетинг')) {
        marketingKopecks += exp.amountGross.kopecks;
      }
    }
    for (final exp in enterprise.extraRecurringExpenses) {
      final cat = exp.category.toLowerCase();
      if (cat.contains('маркетинг') || cat.contains('marketing')) {
        marketingKopecks += exp.amountPerMonth.kopecks;
      }
    }
    final mktMult = enterprise.tariffMultipliers['marketing'] ?? 1.0;
    final effectiveMarketing = (marketingKopecks * mktMult).round();
    const baseMarketingKopecks = 30000; // 300 Br/мес
    if (effectiveMarketing <= baseMarketingKopecks) {
      return 75.0;
    }
    return (75.0 * (baseMarketingKopecks / effectiveMarketing)).clamp(
      45.0,
      75.0,
    );
  }
}
