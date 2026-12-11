import 'dart:math';

import '../accounting/accounts.dart';
import '../accounting/ledger.dart';
import '../accounting/statements.dart';
import '../calendar.dart';
import '../events/active_contract.dart';
import '../events/effect.dart';
import '../formulas/investments.dart';
import '../formulas/liquidity.dart';
import '../money.dart';
import '../presets/bakery_preset.dart';
import '../presets/enterprises_catalog.dart';
import '../reports/monthly_report.dart';
import '../settings/sim_settings.dart';
import 'employee.dart';
import 'equipment.dart';
import 'expansion.dart';
import 'loan.dart';
import 'material_lot.dart';
import 'material_order.dart';
import 'obligation.dart';
import 'pending_hire.dart';
import 'supply_rule.dart';

/// Погода дня в модели «Живого предприятия» (§3.6).
enum WeatherType { normal, bad, good }

/// Состояние предприятия (пекарни) в симуляции.
class Enterprise {
  SimDate currentDate;
  int dayIndex;
  SimSettings settings;
  BakeryPreset preset;
  final Ledger ledger;

  /// Физические остатки сырья на складе (id материала -> количество в кг/шт).
  final Map<String, double> materialStock;

  /// Балансовая стоимость запасов сырья на счёте 10 (id материала -> Money).
  final Map<String, Money> materialBookValue;

  /// Физические остатки готовой продукции на складе (id продукта -> количество в шт).
  final Map<String, int> finishedGoodsStock;

  /// Балансовая стоимость готовой продукции на счёте 43 (id продукта -> Money).
  final Map<String, Money> finishedGoodsBookValue;

  /// Состояние оборудования (id оборудования -> износ/состояние от 0.0 до 1.0).
  final Map<String, double> equipmentCondition;

  /// Множество вышедшего из строя оборудования (id оборудования).
  final Set<String> brokenEquipment;

  /// Оставшиеся дни ремонта для вышедшего из строя оборудования (id оборудования -> дни).
  final Map<String, int> equipmentRepairDays;

  /// Целевое состояние оборудования после завершения текущего ремонта (если задано событием).
  final Map<String, double> equipmentRepairTargetCondition;

  /// Суточный план производства по продуктам (id продукта -> шт/день).
  final Map<String, int> productionPlan;

  /// Фактический выпуск продукции за последний рабочий день (id продукта -> шт).
  final Map<String, int> lastDailyProduction;

  /// Розничные цены продукции с НДС (id продукта -> Money).
  final Map<String, Money> retailPrices;

  /// Расчётный суточный платёжеспособный спрос (id продукта -> шт).
  final Map<String, int> dailyDemand;

  /// Фактические продажи за день (id продукта -> шт).
  final Map<String, int> dailySales;

  /// Списание непроданной продукции / порчи за день (id продукта -> шт).
  final Map<String, int> dailySpoilage;

  /// Коэффициент репутации предприятия (§7).
  double reputationCoeff;

  /// Список заказов сырья и материалов.
  final List<MaterialOrder> orders;

  /// Включён ли автозаказ сырья по точке заказа (§8).
  bool isAutoOrderEnabled;

  /// Индивидуальные правила поставок сырья по материалам (§8, U01).
  final Map<String, SupplyRule> supplyRules;

  /// Список активных работников предприятия (§5, §11.5).
  final List<EmployeeState> employees;

  /// Начисленный с начала года налог на прибыль (для зачёта нарастающим итогом) (§4).
  Money cumulativeYearlyIncomeTaxAccrued;

  /// Накопленный непокрытый налоговый убыток прошлых лет для переноса (§4).
  Money accumulatedLossCarryforward;

  /// Сумма НДС к уплате за закрытый налоговый период (§3, F01).
  Money vatPayableForClosedPeriod;

  /// Сумма налога на прибыль к уплате за закрытый квартал (§4, F01).
  Money incomeTaxPayableForClosedPeriod;

  /// Начисленная переменная электроэнергия за текущий месяц (F01).
  Money accruedVariableElectricity;

  /// Переменная электроэнергия к оплате 15-го числа (F01).
  Money payableVariableElectricity;

  /// Текущий остаток основного долга по активным кредитам банка (§11.7, F04).
  Money get loanPrincipal =>
      loans.fold(Money.zero, (sum, l) => sum + l.remainingPrincipal);
  set loanPrincipal(Money value) {
    if (loans.isNotEmpty) {
      loans.first.remainingPrincipal = value;
    }
  }

  /// Список активных кредитов предприятия (§11.7, F04).
  final List<LoanState> loans;

  /// Список заявок на наём сотрудников с отложенным выходом через 7 дней (§5.4, F04).
  final List<PendingHire> pendingHires;

  /// Счётчик ID для новых сотрудников (F04).
  int nextEmployeeId;

  /// Динамический список оборудования предприятия (§6, §11.4, F04).
  final List<EquipmentState> equipment;

  /// Количество уплаченных ежемесячных платежей по кредиту (0..36).
  int loanPaymentsMade;

  /// Начисленные за последний день проценты по кредиту (F207).
  Money dailyLoanInterest;

  /// Накопленные уплаченные проценты по кредиту.
  Money accumulatedLoanInterest;

  /// Накопленная сумма погашения основного долга по кредиту.
  Money accumulatedLoanPrincipalRepaid;

  /// Включена ли автоматическая оплата регулярных расходов (§11.6).
  bool areFixedExpensesEnabled;

  /// Список финансовых обязательств предприятия (календарь, просрочки, кредиторка).
  final List<Obligation> obligations;

  /// Текущий уровень финансового кризиса предприятия (§9).
  CrisisLevel crisisLevel;

  /// Последний рассчитанный прогноз кассовых разрывов на 30 дней (F214).
  CashGapForecast? cashGapForecast;

  /// Разрешено ли использование банковского овердрафта (§9, §10).
  bool isOverdraftEnabled;

  /// Флаг принудительного запрета доступного финансирования (для моделирования краха).
  bool forceNoAvailableFinancing;

  /// Сформированные ежемесячные отчёты предприятия (T29).
  final List<MonthlyReport> monthlyReports;

  /// Количество выпущенной продукции за текущий месяц (натуральные ед., шт).
  int monthlyProduced;

  /// Количество проданной продукции за текущий месяц (натуральные ед., шт).
  int monthlySold;

  /// Количество списанной продукции за текущий месяц (натуральные ед., шт).
  int monthlySpoiled;

  /// Количество выпущенной продукции за текущий месяц по изделиям (productId -> шт).
  final Map<String, int> monthlyProducedByProduct;

  /// Количество проданной продукции за текущий месяц по изделиям (productId -> шт).
  final Map<String, int> monthlySoldByProduct;

  /// Выручка без НДС за текущий месяц по изделиям (productId -> Money).
  final Map<String, Money> monthlyRevenueNetByProduct;

  /// Списанная переменная себестоимость за текущий месяц по изделиям (productId -> Money).
  final Map<String, Money> monthlyVariableCostByProduct;

  /// Модификаторы закупочных цен сырья (id материала -> множитель к базовой цене).
  final Map<String, double> materialPriceMultipliers;

  /// Изменённые поставщики сырья (id материала -> id поставщика).
  final Map<String, String> switchedSuppliers;

  /// Дополнительные дни отсрочки поставщиков (id поставщика -> дни).
  final Map<String, int> extraSupplierDeferralDays;

  /// Модификаторы спроса (id продукта или 'all' -> множитель спроса).
  final Map<String, double> demandMultipliers;

  /// Модификаторы эластичности спроса (id продукта или 'all' -> множитель эластичности).
  final Map<String, double> elasticityMultipliers;

  /// Модификаторы мощности оборудования (id оборудования -> множитель мощности).
  final Map<String, double> equipmentCapacityMultipliers;

  /// Включено ли ТО для конкретного оборудования (id оборудования -> bool).
  final Map<String, bool> equipmentMaintenanceEnabled;

  /// Модификаторы удельной энергоёмкости (id продукта или 'all' -> множитель).
  final Map<String, double> energyIntensityMultipliers;

  /// Модификаторы тарифов (energy, utilities, rent -> множитель).
  final Map<String, double> tariffMultipliers;

  /// Бонусы к фонду рабочего времени (roleId -> множитель к лимиту труда).
  final Map<String, double> laborCapacityBonuses;

  /// Активные B2B договоры предприятия (EVENTS.md E07).
  final List<ActiveContract> activeContracts;

