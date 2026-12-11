import '../calendar.dart';
import '../model/supply_rule.dart';
import '../money.dart';

/// Базовый герметичный класс управленческих решений (ARCHITECTURE.md §3, §5).
sealed class Decision {
  /// Календарная дата принятия решения.
  final SimDate date;

  const Decision({required this.date});

  Map<String, dynamic> toJson();

  /// Десериализует решение по полю `type`.
  static Decision fromJson(Map<String, dynamic> json) {
    final type = json['type'] as String?;
    switch (type) {
      case 'ChangeSetting':
        return ChangeSetting.fromJson(json);
      case 'SetPrice':
        return SetPrice.fromJson(json);
      case 'SetProductionPlan':
        return SetProductionPlan.fromJson(json);
      case 'OrderMaterial':
        return OrderMaterial.fromJson(json);
      case 'ToggleAutoOrder':
        return ToggleAutoOrder.fromJson(json);
      case 'SetSupplyRule':
        return SetSupplyRule.fromJson(json);
      case 'HireEmployee':
        return HireEmployee.fromJson(json);
      case 'FireEmployee':
        return FireEmployee.fromJson(json);
      case 'RepairEquipment':
        return RepairEquipment.fromJson(json);
      case 'TakeLoan':
        return TakeLoan.fromJson(json);
      case 'RepayLoanEarly':
        return RepayLoanEarly.fromJson(json);
      case 'ApplyAnticrisisDecision':
        return ApplyAnticrisisDecision.fromJson(json);
      case 'SetEveningDiscount':
        return SetEveningDiscount.fromJson(json);
      case 'BuyEquipment':
        return BuyEquipment.fromJson(json);
      case 'ExpandPremises':
        return ExpandPremises.fromJson(json);
      case 'OpenBranch':
        return OpenBranch.fromJson(json);
      default:
        throw ArgumentError('Неизвестный тип решения: $type');
    }
  }
}

/// Решение об изменении настройки модели во время игры (ECONOMIC_MODEL.md §10).
class ChangeSetting extends Decision {
  final String path;
  final dynamic value;

  const ChangeSetting({
    required super.date,
    required this.path,
    required this.value,
  });

  @override
  Map<String, dynamic> toJson() => {
    'type': 'ChangeSetting',
    'date': date.toJson(),
    'path': path,
    'value': value,
  };

  factory ChangeSetting.fromJson(Map<String, dynamic> json) => ChangeSetting(
    date: SimDate.fromJson(json['date']),
    path: json['path'] as String,
    value: json['value'],
  );

  @override
  String toString() => 'ChangeSetting(date: $date, path: $path, value: $value)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ChangeSetting &&
          runtimeType == other.runtimeType &&
          date == other.date &&
          path == other.path &&
          value == other.value;

  @override
  int get hashCode => Object.hash(date, path, value);
}

/// Решение об изменении отпускной цены продукта с НДС (§11.1, T35).
class SetPrice extends Decision {
  final String productId;
  final Money price;

  const SetPrice({
    required super.date,
    required this.productId,
    required this.price,
  });

  @override
  Map<String, dynamic> toJson() => {
    'type': 'SetPrice',
    'date': date.toJson(),
    'productId': productId,
    'price': price.kopecks,
  };

  factory SetPrice.fromJson(Map<String, dynamic> json) => SetPrice(
    date: SimDate.fromJson(json['date']),
    productId: json['productId'] as String,
    price: Money(json['price'] as int),
  );

  @override
  String toString() =>
      'SetPrice(date: $date, product: $productId, price: $price)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SetPrice &&
          runtimeType == other.runtimeType &&
          date == other.date &&
          productId == other.productId &&
          price == other.price;

  @override
  int get hashCode => Object.hash(date, productId, price);
}

/// Решение об изменении суточного плана производства продукта (§11.1, T35).
class SetProductionPlan extends Decision {
  final String productId;
  final int dailyQuantity;

  const SetProductionPlan({
    required super.date,
    required this.productId,
    required this.dailyQuantity,
  });

  @override
  Map<String, dynamic> toJson() => {
    'type': 'SetProductionPlan',
    'date': date.toJson(),
    'productId': productId,
    'dailyQuantity': dailyQuantity,
  };

  factory SetProductionPlan.fromJson(Map<String, dynamic> json) =>
      SetProductionPlan(
        date: SimDate.fromJson(json['date']),
        productId: json['productId'] as String,
        dailyQuantity: json['dailyQuantity'] as int,
      );

  @override
  String toString() =>
      'SetProductionPlan(date: $date, product: $productId, qty: $dailyQuantity)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SetProductionPlan &&
          runtimeType == other.runtimeType &&
          date == other.date &&
          productId == other.productId &&
          dailyQuantity == other.dailyQuantity;

