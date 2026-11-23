import '../calendar.dart';
import '../money.dart';

/// Базовый запечатанный класс экономических эффектов событий (EVENTS.md §2).
///
/// Каждый эффект представляет собой чистые неизменяемые данные (DTO),
/// сериализуется в JSON и применяется движком через существующие механизмы
/// (проводки Ledger, параметры Enterprise, решения).
sealed class Effect {
  const Effect();

  Map<String, dynamic> toJson();

  factory Effect.fromJson(Map<String, dynamic> json) {
    final type = json['type'] as String;
    return switch (type) {
      'MaterialPriceChange' => MaterialPriceChange.fromJson(json),
      'SupplierSwitch' => SupplierSwitch.fromJson(json),
      'SupplierTermsChange' => SupplierTermsChange.fromJson(json),
      'DeliveryDelay' => DeliveryDelay.fromJson(json),
      'SpotPurchase' => SpotPurchase.fromJson(json),
      'DemandShift' => DemandShift.fromJson(json),
      'ElasticityShift' => ElasticityShift.fromJson(json),
      'ReputationChange' => ReputationChange.fromJson(json),
      'PriceChange' => PriceChange.fromJson(json),
      'PlanChange' => PlanChange.fromJson(json),
      'CapacityLoss' => CapacityLoss.fromJson(json),
      'RepairOrder' => RepairOrder.fromJson(json),
      'EquipmentPurchase' => EquipmentPurchase.fromJson(json),
      'EquipmentDisposal' => EquipmentDisposal.fromJson(json),
      'OneOffExpense' => OneOffExpense.fromJson(json),
      'RecurringExpense' => RecurringExpense.fromJson(json),
      'MaintenanceToggle' => MaintenanceToggle.fromJson(json),
      'EnergyIntensityChange' => EnergyIntensityChange.fromJson(json),
      'TariffChange' => TariffChange.fromJson(json),
      'EmployeeLeaves' => EmployeeLeaves.fromJson(json),
      'HireEmployeeEffect' => HireEmployeeEffect.fromJson(json),
      'SalaryChange' => SalaryChange.fromJson(json),
      'LaborCapacityBonus' => LaborCapacityBonus.fromJson(json),
      'ContractStart' => ContractStart.fromJson(json),
      'ContractPaymentDelay' => ContractPaymentDelay.fromJson(json),
      'ContractDiscountForEarlyPay' => ContractDiscountForEarlyPay.fromJson(
        json,
      ),
      'OverdraftOpen' => OverdraftOpen.fromJson(json),
      'LoanEarlyRepayment' => LoanEarlyRepayment.fromJson(json),
      'RateChange' => RateChange.fromJson(json),
      'EventProbabilityModifier' => EventProbabilityModifier.fromJson(json),
      'Note' => Note.fromJson(json),
      'RevertPlanChange' => RevertPlanChange.fromJson(json),
      _ => throw ArgumentError('Неизвестный тип эффекта: $type'),
    };
  }
}

// ============================================================================
// 1. Снабжение и материалы
// ============================================================================

/// Изменение закупочной цены материала для новых заказов.
class MaterialPriceChange extends Effect {
  final String materialId;
  final double percent;
  final bool permanent;
  final int? days;

  const MaterialPriceChange({
    required this.materialId,
    required this.percent,
    this.permanent = true,
    this.days,
  });

  @override
  Map<String, dynamic> toJson() => {
    'type': 'MaterialPriceChange',
    'materialId': materialId,
    'percent': percent,
    'permanent': permanent,
    if (days != null) 'days': days,
  };

  factory MaterialPriceChange.fromJson(Map<String, dynamic> json) =>
      MaterialPriceChange(
        materialId: json['materialId'] as String,
        percent: (json['percent'] as num).toDouble(),
        permanent: json['permanent'] as bool? ?? true,
        days: json['days'] as int?,
      );
}

/// Смена поставщика сырья (цена, срок поставки, отсрочка).
class SupplierSwitch extends Effect {
  final String materialId;
  final String supplierId;
  final double? priceChangePercent;
  final int? leadTimeDays;
  final int? deferralDays;

  const SupplierSwitch({
    required this.materialId,
    required this.supplierId,
    this.priceChangePercent,
    this.leadTimeDays,
    this.deferralDays,
  });

