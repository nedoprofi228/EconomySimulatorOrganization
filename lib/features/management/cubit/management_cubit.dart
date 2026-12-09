import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../engine/decisions/decision.dart';
import '../../../engine/forecast.dart';
import '../../../engine/money.dart';
import '../../../engine/simulation.dart';
import '../../simulation/bloc/simulation_bloc.dart';
import 'management_state.dart';

/// Управляет состоянием вкладок «Производство» и «Цены» (T35, макеты 06, N15).
class ManagementCubit extends Cubit<ManagementState> {
  final Simulation? simulation;

  ManagementCubit({this.simulation, int initialTab = 0})
    : super(
        ManagementState(
          selectedTabIndex: initialTab,
          expandedProductIds: {'baton'},
        ),
      ) {
    if (simulation != null) {
      _updateComparison(const {}, const {});
    }
  }

  void selectTab(int index) {
    emit(state.copyWith(selectedTabIndex: index));
  }

  /// Пересчитывает предпросмотр после изменений в симуляции извне (модалки, +1 день).
  void refreshPreview() {
    if (simulation == null) return;
    _updateComparison(
      state.draftPlans,
      state.draftPrices,
      state.draftAutoOrder,
      state.draftEveningDiscount,
    );
  }

  void toggleProductExpanded(String productId) {
    final next = Set<String>.from(state.expandedProductIds);
    if (next.contains(productId)) {
      next.remove(productId);
    } else {
      next.add(productId);
    }
    emit(state.copyWith(expandedProductIds: next));
  }

  void setProductionPlan(String productId, int newPlan) {
    if (simulation == null) return;
    final currentPlan =
        simulation!.enterprise.productionPlan[productId] ??
        simulation!.enterprise.preset.products
            .firstWhere((p) => p.id == productId)
            .dailyProductionPlan;

    final nextPlans = Map<String, int>.from(state.draftPlans);
    if (newPlan == currentPlan) {
      nextPlans.remove(productId);
    } else {
      nextPlans[productId] = newPlan;
    }

    _updateComparison(
      nextPlans,
      state.draftPrices,
      state.draftAutoOrder,
      state.draftEveningDiscount,
    );
  }

  void setRetailPrice(String productId, Money newPrice) {
    if (simulation == null) return;
    final currentPrice =
        simulation!.enterprise.retailPrices[productId] ??
        simulation!.enterprise.preset.products
            .firstWhere((p) => p.id == productId)
            .retailPriceWithVat;

    final nextPrices = Map<String, Money>.from(state.draftPrices);
    if (newPrice == currentPrice) {
      nextPrices.remove(productId);
    } else {
      nextPrices[productId] = newPrice;
    }

    _updateComparison(
      state.draftPlans,
      nextPrices,
      state.draftAutoOrder,
      state.draftEveningDiscount,
    );
  }

  void toggleAutoOrder(bool enabled) {
    if (simulation == null) return;
    final currentVal = simulation!.enterprise.isAutoOrderEnabled;
    final nextVal = enabled == currentVal ? null : enabled;

    emit(state.copyWith(draftAutoOrder: () => nextVal));
    _updateComparison(
      state.draftPlans,
      state.draftPrices,
      nextVal,
      state.draftEveningDiscount,
    );
  }

  void setEveningDiscount(double discountPercent) {
    if (simulation == null) return;
    final currentVal = simulation!.enterprise.eveningDiscountPercent;
    final nextVal = (discountPercent - currentVal).abs() < 1e-6
        ? null
        : discountPercent;

    emit(state.copyWith(draftEveningDiscount: () => nextVal));
    _updateComparison(
      state.draftPlans,
      state.draftPrices,
      state.draftAutoOrder,
      nextVal,
    );
  }

  void resetChanges() {
    emit(
      state.copyWith(
        draftAutoOrder: () => null,
        draftEveningDiscount: () => null,
      ),
    );
    _updateComparison(const {}, const {}, null, null);
  }

  void applyDecisions(SimulationBloc bloc) {
    final sim = simulation ?? bloc.simulation;
    if (sim == null) return;

    final curDate = sim.currentDate;

    for (final entry in state.draftPlans.entries) {
      bloc.add(
        DecisionSubmitted(
          SetProductionPlan(
            date: curDate,
            productId: entry.key,
            dailyQuantity: entry.value,
          ),
        ),
      );
    }

    for (final entry in state.draftPrices.entries) {
      bloc.add(
        DecisionSubmitted(
          SetPrice(date: curDate, productId: entry.key, price: entry.value),
        ),
      );
    }

    if (state.draftAutoOrder != null) {
      bloc.add(
        DecisionSubmitted(
          ToggleAutoOrder(date: curDate, isEnabled: state.draftAutoOrder!),
        ),
      );
    }

    if (state.draftEveningDiscount != null) {
      bloc.add(
        DecisionSubmitted(
          SetEveningDiscount(
            date: curDate,
            discountPercent: state.draftEveningDiscount!,
          ),
        ),
      );
    }

    emit(
      state.copyWith(
        draftPlans: const {},
        draftPrices: const {},
        draftAutoOrder: () => null,
        draftEveningDiscount: () => null,
        comparison: () => null,
      ),
    );

    // Пересчёт базового прогноза после применения решений
    _updateComparison(const {}, const {}, null, null);
  }

  void _updateComparison(
    Map<String, int> nextPlans,
    Map<String, Money> nextPrices, [
    bool? nextAutoOrder,
    double? nextEveningDiscount,
  ]) {
    final sim = simulation;
    if (sim == null) {
      emit(
        state.copyWith(
          draftPlans: nextPlans,
          draftPrices: nextPrices,
          draftAutoOrder: () => nextAutoOrder,
          draftEveningDiscount: () => nextEveningDiscount,
          comparison: () => null,
        ),
      );
      return;
    }

    final proposed = <Decision>[];
    for (final entry in nextPlans.entries) {
      proposed.add(
        SetProductionPlan(
          date: sim.currentDate,
          productId: entry.key,
          dailyQuantity: entry.value,
        ),
      );
    }
    for (final entry in nextPrices.entries) {
      proposed.add(
        SetPrice(
          date: sim.currentDate,
          productId: entry.key,
          price: entry.value,
        ),
      );
    }
    if (nextAutoOrder != null) {
      proposed.add(
        ToggleAutoOrder(date: sim.currentDate, isEnabled: nextAutoOrder),
      );
    }
    if (nextEveningDiscount != null) {
      proposed.add(
        SetEveningDiscount(
          date: sim.currentDate,
          discountPercent: nextEveningDiscount,
        ),
      );
    }

    final comp = compareForecast(
      simulation: sim,
      days: 30,
      proposedDecisions: proposed,
      allowRandomBreakdowns: false,
    );

    emit(
      state.copyWith(
        draftPlans: nextPlans,
        draftPrices: nextPrices,
        draftAutoOrder: () => nextAutoOrder,
        draftEveningDiscount: () => nextEveningDiscount,
        comparison: () => comp,
      ),
    );
  }
}