  @override
  int get hashCode => Object.hash(date, productId, dailyQuantity);
}

/// Решение о ручном заказе партии сырья у поставщика (§8, §11.3, T36).
class OrderMaterial extends Decision {
  final String materialId;
  final double quantity;
  final bool isUrgent;

  const OrderMaterial({
    required super.date,
    required this.materialId,
    required this.quantity,
    this.isUrgent = false,
  });

  @override
  Map<String, dynamic> toJson() => {
    'type': 'OrderMaterial',
    'date': date.toJson(),
    'materialId': materialId,
    'quantity': quantity,
    'isUrgent': isUrgent,
  };

  factory OrderMaterial.fromJson(Map<String, dynamic> json) => OrderMaterial(
    date: SimDate.fromJson(json['date']),
    materialId: json['materialId'] as String,
    quantity: (json['quantity'] as num).toDouble(),
    isUrgent: json['isUrgent'] as bool? ?? false,
  );

  @override
  String toString() =>
      'OrderMaterial(date: $date, material: $materialId, qty: $quantity, urgent: $isUrgent)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is OrderMaterial &&
          runtimeType == other.runtimeType &&
          date == other.date &&
          materialId == other.materialId &&
          quantity == other.quantity &&
          isUrgent == other.isUrgent;

  @override
  int get hashCode => Object.hash(date, materialId, quantity, isUrgent);
}

/// Решение о включении/выключении автозаказа сырья по ROP (§8, T36).
class ToggleAutoOrder extends Decision {
  final bool isEnabled;

  const ToggleAutoOrder({required super.date, required this.isEnabled});

  @override
  Map<String, dynamic> toJson() => {
    'type': 'ToggleAutoOrder',
    'date': date.toJson(),
    'isEnabled': isEnabled,
  };

  factory ToggleAutoOrder.fromJson(Map<String, dynamic> json) =>
      ToggleAutoOrder(
        date: SimDate.fromJson(json['date']),
        isEnabled: json['isEnabled'] as bool,
      );

  @override
  String toString() => 'ToggleAutoOrder(date: $date, enabled: $isEnabled)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ToggleAutoOrder &&
          runtimeType == other.runtimeType &&
          date == other.date &&
          isEnabled == other.isEnabled;

  @override
  int get hashCode => Object.hash(date, isEnabled);
}

/// Решение о настройке правила поставки сырья (U01).
class SetSupplyRule extends Decision {
  final SupplyRule rule;

  const SetSupplyRule({required super.date, required this.rule});

  @override
  Map<String, dynamic> toJson() => {
    'type': 'SetSupplyRule',
    'date': date.toJson(),
    'rule': rule.toJson(),
  };

  factory SetSupplyRule.fromJson(Map<String, dynamic> json) => SetSupplyRule(
    date: SimDate.fromJson(json['date']),
    rule: SupplyRule.fromJson(json['rule'] as Map<String, dynamic>),
  );

  @override
  String toString() => 'SetSupplyRule(date: $date, rule: $rule)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SetSupplyRule &&
          runtimeType == other.runtimeType &&
          date == other.date &&
          rule == other.rule;

  @override
  int get hashCode => Object.hash(date, rule);
}

/// Решение о найме сотрудника (§11.5, T36).
class HireEmployee extends Decision {
  final String position;
  final Money monthlySalary;
  final String? schedule;
  final String? departmentAccountCode;

  const HireEmployee({
    required super.date,
    required this.position,
    required this.monthlySalary,
    this.schedule,
    this.departmentAccountCode,
  });

  @override
  Map<String, dynamic> toJson() => {
    'type': 'HireEmployee',
    'date': date.toJson(),
    'position': position,
    'monthlySalary': monthlySalary.kopecks,
    if (schedule != null) 'schedule': schedule,
    if (departmentAccountCode != null)
      'departmentAccountCode': departmentAccountCode,
  };

  factory HireEmployee.fromJson(Map<String, dynamic> json) => HireEmployee(
    date: SimDate.fromJson(json['date']),
    position: json['position'] as String,
    monthlySalary: Money(json['monthlySalary'] as int),
    schedule: json['schedule'] as String?,
    departmentAccountCode: json['departmentAccountCode'] as String?,
  );

  @override
  String toString() =>
      'HireEmployee(date: $date, position: $position, salary: $monthlySalary)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is HireEmployee &&
          runtimeType == other.runtimeType &&
          date == other.date &&
          position == other.position &&
          monthlySalary == other.monthlySalary &&
          schedule == other.schedule &&
          departmentAccountCode == other.departmentAccountCode;

  @override
  int get hashCode => Object.hash(
    date,
    position,
    monthlySalary,
    schedule,
    departmentAccountCode,
  );
}