  @override
  Map<String, dynamic> toJson() => {
    'type': 'SupplierSwitch',
    'materialId': materialId,
    'supplierId': supplierId,
    if (priceChangePercent != null) 'priceChangePercent': priceChangePercent,
    if (leadTimeDays != null) 'leadTimeDays': leadTimeDays,
    if (deferralDays != null) 'deferralDays': deferralDays,
  };

  factory SupplierSwitch.fromJson(Map<String, dynamic> json) => SupplierSwitch(
    materialId: json['materialId'] as String,
    supplierId: json['supplierId'] as String,
    priceChangePercent: (json['priceChangePercent'] as num?)?.toDouble(),
    leadTimeDays: json['leadTimeDays'] as int?,
    deferralDays: json['deferralDays'] as int?,
  );
}

/// Временное изменение условий поставщика (дополнительная отсрочка).
class SupplierTermsChange extends Effect {
  final String supplierId;
  final int extraDeferralDays;
  final int? days;

  const SupplierTermsChange({
    required this.supplierId,
    required this.extraDeferralDays,
    this.days,
  });

  @override
  Map<String, dynamic> toJson() => {
    'type': 'SupplierTermsChange',
    'supplierId': supplierId,
    'extraDeferralDays': extraDeferralDays,
    if (days != null) 'days': days,
  };

  factory SupplierTermsChange.fromJson(Map<String, dynamic> json) =>
      SupplierTermsChange(
        supplierId: json['supplierId'] as String,
        extraDeferralDays: json['extraDeferralDays'] as int,
        days: json['days'] as int?,
      );
}

/// Задержка ожидаемой поставки на складе на N дней.
class DeliveryDelay extends Effect {
  final String materialId;
  final int days;

  const DeliveryDelay({required this.materialId, required this.days});

  @override
  Map<String, dynamic> toJson() => {
    'type': 'DeliveryDelay',
    'materialId': materialId,
    'days': days,
  };

  factory DeliveryDelay.fromJson(Map<String, dynamic> json) => DeliveryDelay(
    materialId: json['materialId'] as String,
    days: json['days'] as int,
  );
}

/// Немедленная спотовая закупка сырья (оприходование Дт 10/18 Кт 60 и оплата).
class SpotPurchase extends Effect {
  final String materialId;
  final double qty;
  final Money pricePerUnit;
  final bool prepay;
  final int vatRateBp;

  const SpotPurchase({
    required this.materialId,
    required this.qty,
    required this.pricePerUnit,
    this.prepay = true,
    this.vatRateBp = 2000, // 20%
  });

  @override
  Map<String, dynamic> toJson() => {
    'type': 'SpotPurchase',
    'materialId': materialId,
    'qty': qty,
    'pricePerUnit': pricePerUnit.kopecks,
    'prepay': prepay,
    'vatRateBp': vatRateBp,
  };

  factory SpotPurchase.fromJson(Map<String, dynamic> json) => SpotPurchase(
    materialId: json['materialId'] as String,
    qty: (json['qty'] as num).toDouble(),
    pricePerUnit: Money(json['pricePerUnit'] as int),
    prepay: json['prepay'] as bool? ?? true,
    vatRateBp: json['vatRateBp'] as int? ?? 2000,
  );
}

// ============================================================================
// 2. Спрос, цены и репутация
// ============================================================================

/// Сдвиг опорного спроса (множитель к базовому спросу).
class DemandShift extends Effect {
  final String? productId;
  final bool all;
  final double percent;
  final bool permanent;
  final int? days;

  const DemandShift({
    this.productId,
    this.all = false,
    required this.percent,
    this.permanent = true,
    this.days,
  });

  @override
  Map<String, dynamic> toJson() => {
    'type': 'DemandShift',
    if (productId != null) 'productId': productId,
    'all': all,
    'percent': percent,
    'permanent': permanent,
    if (days != null) 'days': days,
  };

  factory DemandShift.fromJson(Map<String, dynamic> json) => DemandShift(
    productId: json['productId'] as String?,
    all: json['all'] as bool? ?? false,
    percent: (json['percent'] as num).toDouble(),
    permanent: json['permanent'] as bool? ?? true,
    days: json['days'] as int?,
  );
}