  /// Модификатор ставки рефинансирования (в п.п., например +1.0).
  double refinancingRateModifier;

  /// Модификатор ставки по овердрафту (в п.п., например +2.0) (F05).
  double overdraftRateModifier;

  /// Модификатор ставки по новым кредитам (в п.п., например +2.0) (F05).
  double newLoansRateModifier;

  /// Дополнительные регулярные расходы из событий (F05).
  final List<RecurringExpense> extraRecurringExpenses;

  /// Модификаторы вероятностей будущих событий (eventId -> deltaP).
  final Map<String, double> eventProbabilityModifiers;

  /// Суточная мощность печи в печных единицах (рассчитывается в ResourcesSystem, дефолт 660.0).
  double dailyOvenCapacity;

  /// Суточный лимит фонда рабочего времени пекарей в минутах (рассчитывается в ResourcesSystem, дефолт 1320.0).
  double dailyLaborLimitMinutes;

  /// Накопленный множитель инфляции затрат (рассчитывается в DayStartSystem 1-го числа месяца, дефолт 1.0).
  double inflationMultiplier;

  /// Множитель производительности труда (дефолт 1.0).
  double laborProductivityMultiplier;

  /// Вечерняя уценка после 18:00 (0.0, 0.20, 0.30, 0.40) (§3.6).
  double eveningDiscountPercent;

  /// Число дней подряд с неудовлетворённым спросом > 15% (§3.3).
  int consecutiveStockoutDays;

  /// Индекс санитарного состояния [0.4, 1.0] (§3.3).
  double sanitationScore;

  /// Неудовлетворённый розничный спрос по продуктам за день (шт) (§3.3).
  final Map<String, int> dailyUnmetDemand;

  /// Продажи по вечерней уценке за день по продуктам (шт) (§3.6).
  final Map<String, int> dailyEveningDiscountSales;

  /// Погодные условия текущего дня (§3.6).
  WeatherType weatherToday;

  /// Партии скоропортящегося сырья для учёта срока годности FIFO (§3.5).
  final List<MaterialLot> materialLots;

  /// Накопленная усталость пекарей [0.0, 1.0] (§3.4).
  double bakerFatigue;

  /// Суточный производственный брак по продуктам (шт) (§3.4).
  final Map<String, int> dailyDefectQty;

  /// День окончания санкции предоплаты по поставщику материала (dayIndex) (§3.5).
  final Map<String, int> supplierPrepayPenaltyUntilDay;

  /// Идентификатор активного учебного кейса (null для свободной лаборатории, §4).
  String? activeCaseId;

  /// Помещения и филиалы предприятия (пустой список = стартовое головное помещение из каталога).
  final List<PremisesState> premises;

  /// Инвестиционные проекты в пути / на ремонте / на стройке (сч. 08 → 01).
  final List<PendingInvestment> pendingInvestments;

  int _nextOrderId = 1;

  Enterprise({
    required this.currentDate,
    required this.dayIndex,
    required this.settings,
    required this.preset,
    required this.ledger,
    required this.materialStock,
    Map<String, Money>? materialBookValue,
    required this.finishedGoodsStock,
    Map<String, Money>? finishedGoodsBookValue,
    required this.equipmentCondition,
    Set<String>? brokenEquipment,
    Map<String, int>? equipmentRepairDays,
    Map<String, double>? equipmentRepairTargetCondition,
    Map<String, int>? productionPlan,
    Map<String, int>? lastDailyProduction,
    Map<String, Money>? retailPrices,
    Map<String, int>? dailyDemand,
    Map<String, int>? dailySales,
    Map<String, int>? dailySpoilage,
    this.reputationCoeff = 1.0,
    List<MaterialOrder>? orders,
    this.isAutoOrderEnabled = true,
    Map<String, SupplyRule>? supplyRules,
    List<EmployeeState>? employees,
    Money? cumulativeYearlyIncomeTaxAccrued,
    Money? accumulatedLossCarryforward,
    Money? vatPayableForClosedPeriod,
    Money? incomeTaxPayableForClosedPeriod,
    Money? accruedVariableElectricity,
    Money? payableVariableElectricity,
    Money? loanPrincipal,
    this.loanPaymentsMade = 0,
    Money? dailyLoanInterest,
    Money? accumulatedLoanInterest,
    Money? accumulatedLoanPrincipalRepaid,
    this.areFixedExpensesEnabled = true,
    List<Obligation>? obligations,
    this.crisisLevel = CrisisLevel.none,
    this.cashGapForecast,
    this.isOverdraftEnabled = false,
    this.forceNoAvailableFinancing = false,
    List<MonthlyReport>? monthlyReports,
    this.monthlyProduced = 0,
    this.monthlySold = 0,
    this.monthlySpoiled = 0,
    Map<String, int>? monthlyProducedByProduct,
    Map<String, int>? monthlySoldByProduct,
    Map<String, Money>? monthlyRevenueNetByProduct,
    Map<String, Money>? monthlyVariableCostByProduct,
    Map<String, double>? materialPriceMultipliers,
    Map<String, String>? switchedSuppliers,
    Map<String, int>? extraSupplierDeferralDays,
    Map<String, double>? demandMultipliers,
    Map<String, double>? elasticityMultipliers,
    Map<String, double>? equipmentCapacityMultipliers,
    Map<String, bool>? equipmentMaintenanceEnabled,
    Map<String, double>? energyIntensityMultipliers,
    Map<String, double>? tariffMultipliers,
    Map<String, double>? laborCapacityBonuses,
    List<ActiveContract>? activeContracts,
    this.refinancingRateModifier = 0.0,
    this.overdraftRateModifier = 0.0,
    this.newLoansRateModifier = 0.0,
    List<RecurringExpense>? extraRecurringExpenses,
    Map<String, double>? eventProbabilityModifiers,
    this.dailyOvenCapacity = 660.0,
    this.dailyLaborLimitMinutes = 1320.0,
    this.inflationMultiplier = 1.0,
    this.laborProductivityMultiplier = 1.0,
    this.eveningDiscountPercent = 0.0,
    this.consecutiveStockoutDays = 0,
    this.sanitationScore = 1.0,
    Map<String, int>? dailyUnmetDemand,
    Map<String, int>? dailyEveningDiscountSales,
    this.weatherToday = WeatherType.normal,
    List<MaterialLot>? materialLots,
    this.bakerFatigue = 0.0,
    Map<String, int>? dailyDefectQty,
    Map<String, int>? supplierPrepayPenaltyUntilDay,
    this.activeCaseId,
    List<PremisesState>? premises,
    List<PendingInvestment>? pendingInvestments,
    List<LoanState>? loans,
    List<PendingHire>? pendingHires,
    int? nextEmployeeId,
    List<EquipmentState>? equipment,
  }) : loans =
           loans ??
           [
             LoanState(
               id: 'loan_start',
               originalPrincipal: loanPrincipal ?? preset.loanAmount,
               remainingPrincipal: loanPrincipal ?? preset.loanAmount,
               annualRate: preset.loanAnnualRate,
               totalTermMonths: preset.loanTermMonths,
               remainingMonths: preset.loanTermMonths,
               monthlyAnnuity:
                   monthlyAnnuityPayment(
                     principal: loanPrincipal ?? preset.loanAmount,
                     annualInterestRate: preset.loanAnnualRate,
                     termMonths: preset.loanTermMonths,
                   ).isDefined
                   ? monthlyAnnuityPayment(
                       principal: loanPrincipal ?? preset.loanAmount,
                       annualInterestRate: preset.loanAnnualRate,
                       termMonths: preset.loanTermMonths,
                     ).valueOrThrow
                   : const Money(102533),
               paymentDay: 5,
               accountCode: preset.loanTermMonths > 12 ? '67' : '66',
             ),
           ],
       pendingHires = pendingHires ?? [],
       nextEmployeeId = nextEmployeeId ?? 1,
       equipment =
           equipment ??
           preset.equipment
               .map(
                 (e) => EquipmentState(
                   id: e.id,
                   name: e.name,
                   cost: e.cost,
                   usefulLifeYears: e.usefulLifeYears,
                   commissionedDate: const SimDate(2025, 12, 1),
                   method: 'linear',
                   monthlyDepreciation: e.monthlyDepreciation,
                   residualValue: e.cost,
                   debitAccountCode: e.id == 'fridge' ? '44' : '26',
                 ),
               )
               .toList(),
       materialBookValue = materialBookValue ?? {},
       finishedGoodsBookValue = finishedGoodsBookValue ?? {},
       brokenEquipment = brokenEquipment ?? {},
       equipmentRepairDays = equipmentRepairDays ?? {},
       equipmentRepairTargetCondition = equipmentRepairTargetCondition ?? {},
       productionPlan = productionPlan ?? {},
       lastDailyProduction = lastDailyProduction ?? {},
       retailPrices = retailPrices ?? {},
       dailyDemand = dailyDemand ?? {},
       dailySales = dailySales ?? {},
       dailySpoilage = dailySpoilage ?? {},
       orders = orders ?? [],
       employees = employees ?? [],
       cumulativeYearlyIncomeTaxAccrued =
           cumulativeYearlyIncomeTaxAccrued ?? Money.zero,
       accumulatedLossCarryforward = accumulatedLossCarryforward ?? Money.zero,
       vatPayableForClosedPeriod = vatPayableForClosedPeriod ?? Money.zero,
       incomeTaxPayableForClosedPeriod =
           incomeTaxPayableForClosedPeriod ?? Money.zero,
       accruedVariableElectricity = accruedVariableElectricity ?? Money.zero,
       payableVariableElectricity = payableVariableElectricity ?? Money.zero,
       dailyLoanInterest = dailyLoanInterest ?? Money.zero,
       accumulatedLoanInterest = accumulatedLoanInterest ?? Money.zero,
       accumulatedLoanPrincipalRepaid =
           accumulatedLoanPrincipalRepaid ?? Money.zero,
       obligations = obligations ?? [],
       monthlyReports = monthlyReports ?? [],
       monthlyProducedByProduct = monthlyProducedByProduct ?? {},
       monthlySoldByProduct = monthlySoldByProduct ?? {},
       monthlyRevenueNetByProduct = monthlyRevenueNetByProduct ?? {},
       monthlyVariableCostByProduct = monthlyVariableCostByProduct ?? {},
       materialPriceMultipliers = materialPriceMultipliers ?? {},
       switchedSuppliers = switchedSuppliers ?? {},
       extraSupplierDeferralDays = extraSupplierDeferralDays ?? {},
       demandMultipliers = demandMultipliers ?? {},
       elasticityMultipliers = elasticityMultipliers ?? {},
       equipmentCapacityMultipliers = equipmentCapacityMultipliers ?? {},
       equipmentMaintenanceEnabled = equipmentMaintenanceEnabled ?? {},
       energyIntensityMultipliers = energyIntensityMultipliers ?? {},
       tariffMultipliers = tariffMultipliers ?? {},
       laborCapacityBonuses = laborCapacityBonuses ?? {},
       activeContracts = activeContracts ?? [],
       extraRecurringExpenses = extraRecurringExpenses ?? [],
       eventProbabilityModifiers = eventProbabilityModifiers ?? {},
       dailyUnmetDemand = dailyUnmetDemand ?? {},
       dailyEveningDiscountSales = dailyEveningDiscountSales ?? {},
       materialLots = materialLots ?? [],
       dailyDefectQty = dailyDefectQty ?? {},
       supplierPrepayPenaltyUntilDay = supplierPrepayPenaltyUntilDay ?? {},
       premises = premises ?? [],
       pendingInvestments = pendingInvestments ?? [],
       supplyRules = supplyRules ?? {};

