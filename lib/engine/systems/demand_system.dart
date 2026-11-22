import '../formulas/pricing.dart';
import '../model/enterprise.dart';
import '../rng.dart';
import 'base_system.dart';

/// Подсистема 5: Спрос (F196: расчет суточного спроса по каждому продукту).
class DemandSystem implements SimulationSubsystem {
  const DemandSystem();

  @override
  String get name => 'Demand';

  @override
  void step(Enterprise enterprise, int dayIndex, int seed) {
    enterprise.dailyDemand.clear();

    final date = enterprise.currentDate;
    final dowCoeff = dayOfWeekDemandCoeff(date.dayOfWeek);
    final seasonCoeff = seasonDemandCoeff(date.month);
    final holidayCoeff = holidayDemandCoeff(date.isPreHoliday);
    final repCoeff = enterprise.reputationCoeff;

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

      final mult =
          (enterprise.demandMultipliers['all'] ?? 1.0) *
          (enterprise.demandMultipliers[product.id] ?? 1.0);
      final finalDemand = mult == 1.0 ? demand : (demand * mult).round();

      enterprise.dailyDemand[product.id] = finalDemand > 0 ? finalDemand : 0;
    }
  }
}