/// Изменение коэффициента эластичности спроса по цене.
class ElasticityShift extends Effect {
  final String? productId;
  final bool all;
  final double factor;
  final bool permanent;
  final int? days;

  const ElasticityShift({
    this.productId,
    this.all = false,
    required this.factor,
    this.permanent = true,
    this.days,
  });

  @override
  Map<String, dynamic> toJson() => {
    'type': 'ElasticityShift',
    if (productId != null) 'productId': productId,
    'all': all,
    'factor': factor,
    'permanent': permanent,
    if (days != null) 'days': days,
  };

  factory ElasticityShift.fromJson(Map<String, dynamic> json) =>
      ElasticityShift(
        productId: json['productId'] as String?,
        all: json['all'] as bool? ?? false,
        factor: (json['factor'] as num).toDouble(),
        permanent: json['permanent'] as bool? ?? true,
        days: json['days'] as int?,
      );
}

/// Изменение коэффициента репутации предприятия Kрепутации (§7).
class ReputationChange extends Effect {
  final double delta;
  final int days;

  const ReputationChange({required this.delta, required this.days});

  @override
  Map<String, dynamic> toJson() => {
    'type': 'ReputationChange',
    'delta': delta,
    'days': days,
  };

  factory ReputationChange.fromJson(Map<String, dynamic> json) =>
      ReputationChange(
        delta: (json['delta'] as num).toDouble(),
        days: json['days'] as int,
      );
}

/// Изменение розничной цены продукции (SetPrice).
class PriceChange extends Effect {
  final String? productId;
  final bool all;
  final double percent;

  const PriceChange({this.productId, this.all = false, required this.percent});

  @override
  Map<String, dynamic> toJson() => {
    'type': 'PriceChange',
    if (productId != null) 'productId': productId,
    'all': all,
    'percent': percent,
  };

  factory PriceChange.fromJson(Map<String, dynamic> json) => PriceChange(
    productId: json['productId'] as String?,
    all: json['all'] as bool? ?? false,
    percent: (json['percent'] as num).toDouble(),
  );
}

/// Временное изменение производственного плана.
class PlanChange extends Effect {
  final String? productId;
  final bool all;
  final double percent;
  final int? days;

  const PlanChange({
    this.productId,
    this.all = false,
    required this.percent,
    this.days,
  });

  @override
  Map<String, dynamic> toJson() => {
    'type': 'PlanChange',
    if (productId != null) 'productId': productId,
    'all': all,
    'percent': percent,
    if (days != null) 'days': days,
  };

  factory PlanChange.fromJson(Map<String, dynamic> json) => PlanChange(
    productId: json['productId'] as String?,
    all: json['all'] as bool? ?? false,
    percent: (json['percent'] as num).toDouble(),
    days: json['days'] as int?,
  );
}

// ============================================================================
// 3. Оборудование и ремонт
// ============================================================================

/// Снижение производственной мощности оборудования.
class CapacityLoss extends Effect {
  final String equipmentId;
  final double percent;
  final int? days;

  const CapacityLoss({
    required this.equipmentId,
    required this.percent,
    this.days,
  });

  @override
  Map<String, dynamic> toJson() => {
    'type': 'CapacityLoss',
    'equipmentId': equipmentId,
    'percent': percent,
    if (days != null) 'days': days,
  };

  factory CapacityLoss.fromJson(Map<String, dynamic> json) => CapacityLoss(
    equipmentId: json['equipmentId'] as String,
    percent: (json['percent'] as num).toDouble(),
    days: json['days'] as int?,
  );
}

/// Заказ на ремонт оборудования (Дт 26/18 Кт 60, оплата Дт 60 Кт 51).
class RepairOrder extends Effect {
  final String equipmentId;
  final Money cost;
  final int vatRateBp;
  final int daysToFix;
  final double conditionAfter;

  const RepairOrder({
    required this.equipmentId,
    required this.cost,
    this.vatRateBp = 2000,
    required this.daysToFix,
    required this.conditionAfter,
  });