/// Решение об увольнении сотрудника (§11.5, T36).
class FireEmployee extends Decision {
  final String employeeId;

  const FireEmployee({required super.date, required this.employeeId});

  @override
  Map<String, dynamic> toJson() => {
    'type': 'FireEmployee',
    'date': date.toJson(),
    'employeeId': employeeId,
  };

  factory FireEmployee.fromJson(Map<String, dynamic> json) => FireEmployee(
    date: SimDate.fromJson(json['date']),
    employeeId: json['employeeId'] as String,
  );

  @override
  String toString() => 'FireEmployee(date: $date, id: $employeeId)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FireEmployee &&
          runtimeType == other.runtimeType &&
          date == other.date &&
          employeeId == other.employeeId;

  @override
  int get hashCode => Object.hash(date, employeeId);
}

/// Решение о ремонте или техобслуживании оборудования (§6, §11.4, T37).
class RepairEquipment extends Decision {
  final String equipmentId;

  const RepairEquipment({required super.date, required this.equipmentId});

  @override
  Map<String, dynamic> toJson() => {
    'type': 'RepairEquipment',
    'date': date.toJson(),
    'equipmentId': equipmentId,
  };

  factory RepairEquipment.fromJson(Map<String, dynamic> json) =>
      RepairEquipment(
        date: SimDate.fromJson(json['date']),
        equipmentId: json['equipmentId'] as String,
      );

  @override
  String toString() => 'RepairEquipment(date: $date, equipment: $equipmentId)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RepairEquipment &&
          runtimeType == other.runtimeType &&
          date == other.date &&
          equipmentId == other.equipmentId;

  @override
  int get hashCode => Object.hash(date, equipmentId);
}

/// Решение о получении банковского кредита (§11.6, T37).
class TakeLoan extends Decision {
  final Money amount;
  final int termMonths;
  final int annualRateBp;

  const TakeLoan({
    required super.date,
    required this.amount,
    required this.termMonths,
    required this.annualRateBp,
  });

  @override
  Map<String, dynamic> toJson() => {
    'type': 'TakeLoan',
    'date': date.toJson(),
    'amount': amount.kopecks,
    'termMonths': termMonths,
    'annualRateBp': annualRateBp,
  };

  factory TakeLoan.fromJson(Map<String, dynamic> json) => TakeLoan(
    date: SimDate.fromJson(json['date']),
    amount: Money(json['amount'] as int),
    termMonths: json['termMonths'] as int,
    annualRateBp: json['annualRateBp'] as int,
  );

  @override
  String toString() =>
      'TakeLoan(date: $date, amount: $amount, term: $termMonths мес, rate: ${annualRateBp / 100}%)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TakeLoan &&
          runtimeType == other.runtimeType &&
          date == other.date &&
          amount == other.amount &&
          termMonths == other.termMonths &&
          annualRateBp == other.annualRateBp;

  @override
  int get hashCode => Object.hash(date, amount, termMonths, annualRateBp);
}

/// Решение о досрочном погашении кредита (§11.6, T37).
class RepayLoanEarly extends Decision {
  final Money amount;

  const RepayLoanEarly({required super.date, required this.amount});

  @override
  Map<String, dynamic> toJson() => {
    'type': 'RepayLoanEarly',
    'date': date.toJson(),
    'amount': amount.kopecks,
  };

  factory RepayLoanEarly.fromJson(Map<String, dynamic> json) => RepayLoanEarly(
    date: SimDate.fromJson(json['date']),
    amount: Money(json['amount'] as int),
  );

  @override
  String toString() => 'RepayLoanEarly(date: $date, amount: $amount)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RepayLoanEarly &&
          runtimeType == other.runtimeType &&
          date == other.date &&
          amount == other.amount;

  @override
  int get hashCode => Object.hash(date, amount);
}

/// Решение о применении антикризисной меры (F06, макет N16).
class ApplyAnticrisisDecision extends Decision {
  final String measureId;

  const ApplyAnticrisisDecision({required super.date, required this.measureId});

  @override
  Map<String, dynamic> toJson() => {
    'type': 'ApplyAnticrisisDecision',
    'date': date.toJson(),
    'measureId': measureId,
  };

  factory ApplyAnticrisisDecision.fromJson(Map<String, dynamic> json) =>
      ApplyAnticrisisDecision(
        date: SimDate.fromJson(json['date']),
        measureId: json['measureId'] as String,
      );

  @override
  String toString() =>
      'ApplyAnticrisisDecision(date: $date, measureId: $measureId)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ApplyAnticrisisDecision &&
          runtimeType == other.runtimeType &&
          date == other.date &&
          measureId == other.measureId;

