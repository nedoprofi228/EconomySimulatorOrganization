import 'dart:async';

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
  Timer? _previewDebounceTimer;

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

  @override
  Future<void> close() {
    _previewDebounceTimer?.cancel();
    return super.close();
  }

  void selectTab(int index) {
    emit(state.copyWith(selectedTabIndex: index));
  }

  /// Последнее запланированное (ожидающее вступления в силу) изменение выпуска.
  int? pendingPlanFor(String productId) {
    final sim = simulation;
    if (sim == null) return null;
    for (final d in sim.pendingDecisions.reversed) {
      if (d is SetProductionPlan && d.productId == productId) {
        return d.dailyQuantity;
      }
    }
    return null;
  }

  /// Итоговый актуальный план выпуска (запланированный или текущий активный).
  int scheduledPlanFor(String productId) {
    final pending = pendingPlanFor(productId);
    if (pending != null) return pending;
    final sim = simulation;
    if (sim == null) return 0;
    final product = sim.enterprise.preset.products
        .where((p) => p.id == productId)
        .firstOrNull;
    return sim.enterprise.productionPlan[productId] ??
        product?.dailyProductionPlan ??
        0;
  }

  /// Последняя запланированная цена с НДС из очереди решений на завтра.
  Money? pendingPriceFor(String productId) {
    final sim = simulation;
    if (sim == null) return null;
    for (final d in sim.pendingDecisions.reversed) {
      if (d is SetPrice && d.productId == productId) {
        return d.price;
      }
    }
    return null;
  }

  /// Итоговая актуальная цена (запланированная на завтра или текущая).
  Money scheduledPriceFor(String productId) {
    final pending = pendingPriceFor(productId);
    if (pending != null) return pending;
    final sim = simulation;
    if (sim == null) return Money.zero;
    final product = sim.enterprise.preset.products
        .where((p) => p.id == productId)
        .firstOrNull;
    return sim.enterprise.retailPrices[productId] ??
        product?.retailPriceWithVat ??
        Money.zero;
  }

  /// Запланированный статус автозаказа (если есть в очереди на завтра).
  bool? pendingAutoOrder() {
    final sim = simulation;
    if (sim == null) return null;
    for (final d in sim.pendingDecisions.reversed) {
      if (d is ToggleAutoOrder) return d.isEnabled;
    }
    return null;
  }

  bool scheduledAutoOrder() {
    final pending = pendingAutoOrder();
    if (pending != null) return pending;
    return simulation?.enterprise.isAutoOrderEnabled ?? true;
  }

  /// Запланированная вечерняя уценка (если есть в очереди на завтра).
  double? pendingEveningDiscount() {
    final sim = simulation;
    if (sim == null) return null;
    for (final d in sim.pendingDecisions.reversed) {
      if (d is SetEveningDiscount) return d.discountPercent;
    }
    return null;
  }

  double scheduledEveningDiscount() {
    final pending = pendingEveningDiscount();
    if (pending != null) return pending;
    return simulation?.enterprise.eveningDiscountPercent ?? 0.0;
  }

  /// Откладывает тяжёлый 30-дневный пересчёт прогноза во время плавного перетаскивания слайдера.
  void schedulePreviewRefresh({
    Duration delay = const Duration(milliseconds: 160),
  }) {
    _previewDebounceTimer?.cancel();
    _previewDebounceTimer = Timer(delay, () {
      if (!isClosed) {
        refreshPreview();
      }
    });
  }

  /// Пересчитывает предпросмотр после изменений в симуляции извне (модалки, +1 день).
  void refreshPreview() {
    _previewDebounceTimer?.cancel();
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

  void setProductionPlan(
    String productId,
    int newPlan, {
    bool immediateForecast = true,
  }) {
    if (simulation == null) return;
    final baselinePlan = scheduledPlanFor(productId);

    final nextPlans = Map<String, int>.from(state.draftPlans);
    if (newPlan == baselinePlan) {
      nextPlans.remove(productId);
    } else {
      nextPlans[productId] = newPlan;
    }

    if (!immediateForecast) {
      emit(state.copyWith(draftPlans: nextPlans));
      schedulePreviewRefresh();
      return;
    }

    _previewDebounceTimer?.cancel();
    _updateComparison(
      nextPlans,
      state.draftPrices,
      state.draftAutoOrder,
      state.draftEveningDiscount,
    );
  }

  void setRetailPrice(
    String productId,
    Money newPrice, {
    bool immediateForecast = true,
  }) {
    if (simulation == null) return;
    final baselinePrice = scheduledPriceFor(productId);

    final nextPrices = Map<String, Money>.from(state.draftPrices);
    if (newPrice == baselinePrice) {
      nextPrices.remove(productId);
    } else {
      nextPrices[productId] = newPrice;
    }

    if (!immediateForecast) {
      emit(state.copyWith(draftPrices: nextPrices));
      schedulePreviewRefresh();
      return;
    }

    _previewDebounceTimer?.cancel();
    _updateComparison(
      state.draftPlans,
      nextPrices,
      state.draftAutoOrder,
      state.draftEveningDiscount,
    );
  }

  void toggleAutoOrder(bool enabled) {
    if (simulation == null) return;
    final currentVal = scheduledAutoOrder();
    final nextVal = enabled == currentVal ? null : enabled;

    _previewDebounceTimer?.cancel();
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
    final currentVal = scheduledEveningDiscount();
    final nextVal = (discountPercent - currentVal).abs() < 1e-6
        ? null
        : discountPercent;

    _previewDebounceTimer?.cancel();
    emit(state.copyWith(draftEveningDiscount: () => nextVal));
    _updateComparison(
      state.draftPlans,
      state.draftPrices,
      state.draftAutoOrder,
      nextVal,
    );
  }

  void resetChanges() {
    _previewDebounceTimer?.cancel();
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
    _previewDebounceTimer?.cancel();

    final curDate = sim.currentDate;
    final revBefore = bloc.state.revision;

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
      ),
    );

    // Если BlocListener (после обработки DecisionSubmitted) уже не пересчитает,
    // обновим базовый прогноз в следующей микрозадаче с уже записанными pendingDecisions.
    Future.microtask(() {
      if (!isClosed && bloc.state.revision == revBefore) {
        refreshPreview();
      }
    });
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
      days: calendarMonthForecastDays(sim.currentDate),
      proposedDecisions: proposed,
      allowRandomBreakdowns: false,
      normalizePeriodTax: true,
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
