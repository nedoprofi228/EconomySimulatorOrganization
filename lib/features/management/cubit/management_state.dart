import '../../../engine/forecast.dart';
import '../../../engine/money.dart';

/// Состояние экрана управления предприятием (макеты 06 и N15).
class ManagementState {
  /// Активная вкладка (0: Производство, 1: Цены, 2: Закупки, 3: Персонал, 4: Оборудование, 5: Финансы).
  final int selectedTabIndex;

  /// Черновые изменения плана производства (productId -> суточный план шт.).
  final Map<String, int> draftPlans;

  /// Черновые изменения розничных цен (productId -> цена с НДС).
  final Map<String, Money> draftPrices;

  /// Раскрытые карточки продуктов на вкладке цен (для аккордеона).
  final Set<String> expandedProductIds;

  /// Сравнительный прогноз на 30 дней «было → станет».
  final DecisionComparison? comparison;

  /// Выполняется ли перерасчёт прогноза.
  final bool isCalculating;

  const ManagementState({
    this.selectedTabIndex = 0,
    this.draftPlans = const {},
    this.draftPrices = const {},
    this.expandedProductIds = const {'baton'},
    this.comparison,
    this.isCalculating = false,
  });

  /// Имеются ли неподтверждённые изменения.
  bool get hasChanges => draftPlans.isNotEmpty || draftPrices.isNotEmpty;

  /// Общее количество неподтверждённых изменений.
  int get changesCount => draftPlans.length + draftPrices.length;

  ManagementState copyWith({
    int? selectedTabIndex,
    Map<String, int>? draftPlans,
    Map<String, Money>? draftPrices,
    Set<String>? expandedProductIds,
    DecisionComparison? Function()? comparison,
    bool? isCalculating,
  }) {
    return ManagementState(
      selectedTabIndex: selectedTabIndex ?? this.selectedTabIndex,
      draftPlans: draftPlans ?? this.draftPlans,
      draftPrices: draftPrices ?? this.draftPrices,
      expandedProductIds: expandedProductIds ?? this.expandedProductIds,
      comparison: comparison != null ? comparison() : this.comparison,
      isCalculating: isCalculating ?? this.isCalculating,
    );
  }
}