  @override
  Map<String, dynamic> toJson() => {
    'type': 'RepairOrder',
    'equipmentId': equipmentId,
    'cost': cost.kopecks,
    'vatRateBp': vatRateBp,
    'daysToFix': daysToFix,
    'conditionAfter': conditionAfter,
  };

  factory RepairOrder.fromJson(Map<String, dynamic> json) => RepairOrder(
    equipmentId: json['equipmentId'] as String,
    cost: Money(json['cost'] as int),
    vatRateBp: json['vatRateBp'] as int? ?? 2000,
    daysToFix: json['daysToFix'] as int,
    conditionAfter: (json['conditionAfter'] as num).toDouble(),
  );
}

/// Покупка нового объекта основных средств (Дт 08/18 Кт 60, ввод Дт 01 Кт 08).
class EquipmentPurchase extends Effect {
  final String spec;
  final Money price;
  final int vatRateBp;
  final bool prepay;

  const EquipmentPurchase({
    required this.spec,
    required this.price,
    this.vatRateBp = 2000,
    this.prepay = true,
  });

  @override
  Map<String, dynamic> toJson() => {
    'type': 'EquipmentPurchase',
    'spec': spec,
    'price': price.kopecks,
    'vatRateBp': vatRateBp,
    'prepay': prepay,
  };

  factory EquipmentPurchase.fromJson(Map<String, dynamic> json) =>
      EquipmentPurchase(
        spec: json['spec'] as String,
        price: Money(json['price'] as int),
        vatRateBp: json['vatRateBp'] as int? ?? 2000,
        prepay: json['prepay'] as bool? ?? true,
      );
}

/// Выбытие/продажа объекта основных средств (списание сч. 02/01, реализация через 91).
class EquipmentDisposal extends Effect {
  final String equipmentId;
  final Money salePriceGross;
  final int vatRateBp;

  const EquipmentDisposal({
    required this.equipmentId,
    required this.salePriceGross,
    this.vatRateBp = 2000,
  });

  @override
  Map<String, dynamic> toJson() => {
    'type': 'EquipmentDisposal',
    'equipmentId': equipmentId,
    'salePriceGross': salePriceGross.kopecks,
    'vatRateBp': vatRateBp,
  };

  factory EquipmentDisposal.fromJson(Map<String, dynamic> json) =>
      EquipmentDisposal(
        equipmentId: json['equipmentId'] as String,
        salePriceGross: Money(json['salePriceGross'] as int),
        vatRateBp: json['vatRateBp'] as int? ?? 2000,
      );
}

// ============================================================================
// 4. Расходы и тарифы
// ============================================================================

/// Разовый хозяйственный расход (Дт 26/44/18 Кт 60, оплата сразу).
class OneOffExpense extends Effect {
  final String category;
  final Money amount;
  final int vatRateBp;
  final bool prepay;

  const OneOffExpense({
    required this.category,
    required this.amount,
    this.vatRateBp = 2000,
    this.prepay = true,
  });

  @override
  Map<String, dynamic> toJson() => {
    'type': 'OneOffExpense',
    'category': category,
    'amount': amount.kopecks,
    'vatRateBp': vatRateBp,
    'prepay': prepay,
  };

  factory OneOffExpense.fromJson(Map<String, dynamic> json) => OneOffExpense(
    category: json['category'] as String,
    amount: Money(json['amount'] as int),
    vatRateBp: json['vatRateBp'] as int? ?? 2000,
    prepay: json['prepay'] as bool? ?? true,
  );
}

/// Новая регулярная статья расходов в календаре платежей.
class RecurringExpense extends Effect {
  final String category;
  final Money amountPerMonth;
  final int vatRateBp;
  final int dayOfMonth;
  final bool permanent;
  final int? months;

  const RecurringExpense({
    required this.category,
    required this.amountPerMonth,
    this.vatRateBp = 2000,
    required this.dayOfMonth,
    this.permanent = true,
    this.months,
  });

  @override
  Map<String, dynamic> toJson() => {
    'type': 'RecurringExpense',
    'category': category,
    'amountPerMonth': amountPerMonth.kopecks,
    'vatRateBp': vatRateBp,
    'dayOfMonth': dayOfMonth,
    'permanent': permanent,
    if (months != null) 'months': months,
  };