  /// Актуальный список помещений (если игрок ещё не расширялся — базовое головное помещение пресета).
  List<PremisesState> get effectivePremises => premises.isEmpty
      ? [ExpansionCatalog.initialHeadquarters(preset)]
      : premises;

  /// Инициализирует изменяемый список [premises], если он ещё пуст.
  void ensurePremisesInitialized() {
    if (premises.isEmpty) {
      premises.add(ExpansionCatalog.initialHeadquarters(preset));
    }
  }

  /// Головное помещение предприятия.
  PremisesState get headquartersPremises => effectivePremises.firstWhere(
    (p) => p.isHeadquarters,
    orElse: () => effectivePremises.first,
  );

  /// Список открытых дополнительных филиалов (без головного помещения).
  List<PremisesState> get branches =>
      effectivePremises.where((p) => !p.isHeadquarters).toList();

  /// Находится ли головное помещение в собственности (тогда базовая аренда = 0).
  bool get isHqOwned => headquartersPremises.isOwned;

  /// Суммарная площадь всех помещений предприятия (м²).
  int get totalAreaSqm =>
      effectivePremises.fold<int>(0, (sum, p) => sum + p.areaSqm);

  /// Максимальное число единиц крупного оборудования на всех площадях.
  int get maxEquipmentSlots =>
      effectivePremises.fold<int>(0, (sum, p) => sum + p.equipmentSlots);

  /// Занятые слоты оборудования (без зданий, плюс заказанное оборудование в пути).
  int get usedEquipmentSlots {
    final activeEq = equipment
        .where((e) => !e.id.startsWith('building_') && e.id != 'oven_upgrade')
        .length;
    final pendingEq = pendingInvestments
        .where((inv) => inv.kind == InvestmentKind.equipment)
        .length;
    return activeEq + pendingEq;
  }

  /// Максимальное число сотрудников на всех площадях.
  int get maxStaffSlots =>
      effectivePremises.fold<int>(0, (sum, p) => sum + p.staffSlots);

  /// Занятые места штата (действующие + ожидающие выхода на работу).
  int get usedStaffSlots => employees.length + pendingHires.length;

  /// Дополнительная ежемесячная аренда сверх базовой (расширение HQ + арендованные филиалы).
  Money get totalExtraMonthlyRentGross => effectivePremises.fold<Money>(
    Money.zero,
    (sum, p) => p.isOwned ? sum : sum + p.monthlyRentGross,
  );

  /// Дополнительная ежемесячная коммуналка сверх базовой (расширение HQ + филиалы).
  Money get totalExtraMonthlyUtilitiesGross => effectivePremises.fold<Money>(
    Money.zero,
    (sum, p) => sum + p.monthlyUtilitiesExtraGross,
  );

  /// Множитель спроса от филиалов, расширенных залов и торговых витрин (1.0 на старте).
  double get expansionDemandMultiplier {
    var bonus = 0.0;
    for (final p in effectivePremises) {
      bonus += p.demandBonusFactor;
    }
    for (final eq in equipment) {
      if (eq.demandBonus > 0.0 && !isEquipmentBroken(eq.id)) {
        bonus += eq.demandBonus;
      }
    }
    return 1.0 + bonus;
  }

  /// Множитель вместимости склада сырья от расширений и складского оборудования (1.0 на старте).
  double get warehouseCapacityMultiplier {
    var bonus = 0.0;
    for (final p in effectivePremises) {
      bonus += p.warehouseMultiplierBonus;
    }
    for (final eq in equipment) {
      if (eq.warehouseBonus > 0.0 && !isEquipmentBroken(eq.id)) {
        bonus += eq.warehouseBonus;
      }
    }
    return 1.0 + bonus;
  }

  /// Суммарная номинальная мощность производственных машин (базовая + купленные доп. станки).
  double get totalNominalMachineCapacity {
    var cap = preset.baseMachineCapacity;
    for (final eq in equipment) {
      cap += eq.capacityBonusUnits;
    }
    return cap;
  }

  /// Возвращает действующее правило поставки для указанного материала (§8, U01).
  SupplyRule effectiveSupplyRule(String materialId) {
    if (supplyRules.containsKey(materialId)) {
      return supplyRules[materialId]!;
    }
    if (isAutoOrderEnabled) {
      return SupplyRule(
        materialId: materialId,
        mode: SupplyMode.autoRop,
        safetyDays: 2,
        targetDays: 7,
      );
    }
    return SupplyRule(materialId: materialId, mode: SupplyMode.manual);
  }

  /// Проверяет, выведено ли оборудование из строя (поломка).
  bool isEquipmentBroken(String equipmentId) {
    if (brokenEquipment.contains(equipmentId)) return true;
    if (equipmentId == 'oven' && brokenEquipment.contains('oven_deck')) {
      return true;
    }
    if (equipmentId == 'oven_deck' && brokenEquipment.contains('oven')) {
      return true;
    }
    final cond =
        equipmentCondition[equipmentId] ??
        (equipmentId == 'oven' ? equipmentCondition['oven_deck'] : null) ??
        (equipmentId == 'oven_deck' ? equipmentCondition['oven'] : null);
    if (cond != null && cond <= 0.0) return true;
    return false;
  }

