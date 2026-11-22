import 'package:equatable/equatable.dart';
import '../../../engine/calendar.dart';
import '../../../engine/money.dart';

/// Состояние визарда новой игры (ARCHITECTURE.md §4, макеты 02, N01).
class NewGameState extends Equatable {
  final String selectedBusinessId;
  final String categoryFilter;
  final int seed;
  final Map<String, Money> retailPrices;
  final Money initialCapital;
  final Money loanAmount;
  final int loanTermMonths;
  final double loanAnnualRate;
  final int employeeCount;
  final Money monthlyPayroll;
  final SimDate startDate;

  const NewGameState({
    this.selectedBusinessId = 'bakery',
    this.categoryFilter = 'all',
    this.seed = 20260101,
    required this.retailPrices,
    this.initialCapital = const Money(5500000), // 55 000 Br
    this.loanAmount = const Money(3000000), // 30 000 Br
    this.loanTermMonths = 36,
    this.loanAnnualRate = 0.14,
    this.employeeCount = 8,
    this.monthlyPayroll = const Money(1140000), // 11 400 Br
    this.startDate = const SimDate(2026, 1, 1),
  });

  /// Дефолтные цены пекарни «Успех» (§11.1).
  static Map<String, Money> get defaultBakeryPrices => const {
    'baton': Money(210), // 2,10 Br
    'bun': Money(160), // 1,60 Br
    'croissant': Money(350), // 3,50 Br
  };

  factory NewGameState.initial() {
    return NewGameState(retailPrices: Map.of(defaultBakeryPrices));
  }

  bool get isBakery => selectedBusinessId == 'bakery';

  NewGameState copyWith({
    String? selectedBusinessId,
    String? categoryFilter,
    int? seed,
    Map<String, Money>? retailPrices,
    Money? initialCapital,
    Money? loanAmount,
    int? loanTermMonths,
    double? loanAnnualRate,
    int? employeeCount,
    Money? monthlyPayroll,
    SimDate? startDate,
  }) {
    return NewGameState(
      selectedBusinessId: selectedBusinessId ?? this.selectedBusinessId,
      categoryFilter: categoryFilter ?? this.categoryFilter,
      seed: seed ?? this.seed,
      retailPrices: retailPrices ?? this.retailPrices,
      initialCapital: initialCapital ?? this.initialCapital,
      loanAmount: loanAmount ?? this.loanAmount,
      loanTermMonths: loanTermMonths ?? this.loanTermMonths,
      loanAnnualRate: loanAnnualRate ?? this.loanAnnualRate,
      employeeCount: employeeCount ?? this.employeeCount,
      monthlyPayroll: monthlyPayroll ?? this.monthlyPayroll,
      startDate: startDate ?? this.startDate,
    );
  }

  @override
  List<Object?> get props => [
    selectedBusinessId,
    categoryFilter,
    seed,
    retailPrices,
    initialCapital,
    loanAmount,
    loanTermMonths,
    loanAnnualRate,
    employeeCount,
    monthlyPayroll,
    startDate,
  ];
}