  factory RecurringExpense.fromJson(Map<String, dynamic> json) =>
      RecurringExpense(
        category: json['category'] as String,
        amountPerMonth: Money(json['amountPerMonth'] as int),
        vatRateBp: json['vatRateBp'] as int? ?? 2000,
        dayOfMonth: json['dayOfMonth'] as int,
        permanent: json['permanent'] as bool? ?? true,
        months: json['months'] as int?,
      );
}

/// Переключение планового регламентного ТО оборудования.
class MaintenanceToggle extends Effect {
  final String? equipmentId;
  final bool all;
  final bool enabled;
  final int? days;

  const MaintenanceToggle({
    this.equipmentId,
    this.all = false,
    required this.enabled,
    this.days,
  });

  @override
  Map<String, dynamic> toJson() => {
    'type': 'MaintenanceToggle',
    if (equipmentId != null) 'equipmentId': equipmentId,
    'all': all,
    'enabled': enabled,
    if (days != null) 'days': days,
  };

  factory MaintenanceToggle.fromJson(Map<String, dynamic> json) =>
      MaintenanceToggle(
        equipmentId: json['equipmentId'] as String?,
        all: json['all'] as bool? ?? false,
        enabled: json['enabled'] as bool,
        days: json['days'] as int?,
      );
}

/// Изменение нормы энергоёмкости продукции (кВт·ч на единицу).
class EnergyIntensityChange extends Effect {
  final String? productId;
  final bool all;
  final double percent;

  const EnergyIntensityChange({
    this.productId,
    this.all = false,
    required this.percent,
  });

  @override
  Map<String, dynamic> toJson() => {
    'type': 'EnergyIntensityChange',
    if (productId != null) 'productId': productId,
    'all': all,
    'percent': percent,
  };

  factory EnergyIntensityChange.fromJson(Map<String, dynamic> json) =>
      EnergyIntensityChange(
        productId: json['productId'] as String?,
        all: json['all'] as bool? ?? false,
        percent: (json['percent'] as num).toDouble(),
      );
}

/// Изменение тарифов на электроэнергию, аренду или коммунальные услуги.
class TariffChange extends Effect {
  final String tariff; // 'energy' | 'utilities' | 'rent'
  final double percent;
  final SimDate? effectiveDate;

  const TariffChange({
    required this.tariff,
    required this.percent,
    this.effectiveDate,
  });

  @override
  Map<String, dynamic> toJson() => {
    'type': 'TariffChange',
    'tariff': tariff,
    'percent': percent,
    if (effectiveDate != null) 'effectiveDate': effectiveDate!.toJson(),
  };

  factory TariffChange.fromJson(Map<String, dynamic> json) => TariffChange(
    tariff: json['tariff'] as String,
    percent: (json['percent'] as num).toDouble(),
    effectiveDate: json['effectiveDate'] != null
        ? SimDate.fromJson(json['effectiveDate'] as Map<String, dynamic>)
        : null,
  );
}

// ============================================================================
// 5. Персонал и оплата труда
// ============================================================================

/// Увольнение работника по собственному желанию.
class EmployeeLeaves extends Effect {
  final String roleId;
  final int count;

  const EmployeeLeaves({required this.roleId, this.count = 1});

  @override
  Map<String, dynamic> toJson() => {
    'type': 'EmployeeLeaves',
    'roleId': roleId,
    'count': count,
  };

  factory EmployeeLeaves.fromJson(Map<String, dynamic> json) => EmployeeLeaves(
    roleId: json['roleId'] as String,
    count: json['count'] as int? ?? 1,
  );
}

/// Наём нового сотрудника через кадровое решение.
class HireEmployeeEffect extends Effect {
  final String roleId;
  final Money salary;
  final int delayDays;
  final Money? recruitingCost;

  const HireEmployeeEffect({
    required this.roleId,
    required this.salary,
    this.delayDays = 7,
    this.recruitingCost,
  });

  @override
  Map<String, dynamic> toJson() => {
    'type': 'HireEmployeeEffect',
    'roleId': roleId,
    'salary': salary.kopecks,
    'delayDays': delayDays,
    if (recruitingCost != null) 'recruitingCost': recruitingCost!.kopecks,
  };