  /// Совокупный фактический остаток денег предприятия (касса сч. 50 + расчётный счёт сч. 51).
  Money get totalCash {
    final cash50 = ledger.getBalance(Account.a50).netAmount;
    final cash51 = ledger.getBalance(Account.a51).netAmount;
    return cash50 + cash51;
  }

  /// Доступный остаток денежных средств для проведения платежей.
  ///
  /// Учитывает остаток на расчётном счёте 51 и разрешённый овердрафт при его активации.
  Money get availableCash {
    final cash51 = ledger.getBalance(Account.a51).netAmount;
    if (isOverdraftEnabled) {
      final limit = settings.finance.overdraftLimit;
      final total = cash51 + limit;
      return total > Money.zero ? total : Money.zero;
    } else {
      return cash51 > Money.zero ? cash51 : Money.zero;
    }
  }

  /// Имеется ли у предприятия доступное финансирование для покрытия просрочки (§9).
  ///
  /// По умолчанию доступным финансированием является неисчерпанный лимит овердрафта
  /// (10 000 Br по §10/§11). Если овердрафт исчерпан (остаток на счёте 51 <= -10 000 Br)
  /// или финансирование недоступно/запрещено, возвращает false.
  bool get hasAvailableFinancing {
    if (forceNoAvailableFinancing) return false;
    final cash51 = ledger.getBalance(Account.a51).netAmount;
    final remainingOverdraft = settings.finance.overdraftLimit + cash51;
    return remainingOverdraft > Money.zero;
  }

  /// Совокупная сумма просроченных обязательств предприятия (§9).
  Money get totalOverdueAmount {
    var sum = Money.zero;
    for (final ob in obligations) {
      if (!ob.isFullyPaid && ob.isOverdue) {
        sum = sum + ob.remainingAmount;
      }
    }
    return sum;
  }

  /// Максимальное число дней непрерывной просрочки среди текущих обязательств (§9).
  int get maxDaysOverdue {
    var maxDays = 0;
    for (final ob in obligations) {
      if (!ob.isFullyPaid && ob.isOverdue && ob.daysOverdue > maxDays) {
        maxDays = ob.daysOverdue;
      }
    }
    return maxDays;
  }

  /// Имеются ли просроченные обязательные платежи (зарплата, налоги, взносы, кредит, аренда).
  bool get hasOverdueMandatory {
    return obligations.any(
      (ob) =>
          !ob.isFullyPaid &&
          ob.isOverdue &&
          ob.isMandatory &&
          ob.daysOverdue > 0,
    );
  }

  /// Сезонный коэффициент закупочной цены сырья (для масла и яиц в реализме, §3.5).
  double seasonalMaterialPriceFactor(String materialId) {
    if (!settings.realism.perishableMaterials) return 1.0;
    if (materialId != 'butter' && materialId != 'eggs') return 1.0;
    return 1.0 + 0.05 * sin(2 * pi * (currentDate.month - 1) / 12.0);
  }

  /// Активна ли штрафная санкция предоплаты у поставщика материала [materialId].
  bool isSupplierUnderPrepayPenalty(String materialId) {
    if (!settings.realism.perishableMaterials) return false;
    final untilDay = supplierPrepayPenaltyUntilDay[materialId];
    return untilDay != null && dayIndex < untilDay;
  }

  /// Доступное свободное место на складе под материал [materialId] (§3.5).
  double availableWarehouseCapacity(String materialId) {
    final limit = kWarehouseMaterialLimits[materialId];
    if (limit == null) return double.infinity;
    final effectiveLimit = limit * warehouseCapacityMultiplier;
    final used =
        (materialStock[materialId] ?? 0.0) + materialOnOrder(materialId);
    final free = effectiveLimit - used;
    return free > 0.0 ? free : 0.0;
  }

  /// Размещает заказ сырья у поставщика (§8, §11.3).
  MaterialOrder orderMaterial({
    required String materialId,
    required double quantity,
  }) {
    final material = preset.materials.firstWhere(
      (m) => m.id == materialId,
      orElse: () => throw ArgumentError('Неизвестный материал: $materialId'),
    );

    var effectiveQty = quantity;
    if (settings.realism.perishableMaterials) {
      final cap = availableWarehouseCapacity(materialId);
      if (effectiveQty > cap) {
        effectiveQty = cap;
      }
      if (effectiveQty < 0.0) effectiveQty = 0.0;
    }

    final mult =
        (materialPriceMultipliers['all'] ?? 1.0) *
        (materialPriceMultipliers[materialId] ?? 1.0) *
        seasonalMaterialPriceFactor(materialId);
    final unitNet = mult == 1.0
        ? material.priceNet
        : material.priceNet.multiplyRate(mult);

    final baseNet = Money((effectiveQty * unitNet.kopecks).round());
    final rawVat = settings.tax.isVatEnabled
        ? baseNet.percentBp(material.vatRateBp)
        : Money.zero;
    // При УСН входной НДС не выделяется на сч. 18, а включается в стоимость сырья (сч. 10).
    final net = settings.tax.isUsn ? (baseNet + rawVat) : baseNet;
    final vat = settings.tax.effectiveVatEnabled ? rawVat : Money.zero;
    final gross = net + vat;

    final supplierId = switchedSuppliers[materialId] ?? material.id;
    var deliveryDays = material.deliveryDays;
    var deferralDays = material.deferredPaymentDays;
    if (supplierId == 'agro_kombinat') {
      deliveryDays = 3;
      // E01-C уже передаёт SupplierTermsChange(extraDeferralDays: -7), поэтому не вычитаем 7 дважды.
      if (!extraSupplierDeferralDays.containsKey('agro_kombinat')) {
        deferralDays = 7;
      }
    }
    final extraDays =
        (extraSupplierDeferralDays[materialId] ?? 0) +
        (extraSupplierDeferralDays[supplierId] ?? 0) +
        (extraSupplierDeferralDays['flour_supplier'] != null &&
                materialId == 'flour'
            ? extraSupplierDeferralDays['flour_supplier']!
            : 0);
    deferralDays = max(0, deferralDays + extraDays);

    final effectivePrepay =
        material.isPrepayment || isSupplierUnderPrepayPenalty(materialId);
    final deliveryDate = currentDate.addDays(deliveryDays);
    final paymentDueDate = effectivePrepay
        ? currentDate
        : deliveryDate.addDays(deferralDays);

    final order = MaterialOrder(
      id: _nextOrderId++,
      materialId: materialId,
      quantity: effectiveQty,
      orderDate: currentDate,
      deliveryDate: deliveryDate,
      paymentDueDate: paymentDueDate,
      totalCostNet: net,
      vatAmount: vat,
      totalCostGross: gross,
      isPrepayment: effectivePrepay,
    );

    if (effectivePrepay && gross > Money.zero) {
      if (availableCash >= gross || isOverdraftEnabled) {
        // Предоплата перечисляется поставщику в день заказа
        ledger.post(
          date: currentDate,
          debit: Account.a60,
          credit: Account.a51,
          amount: gross,
          description: 'Предоплата поставщику: ${material.name}',
          tags: ['payment', 'supplier', materialId],
        );
        order.isPaid = true;
      } else {
        // Недостаточно денег без овердрафта — регистрируем обязательство
        order.isPaid = false;
        obligations.add(
          Obligation(
            id: 'order_${order.id}',
            description: 'Предоплата поставщику: ${material.name}',
            type: ObligationType.supplierOrder,
            dueDate: currentDate,
            originalAmount: gross,
            metadata: {'materialId': materialId, 'orderId': order.id},
          ),
        );
      }
    } else if (gross == Money.zero) {
      order.isPaid = true;
      order.isDelivered = true;
    }

    orders.add(order);
    return order;
  }

  /// Количество материала в пути (заказано, но ещё не доставлено).
  double materialOnOrder(String materialId) {
    var onOrder = 0.0;
    for (final o in orders) {
      if (o.materialId == materialId && !o.isDelivered) {
        onOrder += o.quantity;
      }
    }
    return onOrder;
  }

