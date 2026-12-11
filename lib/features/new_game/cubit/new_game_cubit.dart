import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../engine/money.dart';
import '../../../engine/presets/bakery_preset.dart';
import '../../../engine/presets/enterprises_catalog.dart';
import 'new_game_state.dart';

/// Cubit управления настройками новой игры (ARCHITECTURE.md §4).
class NewGameCubit extends Cubit<NewGameState> {
  NewGameCubit({String initialBusinessId = 'bakery'})
    : super(NewGameState.initial()) {
    if (initialBusinessId != 'bakery') {
      selectBusiness(initialBusinessId);
    }
  }

  /// Выбор типа предприятия с автоматической подстановкой его стартовых параметров.
  void selectBusiness(String businessId) {
    final preset = EnterprisesCatalog.presetById(businessId);
    final prices = <String, Money>{
      for (final p in preset.products) p.id: p.retailPriceWithVat,
    };
    final empCount = preset.employees.fold<int>(0, (s, e) => s + e.count);
    final payroll = preset.employees.fold<Money>(
      Money.zero,
      (s, e) => s + e.totalMonthlySalary,
    );
    emit(
      state.copyWith(
        selectedBusinessId: businessId,
        retailPrices: prices,
        initialCapital: preset.initialCharterCapital,
        loanAmount: preset.loanAmount,
        loanTermMonths: preset.loanTermMonths,
        loanAnnualRate: preset.loanAnnualRate,
        employeeCount: empCount,
        monthlyPayroll: payroll,
        startDate: preset.startDate,
      ),
    );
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

  /// Сброс параметров к значениям по умолчанию для выбранного предприятия.
  void resetToDefaults() {
    selectBusiness(state.selectedBusinessId);
    emit(state.copyWith(categoryFilter: 'all', seed: 20260101));
  }

  /// Сборка пресета выбранного предприятия с учётом пользовательских стартовых цен.
  BakeryPreset buildPreset() {
    final basePreset = EnterprisesCatalog.presetById(state.selectedBusinessId);
    final updatedProducts = basePreset.products.map((p) {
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

    return basePreset.copyWith(products: updatedProducts);
  }
}