  factory HireEmployeeEffect.fromJson(Map<String, dynamic> json) =>
      HireEmployeeEffect(
        roleId: json['roleId'] as String,
        salary: Money(json['salary'] as int),
        delayDays: json['delayDays'] as int? ?? 7,
        recruitingCost: json['recruitingCost'] != null
            ? Money(json['recruitingCost'] as int)
            : null,
      );
}

/// Изменение оклада работников должности.
class SalaryChange extends Effect {
  final String roleId;
  final double percent;

  const SalaryChange({required this.roleId, required this.percent});

  @override
  Map<String, dynamic> toJson() => {
    'type': 'SalaryChange',
    'roleId': roleId,
    'percent': percent,
  };

  factory SalaryChange.fromJson(Map<String, dynamic> json) => SalaryChange(
    roleId: json['roleId'] as String,
    percent: (json['percent'] as num).toDouble(),
  );
}

/// Временный или постоянный бонус к лимиту труда (сверхурочная работа).
class LaborCapacityBonus extends Effect {
  final String roleId;
  final double percent;
  final bool permanent;
  final int? days;

  const LaborCapacityBonus({
    required this.roleId,
    required this.percent,
    this.permanent = false,
    this.days,
  });

  @override
  Map<String, dynamic> toJson() => {
    'type': 'LaborCapacityBonus',
    'roleId': roleId,
    'percent': percent,
    'permanent': permanent,
    if (days != null) 'days': days,
  };

  factory LaborCapacityBonus.fromJson(Map<String, dynamic> json) =>
      LaborCapacityBonus(
        roleId: json['roleId'] as String,
        percent: (json['percent'] as num).toDouble(),
        permanent: json['permanent'] as bool? ?? false,
        days: json['days'] as int?,
      );
}

// ============================================================================
// 6. Договоры B2B и оптовые заказы
// ============================================================================

/// Заключение B2B-договора поставки продукции.
class ContractStart extends Effect {
  final String contractId;
  final String productId;
  final int qtyPerDay;
  final Money priceNet;
  final int vatRateBp;
  final int days;
  final int paymentDelayDays;
  final double prepayPercent;

  const ContractStart({
    required this.contractId,
    required this.productId,
    required this.qtyPerDay,
    required this.priceNet,
    this.vatRateBp = 1000,
    required this.days,
    required this.paymentDelayDays,
    this.prepayPercent = 0.0,
  });

  @override
  Map<String, dynamic> toJson() => {
    'type': 'ContractStart',
    'contractId': contractId,
    'productId': productId,
    'qtyPerDay': qtyPerDay,
    'priceNet': priceNet.kopecks,
    'vatRateBp': vatRateBp,
    'days': days,
    'paymentDelayDays': paymentDelayDays,
    'prepayPercent': prepayPercent,
  };

  factory ContractStart.fromJson(Map<String, dynamic> json) => ContractStart(
    contractId: json['contractId'] as String,
    productId: json['productId'] as String,
    qtyPerDay: json['qtyPerDay'] as int,
    priceNet: Money(json['priceNet'] as int),
    vatRateBp: json['vatRateBp'] as int? ?? 1000,
    days: json['days'] as int,
    paymentDelayDays: json['paymentDelayDays'] as int,
    prepayPercent: (json['prepayPercent'] as num?)?.toDouble() ?? 0.0,
  );
}

/// Откат временного изменения плана производства к предыдущему значению.
class RevertPlanChange extends Effect {
  final Map<String, int> previousPlan;

  const RevertPlanChange({required this.previousPlan});

  @override
  Map<String, dynamic> toJson() => {
    'type': 'RevertPlanChange',
    'previousPlan': previousPlan,
  };

  factory RevertPlanChange.fromJson(Map<String, dynamic> json) =>
      RevertPlanChange(
        previousPlan: (json['previousPlan'] as Map<String, dynamic>).map(
          (k, v) => MapEntry(k, v as int),
        ),
      );
}

/// Перенос даты оплаты заказчиком по B2B-договору.
class ContractPaymentDelay extends Effect {
  final String contractId;
  final int days;

  const ContractPaymentDelay({required this.contractId, required this.days});

  @override
  Map<String, dynamic> toJson() => {
    'type': 'ContractPaymentDelay',
    'contractId': contractId,
    'days': days,
  };