  /// Создаёт предприятие на основе стартового пресета (§11) и настроек (§10).
  ///
  /// Автоматически вносит стартовые проводки начального баланса в [Ledger]:
  /// - Дт 01 Кт 00: основные средства (65 000 Br)
  /// - Дт 10 Кт 00: материалы (1 255.80 Br)
  /// - Дт 51 Кт 00: расчётный счёт (18 744.20 Br)
  /// - Дт 00 Кт 80: уставный капитал (55 000 Br)
  /// - Дт 00 Кт 67: долгосрочный кредит банка (30 000 Br)
  factory Enterprise.fromPreset({
    required BakeryPreset preset,
    required SimSettings settings,
  }) {
    final ledger = Ledger();
    final startDate = preset.startDate;

    // Ввод начальных остатков (§11.7)
    ledger.post(
      date: startDate,
      debit: Account.a01,
      credit: Account.a00,
      amount: preset.initialFixedAssets,
      description: 'Ввод остатка основных средств',
    );
    ledger.post(
      date: startDate,
      debit: Account.a10,
      credit: Account.a00,
      amount: preset.initialMaterials,
      description: 'Ввод остатка материалов на складе',
    );
    ledger.post(
      date: startDate,
      debit: Account.a51,
      credit: Account.a00,
      amount: preset.initialCash,
      description: 'Ввод остатка на расчётном счёте',
    );
    ledger.post(
      date: startDate,
      debit: Account.a00,
      credit: Account.a80,
      amount: preset.initialEquity,
      description: 'Ввод уставного капитала',
    );
    ledger.post(
      date: startDate,
      debit: Account.a00,
      credit: Account.a67,
      amount: preset.initialLoan,
      description: 'Ввод остатка долгосрочного кредита банка',
    );

    // Начальные физические остатки и балансовая стоимость материалов
    final matStock = <String, double>{};
    final matBookValue = <String, Money>{};
    final initLots = <MaterialLot>[];
    for (final mat in preset.materials) {
      matStock[mat.id] = mat.initialStock;
      matBookValue[mat.id] = mat.initialStockCost;
      final shelfLife = kPerishableShelfLifeDays[mat.id];
      if (settings.realism.perishableMaterials &&
          shelfLife != null &&
          mat.initialStock > 0) {
        initLots.add(
          MaterialLot(
            materialId: mat.id,
            qty: mat.initialStock,
            totalCostNet: mat.initialStockCost,
            receivedDayIndex: 0,
            shelfLifeDays: shelfLife,
          ),
        );
      }
    }

    // Начальные остатки и стоимость готовой продукции (0 на утро 1 января)
    final prodStock = <String, int>{};
    final prodBookValue = <String, Money>{};
    final prodPlan = <String, int>{};
    final retPrices = <String, Money>{};
    final dDemand = <String, int>{};
    final dSales = <String, int>{};
    final dSpoilage = <String, int>{};
    for (final prod in preset.products) {
      prodStock[prod.id] = 0;
      prodBookValue[prod.id] = Money.zero;
      prodPlan[prod.id] = prod.dailyProductionPlan;
      retPrices[prod.id] = prod.retailPriceWithVat;
      dDemand[prod.id] = 0;
      dSales[prod.id] = 0;
      dSpoilage[prod.id] = 0;
    }

    // Начальное состояние оборудования (1.0 = новое / исправное)
    final eqCondition = <String, double>{};
    for (final eq in preset.equipment) {
      eqCondition[eq.id] = 1.0;
    }

    // Персонал предприятия (§11.5)
    final empList = <EmployeeState>[];
    for (final empConfig in preset.employees) {
      for (var i = 1; i <= empConfig.count; i++) {
        empList.add(
          EmployeeState(
            id: '${empConfig.position.toLowerCase()}_$i',
            position: empConfig.position,
            monthlySalary: empConfig.monthlySalary,
            schedule: empConfig.schedule,
            departmentAccountCode: empConfig.departmentAccountCode,
          ),
        );
      }
    }

    return Enterprise(
      currentDate: startDate,
      dayIndex: 0,
      settings: settings,
      preset: preset,
      ledger: ledger,
      materialStock: matStock,
      materialBookValue: matBookValue,
      finishedGoodsStock: prodStock,
      finishedGoodsBookValue: prodBookValue,
      equipmentCondition: eqCondition,
      productionPlan: prodPlan,
      retailPrices: retPrices,
      dailyDemand: dDemand,
      dailySales: dSales,
      dailySpoilage: dSpoilage,
      reputationCoeff: 1.0,
      employees: empList,
      materialLots: initLots,
      dailyOvenCapacity: preset.baseMachineCapacity,
    );
  }

  /// Переход на следующий календарный день симуляции.
  void advanceDay() {
    currentDate = currentDate.addDays(1);
    dayIndex++;
    if (currentDate.day == 1) {
      monthlyProduced = 0;
      monthlySold = 0;
      monthlySpoiled = 0;
      monthlyProducedByProduct.clear();
      monthlySoldByProduct.clear();
      monthlyRevenueNetByProduct.clear();
      monthlyVariableCostByProduct.clear();
    }
  }

  /// Проверяет экономические и бухгалтерские инварианты состояния (ARCHITECTURE.md §5 шаг 14).
  void assertInvariants() {
    // 1. Бухгалтерский баланс: Активы == Пассивы (до копейки)
    final bs = generateBalanceSheet(ledger, asOf: currentDate);
    assert(
      bs.isBalanced,
      'Нарушен фундаментальный баланс на дату $currentDate: '
      'активы (${bs.totalAssets}) != пассивы (${bs.totalLiabilitiesAndEquity}), '
      'разница: ${bs.imbalance}',
    );

    // 2. Складские запасы сырья неотрицательны
    for (final entry in materialStock.entries) {
      assert(
        entry.value >= -1e-6,
        'Отрицательный остаток сырья ${entry.key}: ${entry.value}',
      );
    }

    // 3. Складские запасы готовой продукции неотрицательны
    for (final entry in finishedGoodsStock.entries) {
      assert(
        entry.value >= 0,
        'Отрицательный остаток готовой продукции ${entry.key}: ${entry.value}',
      );
    }

    // 4. Состояние оборудования в диапазоне [0.0, 1.0]
    for (final entry in equipmentCondition.entries) {
      assert(
        entry.value >= 0.0 && entry.value <= 1.0 + 1e-6,
        'Состояние оборудования ${entry.key} вне диапазона [0, 1]: ${entry.value}',
      );
    }

    // 5. Балансовая стоимость материалов равна сальдо счёта 10
    final bal10 = ledger.getBalance(Account.a10);
    final sumMatBook = materialBookValue.values.fold(
      Money.zero,
      (s, m) => s + m,
    );
    assert(
      bal10.netAmount == sumMatBook,
      'Сальдо счета 10 (${bal10.netAmount}) не совпадает со складской стоимостью сырья ($sumMatBook)',
    );

    // 6. Балансовая стоимость готовой продукции равна сальдо счёта 43
    final bal43 = ledger.getBalance(Account.a43);
    final sumProdBook = finishedGoodsBookValue.values.fold(
      Money.zero,
      (s, p) => s + p,
    );
    assert(
      bal43.netAmount == sumProdBook,
      'Сальдо счета 43 (${bal43.netAmount}) не совпадает со стоимостью готовой продукции ($sumProdBook)',
    );
  }