  @override
  int get hashCode => Object.hash(date, measureId);
}

/// Решение о вечерней уценке выпечки «после 18:00» (0%, 20%, 30%, 40%) (§3.6).
class SetEveningDiscount extends Decision {
  final double discountPercent;

  const SetEveningDiscount({
    required super.date,
    required this.discountPercent,
  });

  @override
  Map<String, dynamic> toJson() => {
    'type': 'SetEveningDiscount',
    'date': date.toJson(),
    'discountPercent': discountPercent,
  };

  factory SetEveningDiscount.fromJson(Map<String, dynamic> json) =>
      SetEveningDiscount(
        date: SimDate.fromJson(json['date']),
        discountPercent: (json['discountPercent'] as num).toDouble(),
      );

  @override
  String toString() =>
      'SetEveningDiscount(date: $date, discount: ${(discountPercent * 100).round()}%)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SetEveningDiscount &&
          runtimeType == other.runtimeType &&
          date == other.date &&
          discountPercent == other.discountPercent;

  @override
  int get hashCode => Object.hash(date, discountPercent);
}

/// Решение о покупке дополнительного оборудования из каталога развития.
class BuyEquipment extends Decision {
  final String catalogItemId;
  final bool useLoan;

  const BuyEquipment({
    required super.date,
    required this.catalogItemId,
    this.useLoan = false,
  });

  @override
  Map<String, dynamic> toJson() => {
    'type': 'BuyEquipment',
    'date': date.toJson(),
    'catalogItemId': catalogItemId,
    'useLoan': useLoan,
  };

  factory BuyEquipment.fromJson(Map<String, dynamic> json) => BuyEquipment(
    date: SimDate.fromJson(json['date']),
    catalogItemId: json['catalogItemId'] as String,
    useLoan: json['useLoan'] as bool? ?? false,
  );

  @override
  String toString() =>
      'BuyEquipment(date: $date, item: $catalogItemId, loan: $useLoan)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is BuyEquipment &&
          runtimeType == other.runtimeType &&
          date == other.date &&
          catalogItemId == other.catalogItemId &&
          useLoan == other.useLoan;

  @override
  int get hashCode => Object.hash(date, catalogItemId, useLoan);
}

/// Решение о расширении аренды или постройке собственного головного помещения.
class ExpandPremises extends Decision {
  final String optionId;
  final bool useLoan;

  const ExpandPremises({
    required super.date,
    required this.optionId,
    this.useLoan = false,
  });

  @override
  Map<String, dynamic> toJson() => {
    'type': 'ExpandPremises',
    'date': date.toJson(),
    'optionId': optionId,
    'useLoan': useLoan,
  };

  factory ExpandPremises.fromJson(Map<String, dynamic> json) => ExpandPremises(
    date: SimDate.fromJson(json['date']),
    optionId: json['optionId'] as String,
    useLoan: json['useLoan'] as bool? ?? false,
  );

  @override
  String toString() =>
      'ExpandPremises(date: $date, option: $optionId, loan: $useLoan)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ExpandPremises &&
          runtimeType == other.runtimeType &&
          date == other.date &&
          optionId == other.optionId &&
          useLoan == other.useLoan;

  @override
  int get hashCode => Object.hash(date, optionId, useLoan);
}

/// Решение об открытии нового филиала (в аренду или постройка) либо выкупе существующего филиала.
class OpenBranch extends Decision {
  final String optionId;
  final bool useLoan;

  /// Задаётся только для выкупа существующего арендованного филиала (`optionId == 'buyout_branch'`).
  final String? targetBranchId;

  const OpenBranch({
    required super.date,
    required this.optionId,
    this.useLoan = false,
    this.targetBranchId,
  });

  @override
  Map<String, dynamic> toJson() => {
    'type': 'OpenBranch',
    'date': date.toJson(),
    'optionId': optionId,
    'useLoan': useLoan,
    if (targetBranchId != null) 'targetBranchId': targetBranchId,
  };

  factory OpenBranch.fromJson(Map<String, dynamic> json) => OpenBranch(
    date: SimDate.fromJson(json['date']),
    optionId: json['optionId'] as String,
    useLoan: json['useLoan'] as bool? ?? false,
    targetBranchId: json['targetBranchId'] as String?,
  );

  @override
  String toString() =>
      'OpenBranch(date: $date, option: $optionId, loan: $useLoan, target: $targetBranchId)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is OpenBranch &&
          runtimeType == other.runtimeType &&
          date == other.date &&
          optionId == other.optionId &&
          useLoan == other.useLoan &&
          targetBranchId == other.targetBranchId;

  @override
  int get hashCode => Object.hash(date, optionId, useLoan, targetBranchId);
}