  factory ContractPaymentDelay.fromJson(Map<String, dynamic> json) =>
      ContractPaymentDelay(
        contractId: json['contractId'] as String,
        days: json['days'] as int,
      );
}

/// Соглашение о досрочной оплате договора со скидкой.
class ContractDiscountForEarlyPay extends Effect {
  final String contractId;
  final double discountPercent;
  final int payInDays;

  const ContractDiscountForEarlyPay({
    required this.contractId,
    required this.discountPercent,
    required this.payInDays,
  });

  @override
  Map<String, dynamic> toJson() => {
    'type': 'ContractDiscountForEarlyPay',
    'contractId': contractId,
    'discountPercent': discountPercent,
    'payInDays': payInDays,
  };

  factory ContractDiscountForEarlyPay.fromJson(Map<String, dynamic> json) =>
      ContractDiscountForEarlyPay(
        contractId: json['contractId'] as String,
        discountPercent: (json['discountPercent'] as num).toDouble(),
        payInDays: json['payInDays'] as int,
      );
}

// ============================================================================
// 7. Финансы, кредиты и ставки
// ============================================================================

/// Подключение банковского овердрафта к счёту 51.
class OverdraftOpen extends Effect {
  final Money limit;
  final double ratePercent;

  const OverdraftOpen({required this.limit, required this.ratePercent});

  @override
  Map<String, dynamic> toJson() => {
    'type': 'OverdraftOpen',
    'limit': limit.kopecks,
    'ratePercent': ratePercent,
  };

  factory OverdraftOpen.fromJson(Map<String, dynamic> json) => OverdraftOpen(
    limit: Money(json['limit'] as int),
    ratePercent: (json['ratePercent'] as num).toDouble(),
  );
}

/// Частичное или полное досрочное погашение кредита.
class LoanEarlyRepayment extends Effect {
  final String? loanId;
  final Money amount;

  const LoanEarlyRepayment({this.loanId, required this.amount});

  @override
  Map<String, dynamic> toJson() => {
    'type': 'LoanEarlyRepayment',
    if (loanId != null) 'loanId': loanId,
    'amount': amount.kopecks,
  };

  factory LoanEarlyRepayment.fromJson(Map<String, dynamic> json) =>
      LoanEarlyRepayment(
        loanId: json['loanId'] as String?,
        amount: Money(json['amount'] as int),
      );
}

/// Изменение макроэкономических процентных ставок (рефинансирования, овердрафта, кредитов).
class RateChange extends Effect {
  final String target; // 'refinancing' | 'overdraft' | 'newLoans'
  final double deltaPp;

  const RateChange({required this.target, required this.deltaPp});

  @override
  Map<String, dynamic> toJson() => {
    'type': 'RateChange',
    'target': target,
    'deltaPp': deltaPp,
  };

  factory RateChange.fromJson(Map<String, dynamic> json) => RateChange(
    target: json['target'] as String,
    deltaPp: (json['deltaPp'] as num).toDouble(),
  );
}

// ============================================================================
// 8. Мета-эффекты и лента
// ============================================================================

/// Изменение вероятности наступления будущих событий (причинно-следственные связи).
class EventProbabilityModifier extends Effect {
  final String eventId;
  final double deltaP;
  final int? days;

  const EventProbabilityModifier({
    required this.eventId,
    required this.deltaP,
    this.days,
  });

  @override
  Map<String, dynamic> toJson() => {
    'type': 'EventProbabilityModifier',
    'eventId': eventId,
    'deltaP': deltaP,
    if (days != null) 'days': days,
  };

  factory EventProbabilityModifier.fromJson(Map<String, dynamic> json) =>
      EventProbabilityModifier(
        eventId: json['eventId'] as String,
        deltaP: (json['deltaP'] as num).toDouble(),
        days: json['days'] as int?,
      );
}

/// Информационная запись в ленту событий предприятия.
class Note extends Effect {
  final String text;

  const Note(this.text);

  @override
  Map<String, dynamic> toJson() => {'type': 'Note', 'text': text};

  factory Note.fromJson(Map<String, dynamic> json) =>
      Note(json['text'] as String);
}