  Map<String, dynamic> toJson() => {
    'presetId': preset.presetId,
    'currentDate': currentDate.toJson(),
    'dayIndex': dayIndex,
    'settings': settings.toJson(),
    'ledger': ledger.toJson(),
    'materialStock': Map<String, double>.from(materialStock),
    'materialBookValue': materialBookValue.map(
      (k, v) => MapEntry(k, v.kopecks),
    ),
    'finishedGoodsStock': Map<String, int>.from(finishedGoodsStock),
    'finishedGoodsBookValue': finishedGoodsBookValue.map(
      (k, v) => MapEntry(k, v.kopecks),
    ),
    'equipmentCondition': Map<String, double>.from(equipmentCondition),
    'brokenEquipment': (brokenEquipment.toList()..sort()),
    'equipmentRepairDays': Map.fromEntries(
      equipmentRepairDays.entries.toList()
        ..sort((a, b) => a.key.compareTo(b.key)),
    ),
    if (equipmentRepairTargetCondition.isNotEmpty)
      'equipmentRepairTargetCondition': Map.fromEntries(
        equipmentRepairTargetCondition.entries.toList()
          ..sort((a, b) => a.key.compareTo(b.key)),
      ),
    'productionPlan': Map<String, int>.from(productionPlan),
    'lastDailyProduction': Map<String, int>.from(lastDailyProduction),
    'retailPrices': retailPrices.map((k, v) => MapEntry(k, v.kopecks)),
    'dailyDemand': Map<String, int>.from(dailyDemand),
    'dailySales': Map<String, int>.from(dailySales),
    'dailySpoilage': Map<String, int>.from(dailySpoilage),
    'reputationCoeff': reputationCoeff,
    'orders': orders.map((o) => o.toJson()).toList(),
    'isAutoOrderEnabled': isAutoOrderEnabled,
    'supplyRules': supplyRules.map((k, v) => MapEntry(k, v.toJson())),
    'employees': employees.map((e) => e.toJson()).toList(),
    'cumulativeYearlyIncomeTaxAccrued':
        cumulativeYearlyIncomeTaxAccrued.kopecks,
    'accumulatedLossCarryforward': accumulatedLossCarryforward.kopecks,
    'vatPayableForClosedPeriod': vatPayableForClosedPeriod.kopecks,
    'incomeTaxPayableForClosedPeriod': incomeTaxPayableForClosedPeriod.kopecks,
    'accruedVariableElectricity': accruedVariableElectricity.kopecks,
    'payableVariableElectricity': payableVariableElectricity.kopecks,
    'loanPrincipal': loanPrincipal.kopecks,
    'loanPaymentsMade': loanPaymentsMade,
    'dailyLoanInterest': dailyLoanInterest.kopecks,
    'accumulatedLoanInterest': accumulatedLoanInterest.kopecks,
    'accumulatedLoanPrincipalRepaid': accumulatedLoanPrincipalRepaid.kopecks,
    'areFixedExpensesEnabled': areFixedExpensesEnabled,
    'obligations': (obligations.toList()..sort((a, b) => a.id.compareTo(b.id)))
        .map((o) => o.toJson())
        .toList(),
    'crisisLevel': crisisLevel.name,
    'isOverdraftEnabled': isOverdraftEnabled,
    'forceNoAvailableFinancing': forceNoAvailableFinancing,
    'loans': loans.map((l) => l.toJson()).toList(),
    'pendingHires': pendingHires.map((h) => h.toJson()).toList(),
    'nextEmployeeId': nextEmployeeId,
    'equipment': equipment.map((e) => e.toJson()).toList(),
    'monthlyReports': monthlyReports.map((r) => r.toJson()).toList(),
    'monthlyProduced': monthlyProduced,
    'monthlySold': monthlySold,
    'monthlySpoiled': monthlySpoiled,
    if (monthlyProducedByProduct.isNotEmpty)
      'monthlyProducedByProduct': Map.fromEntries(
        monthlyProducedByProduct.entries.toList()
          ..sort((a, b) => a.key.compareTo(b.key)),
      ),
    if (monthlySoldByProduct.isNotEmpty)
      'monthlySoldByProduct': Map.fromEntries(
        monthlySoldByProduct.entries.toList()
          ..sort((a, b) => a.key.compareTo(b.key)),
      ),
    if (monthlyRevenueNetByProduct.isNotEmpty)
      'monthlyRevenueNetByProduct': Map.fromEntries(
        (monthlyRevenueNetByProduct.entries.toList()
              ..sort((a, b) => a.key.compareTo(b.key)))
            .map((e) => MapEntry(e.key, e.value.kopecks)),
      ),
    if (monthlyVariableCostByProduct.isNotEmpty)
      'monthlyVariableCostByProduct': Map.fromEntries(
        (monthlyVariableCostByProduct.entries.toList()
              ..sort((a, b) => a.key.compareTo(b.key)))
            .map((e) => MapEntry(e.key, e.value.kopecks)),
      ),
    'nextOrderId': _nextOrderId,
    if (materialPriceMultipliers.isNotEmpty)
      'materialPriceMultipliers': materialPriceMultipliers,
    if (switchedSuppliers.isNotEmpty) 'switchedSuppliers': switchedSuppliers,
    if (extraSupplierDeferralDays.isNotEmpty)
      'extraSupplierDeferralDays': extraSupplierDeferralDays,
    if (demandMultipliers.isNotEmpty) 'demandMultipliers': demandMultipliers,
    if (elasticityMultipliers.isNotEmpty)
      'elasticityMultipliers': elasticityMultipliers,
    if (equipmentCapacityMultipliers.isNotEmpty)
      'equipmentCapacityMultipliers': equipmentCapacityMultipliers,
    if (equipmentMaintenanceEnabled.isNotEmpty)
      'equipmentMaintenanceEnabled': equipmentMaintenanceEnabled,
    if (energyIntensityMultipliers.isNotEmpty)
      'energyIntensityMultipliers': energyIntensityMultipliers,
    if (tariffMultipliers.isNotEmpty) 'tariffMultipliers': tariffMultipliers,
    if (laborCapacityBonuses.isNotEmpty)
      'laborCapacityBonuses': laborCapacityBonuses,
    if (activeContracts.isNotEmpty)
      'activeContracts': activeContracts.map((c) => c.toJson()).toList(),
    if (refinancingRateModifier != 0.0)
      'refinancingRateModifier': refinancingRateModifier,
    if (overdraftRateModifier != 0.0)
      'overdraftRateModifier': overdraftRateModifier,
    if (newLoansRateModifier != 0.0)
      'newLoansRateModifier': newLoansRateModifier,
    if (extraRecurringExpenses.isNotEmpty)
      'extraRecurringExpenses': extraRecurringExpenses
          .map((e) => e.toJson())
          .toList(),
    if (eventProbabilityModifiers.isNotEmpty)
      'eventProbabilityModifiers': eventProbabilityModifiers,
    'dailyOvenCapacity': dailyOvenCapacity,
    'dailyLaborLimitMinutes': dailyLaborLimitMinutes,
    'inflationMultiplier': inflationMultiplier,
    'laborProductivityMultiplier': laborProductivityMultiplier,
    if (eveningDiscountPercent != 0.0)
      'eveningDiscountPercent': eveningDiscountPercent,
    if (consecutiveStockoutDays != 0)
      'consecutiveStockoutDays': consecutiveStockoutDays,
    if (sanitationScore != 1.0) 'sanitationScore': sanitationScore,
    if (dailyUnmetDemand.isNotEmpty)
      'dailyUnmetDemand': Map.fromEntries(
        dailyUnmetDemand.entries.toList()
          ..sort((a, b) => a.key.compareTo(b.key)),
      ),
    if (dailyEveningDiscountSales.isNotEmpty)
      'dailyEveningDiscountSales': Map.fromEntries(
        dailyEveningDiscountSales.entries.toList()
          ..sort((a, b) => a.key.compareTo(b.key)),
      ),
    if (weatherToday != WeatherType.normal) 'weatherToday': weatherToday.name,
    if (materialLots.isNotEmpty)
      'materialLots': materialLots.map((l) => l.toJson()).toList(),
    if (bakerFatigue != 0.0) 'bakerFatigue': bakerFatigue,
    if (dailyDefectQty.isNotEmpty)
      'dailyDefectQty': Map.fromEntries(
        dailyDefectQty.entries.toList()..sort((a, b) => a.key.compareTo(b.key)),
      ),
    if (supplierPrepayPenaltyUntilDay.isNotEmpty)
      'supplierPrepayPenaltyUntilDay': Map.fromEntries(
        supplierPrepayPenaltyUntilDay.entries.toList()
          ..sort((a, b) => a.key.compareTo(b.key)),
      ),
    if (activeCaseId != null) 'activeCaseId': activeCaseId,
    if (premises.isNotEmpty)
      'premises': premises.map((p) => p.toJson()).toList(),
    if (pendingInvestments.isNotEmpty)
      'pendingInvestments': pendingInvestments.map((i) => i.toJson()).toList(),
  };

