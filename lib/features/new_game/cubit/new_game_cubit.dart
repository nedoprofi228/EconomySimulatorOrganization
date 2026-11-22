import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../engine/money.dart';
import '../../../engine/presets/bakery_preset.dart';
import 'new_game_state.dart';

/// Cubit управления настройками новой игры (ARCHITECTURE.md §4).
class NewGameCubit extends Cubit<NewGameState> {
  NewGameCubit() : super(NewGameState.initial());

  /// Выбор типа предприятия.
  void selectBusiness(String businessId) {
    emit(state.copyWith(selectedBusinessId: businessId));
  }

  /// Фильтрация предприятий по категории (все / производство).
  void setCategory(String category) {
    emit(state.copyWith(categoryFilter: category));
  }

  /// Установка сида генератора случайных чисел.
  void setSeed(int seed) {
    emit(state.copyWith(seed: seed));
  }

  /// Изменение розничной цены продукта.
  void updatePrice(String productId, Money newPrice) {
    final updatedPrices = Map<String, Money>.from(state.retailPrices);
    updatedPrices[productId] = newPrice;
    emit(state.copyWith(retailPrices: updatedPrices));
  }

  /// Сброс параметров к значениям по умолчанию.
  void resetToDefaults() {
    emit(
      state.copyWith(
        selectedBusinessId: 'bakery',
        categoryFilter: 'all',
        seed: 20260101,
        retailPrices: Map.of(NewGameState.defaultBakeryPrices),
      ),
    );
  }

  /// Сборка [BakeryPreset] с учётом пользовательских стартовых цен.
  BakeryPreset buildPreset() {
    final defaultPreset = BakeryPreset.defaultPreset();
    final updatedProducts = defaultPreset.products.map((p) {
      final customPrice = state.retailPrices[p.id];
      if (customPrice == null) return p;
      return ProductConfig(
        id: p.id,
        name: p.name,
        retailPriceWithVat: customPrice,
        baseDemandDaily: p.baseDemandDaily,
        priceElasticity: p.priceElasticity,
        bakerTimeMinutes: p.bakerTimeMinutes,
        ovenLoadingUnits: p.ovenLoadingUnits,
        dailyProductionPlan: p.dailyProductionPlan,
      );
    }).toList();

    return BakeryPreset(
      enterpriseName: defaultPreset.enterpriseName,
      location: defaultPreset.location,
      areaM2: defaultPreset.areaM2,
      startDate: defaultPreset.startDate,
      products: updatedProducts,
      materials: defaultPreset.materials,
      consumptionNorms: defaultPreset.consumptionNorms,
      variableElectricityPriceNet: defaultPreset.variableElectricityPriceNet,
      variableElectricityVatBp: defaultPreset.variableElectricityVatBp,
      variableElectricityNorms: defaultPreset.variableElectricityNorms,
      equipment: defaultPreset.equipment,
      employees: defaultPreset.employees,
      fixedExpenses: defaultPreset.fixedExpenses,
      initialCharterCapital: defaultPreset.initialCharterCapital,
      initialCash: defaultPreset.initialCash,
      loanAmount: defaultPreset.loanAmount,
      loanAnnualRate: defaultPreset.loanAnnualRate,
      loanTermMonths: defaultPreset.loanTermMonths,
      loanMonthlyAnnuity: defaultPreset.loanMonthlyAnnuity,
    );
  }
}