  factory Enterprise.fromJson(
    Map<String, dynamic> json, {
    BakeryPreset? preset,
  }) {
    final effectivePreset =
        preset ?? EnterprisesCatalog.presetById(json['presetId'] as String?);
    final settings = SimSettings.fromJson(
      json['settings'] as Map<String, dynamic>? ?? const {},
    );
    final ledger = Ledger.fromJson(
      json['ledger'] as Map<String, dynamic>? ?? const {},
    );

    final matStock = <String, double>{};
    final rawMat = json['materialStock'] as Map<String, dynamic>? ?? const {};
    for (final e in rawMat.entries) {
      matStock[e.key] = (e.value as num).toDouble();
    }

    final matBookValue = <String, Money>{};
    final rawMatBook =
        json['materialBookValue'] as Map<String, dynamic>? ?? const {};
    for (final e in rawMatBook.entries) {
      matBookValue[e.key] = Money(e.value as int);
    }

    final prodStock = <String, int>{};
    final rawProd =
        json['finishedGoodsStock'] as Map<String, dynamic>? ?? const {};
    for (final e in rawProd.entries) {
      prodStock[e.key] = e.value as int;
    }

    final prodBookValue = <String, Money>{};
    final rawProdBook =
        json['finishedGoodsBookValue'] as Map<String, dynamic>? ?? const {};
    for (final e in rawProdBook.entries) {
      prodBookValue[e.key] = Money(e.value as int);
    }

    final eqCond = <String, double>{};
    final rawEq =
        json['equipmentCondition'] as Map<String, dynamic>? ?? const {};
    for (final e in rawEq.entries) {
      eqCond[e.key] = (e.value as num).toDouble();
    }

    final broken = (json['brokenEquipment'] as List<dynamic>? ?? const [])
        .cast<String>()
        .toSet();

    final repairDays = <String, int>{};
    final rawRepair =
        json['equipmentRepairDays'] as Map<String, dynamic>? ?? const {};
    for (final e in rawRepair.entries) {
      repairDays[e.key] = e.value as int;
    }

    final prodPlan = <String, int>{};
    final rawPlan = json['productionPlan'] as Map<String, dynamic>? ?? const {};
    for (final e in rawPlan.entries) {
      prodPlan[e.key] = e.value as int;
    }

    final lastProd = <String, int>{};
    final rawLast =
        json['lastDailyProduction'] as Map<String, dynamic>? ?? const {};
    for (final e in rawLast.entries) {
      lastProd[e.key] = e.value as int;
    }

    final retPrices = <String, Money>{};
    final rawPrices = json['retailPrices'] as Map<String, dynamic>? ?? const {};
    for (final e in rawPrices.entries) {
      retPrices[e.key] = Money(e.value as int);
    }

    final dDemand = <String, int>{};
    final rawDemand = json['dailyDemand'] as Map<String, dynamic>? ?? const {};
    for (final e in rawDemand.entries) {
      dDemand[e.key] = e.value as int;
    }

    final dSales = <String, int>{};
    final rawSales = json['dailySales'] as Map<String, dynamic>? ?? const {};
    for (final e in rawSales.entries) {
      dSales[e.key] = e.value as int;
    }

    final dSpoilage = <String, int>{};
    final rawSpoil = json['dailySpoilage'] as Map<String, dynamic>? ?? const {};
    for (final e in rawSpoil.entries) {
      dSpoilage[e.key] = e.value as int;
    }

    final repCoeff = (json['reputationCoeff'] as num?)?.toDouble() ?? 1.0;

    final orderList = (json['orders'] as List<dynamic>? ?? const [])
        .map((item) => MaterialOrder.fromJson(item as Map<String, dynamic>))
        .toList();

    final obligationList = (json['obligations'] as List<dynamic>? ?? const [])
        .map((item) => Obligation.fromJson(item as Map<String, dynamic>))
        .toList();

    final cLevel = json.containsKey('crisisLevel')
        ? CrisisLevel.values.byName(json['crisisLevel'] as String)
        : CrisisLevel.none;

    final empList =
        (json['employees'] as List<dynamic>?)
            ?.map(
              (item) => EmployeeState.fromJson(item as Map<String, dynamic>),
            )
            .toList() ??
        effectivePreset.employees
            .expand(
              (c) => List.generate(
                c.count,
                (i) => EmployeeState(
                  id: '${c.position.toLowerCase()}_${i + 1}',
                  position: c.position,
                  monthlySalary: c.monthlySalary,
                  schedule: c.schedule,
                  departmentAccountCode: c.departmentAccountCode,
                ),
              ),
            )
            .toList();

    final monthlyReportsList =
        (json['monthlyReports'] as List<dynamic>? ?? const [])
            .map((item) => MonthlyReport.fromJson(item as Map<String, dynamic>))
            .toList();

    final matPriceMultipliers = <String, double>{};
    if (json.containsKey('materialPriceMultipliers')) {
      for (final e
          in (json['materialPriceMultipliers'] as Map<String, dynamic>)
              .entries) {
        matPriceMultipliers[e.key] = (e.value as num).toDouble();
      }
    }

    final swSuppliers = <String, String>{};
    if (json.containsKey('switchedSuppliers')) {
      for (final e
          in (json['switchedSuppliers'] as Map<String, dynamic>).entries) {
        swSuppliers[e.key] = e.value as String;
      }
    }

    final extraDefDays = <String, int>{};
    if (json.containsKey('extraSupplierDeferralDays')) {
      for (final e
          in (json['extraSupplierDeferralDays'] as Map<String, dynamic>)
              .entries) {
        extraDefDays[e.key] = e.value as int;
      }
    }

    final dMultipliers = <String, double>{};
    if (json.containsKey('demandMultipliers')) {
      for (final e
          in (json['demandMultipliers'] as Map<String, dynamic>).entries) {
        dMultipliers[e.key] = (e.value as num).toDouble();
      }
    }

    final elMultipliers = <String, double>{};
    if (json.containsKey('elasticityMultipliers')) {
      for (final e
          in (json['elasticityMultipliers'] as Map<String, dynamic>).entries) {
        elMultipliers[e.key] = (e.value as num).toDouble();
      }
    }

    final eqCapMultipliers = <String, double>{};
    if (json.containsKey('equipmentCapacityMultipliers')) {
      for (final e
          in (json['equipmentCapacityMultipliers'] as Map<String, dynamic>)
              .entries) {
        eqCapMultipliers[e.key] = (e.value as num).toDouble();
      }
    }

    final eqMaintEnabled = <String, bool>{};
    if (json.containsKey('equipmentMaintenanceEnabled')) {
      for (final e
          in (json['equipmentMaintenanceEnabled'] as Map<String, dynamic>)
              .entries) {
        eqMaintEnabled[e.key] = e.value as bool;
      }
    }

    final energyIntensityMult = <String, double>{};
    if (json.containsKey('energyIntensityMultipliers')) {
      for (final e
          in (json['energyIntensityMultipliers'] as Map<String, dynamic>)
              .entries) {
        energyIntensityMult[e.key] = (e.value as num).toDouble();
      }
    }

    final tMultipliers = <String, double>{};
    if (json.containsKey('tariffMultipliers')) {
      for (final e
          in (json['tariffMultipliers'] as Map<String, dynamic>).entries) {
        tMultipliers[e.key] = (e.value as num).toDouble();
      }
    }

    final laborCapBonuses = <String, double>{};
    if (json.containsKey('laborCapacityBonuses')) {
      for (final e
          in (json['laborCapacityBonuses'] as Map<String, dynamic>).entries) {
        laborCapBonuses[e.key] = (e.value as num).toDouble();
      }
    }

    final activeContractList =
        (json['activeContracts'] as List<dynamic>? ?? const [])
            .map(
              (item) => ActiveContract.fromJson(item as Map<String, dynamic>),
            )
            .toList();

    final refRateMod =
        (json['refinancingRateModifier'] as num?)?.toDouble() ?? 0.0;
    final overdraftRateMod =
        (json['overdraftRateModifier'] as num?)?.toDouble() ?? 0.0;
    final newLoansRateMod =
        (json['newLoansRateModifier'] as num?)?.toDouble() ?? 0.0;

    final extraRecExpenses =
        (json['extraRecurringExpenses'] as List<dynamic>? ?? const [])
            .map(
              (item) => RecurringExpense.fromJson(item as Map<String, dynamic>),
            )
            .toList();

    final eventProbMods = <String, double>{};
    if (json.containsKey('eventProbabilityModifiers')) {
      for (final e
          in (json['eventProbabilityModifiers'] as Map<String, dynamic>)
              .entries) {
        eventProbMods[e.key] = (e.value as num).toDouble();
      }
    }

    final loansList = json.containsKey('loans')
        ? (json['loans'] as List<dynamic>)
              .map((item) => LoanState.fromJson(item as Map<String, dynamic>))
              .toList()
        : null;

    final pendingHiresList = json.containsKey('pendingHires')
        ? (json['pendingHires'] as List<dynamic>)
              .map((item) => PendingHire.fromJson(item as Map<String, dynamic>))
              .toList()
        : null;

    final equipmentList = json.containsKey('equipment')
        ? (json['equipment'] as List<dynamic>)
              .map(
                (item) => EquipmentState.fromJson(item as Map<String, dynamic>),
              )
              .toList()
        : null;

    final nextEmpId = json['nextEmployeeId'] as int? ?? 1;

    final rulesMap = <String, SupplyRule>{};
    if (json.containsKey('supplyRules')) {
      final raw = json['supplyRules'] as Map<String, dynamic>;
      for (final entry in raw.entries) {
        rulesMap[entry.key] = SupplyRule.fromJson(
          entry.value as Map<String, dynamic>,
        );
      }
    }

    final monthlyProducedByProd = <String, int>{};
    if (json.containsKey('monthlyProducedByProduct')) {
      for (final e
          in (json['monthlyProducedByProduct'] as Map<String, dynamic>)
              .entries) {
        monthlyProducedByProd[e.key] = e.value as int;
      }
    }

    final monthlySoldByProd = <String, int>{};
    if (json.containsKey('monthlySoldByProduct')) {
      for (final e
          in (json['monthlySoldByProduct'] as Map<String, dynamic>).entries) {
        monthlySoldByProd[e.key] = e.value as int;
      }
    }

    final monthlyRevNetByProd = <String, Money>{};
    if (json.containsKey('monthlyRevenueNetByProduct')) {
      for (final e
          in (json['monthlyRevenueNetByProduct'] as Map<String, dynamic>)
              .entries) {
        monthlyRevNetByProd[e.key] = Money(e.value as int);
      }
    }

    final monthlyVarCostByProd = <String, Money>{};
    if (json.containsKey('monthlyVariableCostByProduct')) {
      for (final e
          in (json['monthlyVariableCostByProduct'] as Map<String, dynamic>)
              .entries) {
        monthlyVarCostByProd[e.key] = Money(e.value as int);
      }
    }

    final repairTargetCond = <String, double>{};
    if (json.containsKey('equipmentRepairTargetCondition')) {
      for (final e
          in (json['equipmentRepairTargetCondition'] as Map<String, dynamic>)
              .entries) {
        repairTargetCond[e.key] = (e.value as num).toDouble();
      }
    }

    final enterprise = Enterprise(
      currentDate: SimDate.fromJson(json['currentDate']),
      dayIndex: json['dayIndex'] as int? ?? 0,
      settings: settings,
      preset: effectivePreset,
      ledger: ledger,
      materialStock: matStock,
      materialBookValue: matBookValue,
      finishedGoodsStock: prodStock,
      finishedGoodsBookValue: prodBookValue,
      equipmentCondition: eqCond,
      brokenEquipment: broken,
      equipmentRepairDays: repairDays,
      equipmentRepairTargetCondition: repairTargetCond,
      productionPlan: prodPlan,
      lastDailyProduction: lastProd,
      retailPrices: retPrices,
      dailyDemand: dDemand,
      dailySales: dSales,
      dailySpoilage: dSpoilage,
      reputationCoeff: repCoeff,
      orders: orderList,
      isAutoOrderEnabled: json['isAutoOrderEnabled'] as bool? ?? true,
      supplyRules: rulesMap,
      employees: empList,
      loans: loansList,
      pendingHires: pendingHiresList,
      nextEmployeeId: nextEmpId,
      equipment: equipmentList,
      cumulativeYearlyIncomeTaxAccrued: Money(
        json['cumulativeYearlyIncomeTaxAccrued'] as int? ?? 0,
      ),
      accumulatedLossCarryforward: Money(
        json['accumulatedLossCarryforward'] as int? ?? 0,
      ),
      vatPayableForClosedPeriod: Money(
        json['vatPayableForClosedPeriod'] as int? ?? 0,
      ),
      incomeTaxPayableForClosedPeriod: Money(
        json['incomeTaxPayableForClosedPeriod'] as int? ?? 0,
      ),
      accruedVariableElectricity: Money(
        json['accruedVariableElectricity'] as int? ?? 0,
      ),
      payableVariableElectricity: Money(
        json['payableVariableElectricity'] as int? ?? 0,
      ),
      loanPrincipal: json.containsKey('loanPrincipal')
          ? Money(json['loanPrincipal'] as int)
          : effectivePreset.loanAmount,
      loanPaymentsMade: json['loanPaymentsMade'] as int? ?? 0,
      dailyLoanInterest: Money(json['dailyLoanInterest'] as int? ?? 0),
      accumulatedLoanInterest: Money(
        json['accumulatedLoanInterest'] as int? ?? 0,
      ),
      accumulatedLoanPrincipalRepaid: Money(
        json['accumulatedLoanPrincipalRepaid'] as int? ?? 0,
      ),
      areFixedExpensesEnabled: json['areFixedExpensesEnabled'] as bool? ?? true,
      obligations: obligationList,
      crisisLevel: cLevel,
      isOverdraftEnabled: json['isOverdraftEnabled'] as bool? ?? false,
      forceNoAvailableFinancing:
          json['forceNoAvailableFinancing'] as bool? ?? false,
      monthlyReports: monthlyReportsList,
      monthlyProduced: json['monthlyProduced'] as int? ?? 0,
      monthlySold: json['monthlySold'] as int? ?? 0,
      monthlySpoiled: json['monthlySpoiled'] as int? ?? 0,
      monthlyProducedByProduct: monthlyProducedByProd,
      monthlySoldByProduct: monthlySoldByProd,
      monthlyRevenueNetByProduct: monthlyRevNetByProd,
      monthlyVariableCostByProduct: monthlyVarCostByProd,
      materialPriceMultipliers: matPriceMultipliers,
      switchedSuppliers: swSuppliers,
      extraSupplierDeferralDays: extraDefDays,
      demandMultipliers: dMultipliers,
      elasticityMultipliers: elMultipliers,
      equipmentCapacityMultipliers: eqCapMultipliers,
      equipmentMaintenanceEnabled: eqMaintEnabled,
      energyIntensityMultipliers: energyIntensityMult,
      tariffMultipliers: tMultipliers,
      laborCapacityBonuses: laborCapBonuses,
      activeContracts: activeContractList,
      refinancingRateModifier: refRateMod,
      overdraftRateModifier: overdraftRateMod,
      newLoansRateModifier: newLoansRateMod,
      extraRecurringExpenses: extraRecExpenses,
      eventProbabilityModifiers: eventProbMods,
      dailyOvenCapacity:
          (json['dailyOvenCapacity'] as num?)?.toDouble() ?? 660.0,
      dailyLaborLimitMinutes:
          (json['dailyLaborLimitMinutes'] as num?)?.toDouble() ?? 1320.0,
      inflationMultiplier:
          (json['inflationMultiplier'] as num?)?.toDouble() ?? 1.0,
      laborProductivityMultiplier:
          (json['laborProductivityMultiplier'] as num?)?.toDouble() ?? 1.0,
      eveningDiscountPercent:
          (json['eveningDiscountPercent'] as num?)?.toDouble() ?? 0.0,
      consecutiveStockoutDays: json['consecutiveStockoutDays'] as int? ?? 0,
      sanitationScore: (json['sanitationScore'] as num?)?.toDouble() ?? 1.0,
      dailyUnmetDemand: _parseIntMap(json['dailyUnmetDemand']),
      dailyEveningDiscountSales: _parseIntMap(
        json['dailyEveningDiscountSales'],
      ),
      weatherToday: WeatherType.values.firstWhere(
        (w) => w.name == json['weatherToday'],
        orElse: () => WeatherType.normal,
      ),
      materialLots: (json['materialLots'] as List<dynamic>? ?? const [])
          .map((item) => MaterialLot.fromJson(item as Map<String, dynamic>))
          .toList(),
      bakerFatigue: (json['bakerFatigue'] as num?)?.toDouble() ?? 0.0,
      dailyDefectQty: _parseIntMap(json['dailyDefectQty']),
      supplierPrepayPenaltyUntilDay: _parseIntMap(
        json['supplierPrepayPenaltyUntilDay'],
      ),
      activeCaseId: json['activeCaseId'] as String?,
      premises: (json['premises'] as List<dynamic>? ?? const [])
          .map((item) => PremisesState.fromJson(item as Map<String, dynamic>))
          .toList(),
      pendingInvestments:
          (json['pendingInvestments'] as List<dynamic>? ?? const [])
              .map(
                (item) =>
                    PendingInvestment.fromJson(item as Map<String, dynamic>),
              )
              .toList(),
    );
    if (json.containsKey('nextOrderId')) {
      enterprise._nextOrderId = json['nextOrderId'] as int;
    }
    return enterprise;
  }

  static Map<String, int> _parseIntMap(Object? raw) {
    final map = <String, int>{};
    if (raw is Map<String, dynamic>) {
      for (final e in raw.entries) {
        map[e.key] = (e.value as num).toInt();
      }
    }
    return map;
  }
}
