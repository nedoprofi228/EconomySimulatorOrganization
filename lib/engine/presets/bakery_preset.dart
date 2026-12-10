import '../calendar.dart';
import '../money.dart';

/// Описание готового продукта пекарни (§11.1).
class ProductConfig {
  final String id;
  final String name;
  final Money retailPriceWithVat;
  final int baseDemandDaily;
  final double priceElasticity;
  final double bakerTimeMinutes;
  final double ovenLoadingUnits;
  final int dailyProductionPlan;

  const ProductConfig({
    required this.id,
    required this.name,
    required this.retailPriceWithVat,
    required this.baseDemandDaily,
    required this.priceElasticity,
    required this.bakerTimeMinutes,
    required this.ovenLoadingUnits,
    required this.dailyProductionPlan,
  });
}

/// Описание сырья или упаковочного материала (§11.2, §11.3).
class MaterialConfig {
  final String id;
  final String name;
  final Money priceNet;
  final int vatRateBp;
  final String unit;
  final int deliveryDays;
  final bool isPrepayment;
  final int deferredPaymentDays;
  final double minBatch;
  final double initialStock;

  const MaterialConfig({
    required this.id,
    required this.name,
    required this.priceNet,
    required this.vatRateBp,
    required this.unit,
    required this.deliveryDays,
    required this.isPrepayment,
    required this.deferredPaymentDays,
    required this.minBatch,
    required this.initialStock,
  });

  /// Стоимость начального запаса сырья.
  Money get initialStockCost =>
      Money((initialStock * priceNet.kopecks).round());
}

/// Описание единицы оборудования пекарни (§11.4).
class EquipmentConfig {
  final String id;
  final String name;
  final Money cost;
  final int usefulLifeYears;
  final Money monthlyDepreciation;
  final String roleDescription;

  const EquipmentConfig({
    required this.id,
    required this.name,
    required this.cost,
    required this.usefulLifeYears,
    required this.monthlyDepreciation,
    required this.roleDescription,
  });
}

/// Описание должности персонала пекарни (§11.5).
class EmployeeConfig {
  final String position;
  final int count;
  final Money monthlySalary;
  final String schedule;
  final String departmentAccountCode;

  const EmployeeConfig({
    required this.position,
    required this.count,
    required this.monthlySalary,
    required this.schedule,
    required this.departmentAccountCode,
  });

  /// Суммарный месячный фонд оплаты труда по должности.
  Money get totalMonthlySalary => monthlySalary * count;
}

/// Постоянные ежемесячные расходы пекарни (§11.6).
class FixedExpenseConfig {
  final String name;
  final Money amountGross;
  final int vatRateBp;
  final int paymentDueDay;

  const FixedExpenseConfig({
    required this.name,
    required this.amountGross,
    required this.vatRateBp,
    required this.paymentDueDay,
  });
}

/// Пресет стартовых данных предприятия (по умолчанию — пекарня «ООО „Пекарня „Успех“» §11).
class BakeryPreset {
  /// Уникальный идентификатор пресета ('bakery_default', 'furniture_default', 'textile_default').
  final String presetId;

  /// Код отрасли ('bakery', 'furniture', 'textile').
  final String industry;

  /// Базовая суточная мощность ключевого оборудования (усл. ед./день).
  final double baseMachineCapacity;

  /// ID ключевого оборудования мощности (например, 'oven', 'cnc_saw', 'sewing_line').
  final String primaryMachineId;

  /// Подпись загрузки ключевого оборудования в UI.
  final String primaryMachineLabel;

  /// Подпись загрузки основного производственного персонала в UI.
  final String primaryWorkerLabel;

  /// ID оборудования, поломка которого обнуляет выпуск.
  final List<String> criticalEquipmentIds;

  /// ID оборудования, поломка которого снижает мощность вдвое (null — отсутствует).
  final String? halfCapacityEquipmentId;

  /// Ключевые слова должностей основного производственного персонала.
  final List<String> productionRoleKeywords;

  /// Ключевые слова должностей персонала продаж/обслуживания.
  final List<String> salesRoleKeywords;

  /// Портится ли готовая продукция в конце дня (true для пекарни, false для мебели и одежды).
  final bool isFinishedGoodsPerishable;

  /// Базовая ставка НДС продукции в базисных пунктах (1000 = 10%, 2000 = 20%).
  final int productVatRateBp;

  /// Якорный товар (его дефицит >30% снижает спрос на остальные позиции; null — нет якорного товара).
  final String? anchorProductId;

  /// Отраслевые коэффициенты сезонности по номеру месяца (1..12). Если null — стандартные.
  final Map<int, double>? customSeasonality;

  final String enterpriseName;
  final String location;
  final int areaM2;
  final SimDate startDate;

  final List<ProductConfig> products;
  final List<MaterialConfig> materials;

  /// Нормы расхода материалов: [productId -> [materialId -> norm]].
  final Map<String, Map<String, double>> consumptionNorms;

  /// Стоимость электроэнергии на выпуск (0.30 Br/кВт·ч без НДС, НДС 20%).
  final Money variableElectricityPriceNet;
  final int variableElectricityVatBp;

  /// Норма расхода электроэнергии на выпуск (кВт·ч на единицу изделия).
  final Map<String, double> variableElectricityNorms;

  final List<EquipmentConfig> equipment;
  final List<EmployeeConfig> employees;
  final List<FixedExpenseConfig> fixedExpenses;

  // Финансы и стартовый баланс (§11.7)
  final Money initialCharterCapital;
  final Money initialCash;
  final Money loanAmount;
  final double loanAnnualRate;
  final int loanTermMonths;
  final Money loanMonthlyAnnuity;

  const BakeryPreset({
    this.presetId = 'bakery_default',
    this.industry = 'bakery',
    this.baseMachineCapacity = 660.0,
    this.primaryMachineId = 'oven',
    this.primaryMachineLabel = 'Загрузка печи',
    this.primaryWorkerLabel = 'Загрузка пекарей',
    this.criticalEquipmentIds = const ['oven', 'mixer'],
    this.halfCapacityEquipmentId = 'proofer',
    this.productionRoleKeywords = const ['пекарь', 'baker'],
    this.salesRoleKeywords = const ['кассир', 'cashier'],
    this.isFinishedGoodsPerishable = true,
    this.productVatRateBp = 1000,
    this.anchorProductId = 'baton',
    this.customSeasonality,
    required this.enterpriseName,
    required this.location,
    required this.areaM2,
    required this.startDate,
    required this.products,
    required this.materials,
    required this.consumptionNorms,
    required this.variableElectricityPriceNet,
    required this.variableElectricityVatBp,
    required this.variableElectricityNorms,
    required this.equipment,
    required this.employees,
    required this.fixedExpenses,
    required this.initialCharterCapital,
    required this.initialCash,
    required this.loanAmount,
    required this.loanAnnualRate,
    required this.loanTermMonths,
    required this.loanMonthlyAnnuity,
  });

  /// Создаёт копию пресета с возможностью переопределения отдельных полей.
  BakeryPreset copyWith({
    String? presetId,
    String? industry,
    double? baseMachineCapacity,
    String? primaryMachineId,
    String? primaryMachineLabel,
    String? primaryWorkerLabel,
    List<String>? criticalEquipmentIds,
    String? halfCapacityEquipmentId,
    List<String>? productionRoleKeywords,
    List<String>? salesRoleKeywords,
    bool? isFinishedGoodsPerishable,
    int? productVatRateBp,
    String? anchorProductId,
    Map<int, double>? customSeasonality,
    String? enterpriseName,
    String? location,
    int? areaM2,
    SimDate? startDate,
    List<ProductConfig>? products,
    List<MaterialConfig>? materials,
    Map<String, Map<String, double>>? consumptionNorms,
    Money? variableElectricityPriceNet,
    int? variableElectricityVatBp,
    Map<String, double>? variableElectricityNorms,
    List<EquipmentConfig>? equipment,
    List<EmployeeConfig>? employees,
    List<FixedExpenseConfig>? fixedExpenses,
    Money? initialCharterCapital,
    Money? initialCash,
    Money? loanAmount,
    double? loanAnnualRate,
    int? loanTermMonths,
    Money? loanMonthlyAnnuity,
  }) {
    return BakeryPreset(
      presetId: presetId ?? this.presetId,
      industry: industry ?? this.industry,
      baseMachineCapacity: baseMachineCapacity ?? this.baseMachineCapacity,
      primaryMachineId: primaryMachineId ?? this.primaryMachineId,
      primaryMachineLabel: primaryMachineLabel ?? this.primaryMachineLabel,
      primaryWorkerLabel: primaryWorkerLabel ?? this.primaryWorkerLabel,
      criticalEquipmentIds: criticalEquipmentIds ?? this.criticalEquipmentIds,
      halfCapacityEquipmentId:
          halfCapacityEquipmentId ?? this.halfCapacityEquipmentId,
      productionRoleKeywords:
          productionRoleKeywords ?? this.productionRoleKeywords,
      salesRoleKeywords: salesRoleKeywords ?? this.salesRoleKeywords,
      isFinishedGoodsPerishable:
          isFinishedGoodsPerishable ?? this.isFinishedGoodsPerishable,
      productVatRateBp: productVatRateBp ?? this.productVatRateBp,
      anchorProductId: anchorProductId ?? this.anchorProductId,
      customSeasonality: customSeasonality ?? this.customSeasonality,
      enterpriseName: enterpriseName ?? this.enterpriseName,
      location: location ?? this.location,
      areaM2: areaM2 ?? this.areaM2,
      startDate: startDate ?? this.startDate,
      products: products ?? this.products,
      materials: materials ?? this.materials,
      consumptionNorms: consumptionNorms ?? this.consumptionNorms,
      variableElectricityPriceNet:
          variableElectricityPriceNet ?? this.variableElectricityPriceNet,
      variableElectricityVatBp:
          variableElectricityVatBp ?? this.variableElectricityVatBp,
      variableElectricityNorms:
          variableElectricityNorms ?? this.variableElectricityNorms,
      equipment: equipment ?? this.equipment,
      employees: employees ?? this.employees,
      fixedExpenses: fixedExpenses ?? this.fixedExpenses,
      initialCharterCapital:
          initialCharterCapital ?? this.initialCharterCapital,
      initialCash: initialCash ?? this.initialCash,
      loanAmount: loanAmount ?? this.loanAmount,
      loanAnnualRate: loanAnnualRate ?? this.loanAnnualRate,
      loanTermMonths: loanTermMonths ?? this.loanTermMonths,
      loanMonthlyAnnuity: loanMonthlyAnnuity ?? this.loanMonthlyAnnuity,
    );
  }

  /// Создаёт эталонный пресет пекарни по ECONOMIC_MODEL.md §11.
  factory BakeryPreset.defaultPreset() {
    final products = const [
      ProductConfig(
        id: 'baton',
        name: 'Батон нарезной 400 г',
        retailPriceWithVat: Money(210), // 2.10 Br
        baseDemandDaily: 280,
        priceElasticity: -0.8,
        bakerTimeMinutes: 1.2,
        ovenLoadingUnits: 1.0,
        dailyProductionPlan: 295,
      ),
      ProductConfig(
        id: 'bun',
        name: 'Булочка с маком 100 г',
        retailPriceWithVat: Money(160), // 1.60 Br
        baseDemandDaily: 240,
        priceElasticity: -1.3,
        bakerTimeMinutes: 1.5,
        ovenLoadingUnits: 0.4,
        dailyProductionPlan: 250,
      ),
      ProductConfig(
        id: 'croissant',
        name: 'Круассан 70 г',
        retailPriceWithVat: Money(350), // 3.50 Br
        baseDemandDaily: 100,
        priceElasticity: -1.6,
        bakerTimeMinutes: 3.0,
        ovenLoadingUnits: 0.5,
        dailyProductionPlan: 105,
      ),
    ];

    final materials = const [
      MaterialConfig(
        id: 'flour',
        name: 'Мука пшеничная в/с, кг',
        priceNet: Money(115), // 1.15 Br
        vatRateBp: 1000, // 10%
        unit: 'кг',
        deliveryDays: 2,
        isPrepayment: false,
        deferredPaymentDays: 14,
        minBatch: 500,
        initialStock: 400, // 460.00 Br
      ),
      MaterialConfig(
        id: 'butter',
        name: 'Масло сливочное 82,5%, кг',
        priceNet: Money(1800), // 18.00 Br
        vatRateBp: 1000, // 10%
        unit: 'кг',
        deliveryDays: 1,
        isPrepayment: true,
        deferredPaymentDays: 0,
        minBatch: 20,
        initialStock: 20, // 360.00 Br
      ),
      MaterialConfig(
        id: 'sugar',
        name: 'Сахар, кг',
        priceNet: Money(190), // 1.90 Br
        vatRateBp: 1000, // 10%
        unit: 'кг',
        deliveryDays: 2,
        isPrepayment: false,
        deferredPaymentDays: 14,
        minBatch: 50,
        initialStock: 50, // 95.00 Br
      ),
      MaterialConfig(
        id: 'eggs',
        name: 'Яйцо, шт',
        priceNet: Money(28), // 0.28 Br
        vatRateBp: 1000, // 10%
        unit: 'шт',
        deliveryDays: 1,
        isPrepayment: false,
        deferredPaymentDays: 7,
        minBatch: 360,
        initialStock: 360, // 100.80 Br
      ),
      MaterialConfig(
        id: 'other_raw',
        name: 'Прочее сырьё (дрожжи, соль, мак), кг',
        priceNet: Money(600), // 6.00 Br
        vatRateBp: 2000, // 20%
        unit: 'кг',
        deliveryDays: 2,
        isPrepayment: false,
        deferredPaymentDays: 14,
        minBatch: 20,
        initialStock: 20, // 120.00 Br
      ),
      MaterialConfig(
        id: 'packaging',
        name: 'Упаковка, шт',
        priceNet: Money(6), // 0.06 Br
        vatRateBp: 2000, // 20%
        unit: 'шт',
        deliveryDays: 3,
        isPrepayment: false,
        deferredPaymentDays: 14,
        minBatch: 2000,
        initialStock: 2000, // 120.00 Br
      ),
    ];

    // Нормы расхода сырья на единицу продукции (§11.2)
    final consumptionNorms = {
      'baton': {
        'flour': 0.260,
        'butter': 0.005,
        'sugar': 0.010,
        'eggs': 0.0,
        'other_raw': 0.008,
        'packaging': 1.0,
      },
      'bun': {
        'flour': 0.060,
        'butter': 0.008,
        'sugar': 0.012,
        'eggs': 0.2,
        'other_raw': 0.006,
        'packaging': 1.0,
      },
      'croissant': {
        'flour': 0.035,
        'butter': 0.025,
        'sugar': 0.005,
        'eggs': 0.2,
        'other_raw': 0.003,
        'packaging': 1.0,
      },
    };

    final variableElectricityNorms = {
      'baton': 0.25,
      'bun': 0.08,
      'croissant': 0.10,
    };

    final equipment = const [
      EquipmentConfig(
        id: 'oven',
        name: 'Печь конвекционная',
        cost: Money(2800000), // 28 000 Br
        usefulLifeYears: 7,
        monthlyDepreciation: Money(33333), // 333.33 Br
        roleDescription: 'мощность 60 печных ед/ч × 11 ч = 660 ед/день',
      ),
      EquipmentConfig(
        id: 'mixer',
        name: 'Тестомес',
        cost: Money(1000000), // 10 000 Br
        usefulLifeYears: 5,
        monthlyDepreciation: Money(16667), // 166.67 Br
        roleDescription: 'без него выпуск 0',
      ),
      EquipmentConfig(
        id: 'proofer',
        name: 'Расстоечный шкаф',
        cost: Money(700000), // 7 000 Br
        usefulLifeYears: 5,
        monthlyDepreciation: Money(11667), // 116.67 Br
        roleDescription: 'при поломке мощность −50%',
      ),
      EquipmentConfig(
        id: 'fridge',
        name: 'Холодильное оборудование и витрина',
        cost: Money(1200000), // 12 000 Br
        usefulLifeYears: 5,
        monthlyDepreciation: Money(20000), // 200.00 Br
        roleDescription: 'при поломке — доп. списания',
      ),
      EquipmentConfig(
        id: 'furniture',
        name: 'Стеллажи, столы, мебель',
        cost: Money(800000), // 8 000 Br
        usefulLifeYears: 5,
        monthlyDepreciation: Money(13333), // 133.33 Br
        roleDescription: 'рабочие поверхности и хранение',
      ),
    ];

    final employees = const [
      EmployeeConfig(
        position: 'Пекарь',
        count: 4,
        monthlySalary: Money(150000), // 1 500 Br
        schedule: '2/2, по 2 на смене, 06:00–17:00',
        departmentAccountCode: '20',
      ),
      EmployeeConfig(
        position: 'Продавец-кассир',
        count: 2,
        monthlySalary: Money(130000), // 1 300 Br
        schedule: '2/2, 08:00–20:00',
        departmentAccountCode: '44',
      ),
      EmployeeConfig(
        position: 'Технолог-управляющий',
        count: 1,
        monthlySalary: Money(220000), // 2 200 Br
        schedule: '5/2',
        departmentAccountCode: '26',
      ),
      EmployeeConfig(
        position: 'Уборщик (0,5 ставки)',
        count: 1,
        monthlySalary: Money(60000), // 600 Br
        schedule: '5/2, по 4 ч',
        departmentAccountCode: '26',
      ),
    ];

    final fixedExpenses = const [
      FixedExpenseConfig(
        name: 'Аренда 100 м²',
        amountGross: Money(350000), // 3 500 Br с НДС (2 916.67 без НДС)
        vatRateBp: 2000,
        paymentDueDay: 5,
      ),
      FixedExpenseConfig(
        name: 'Коммунальные + базовая электроэнергия',
        amountGross: Money(132000), // 1 100 Br без НДС + 20% НДС = 1 320 Br
        vatRateBp: 2000,
        paymentDueDay: 15,
      ),
      FixedExpenseConfig(
        name: 'Бухгалтерия на аутсорсе',
        amountGross: Money(70000), // 700 Br без НДС
        vatRateBp: 0,
        paymentDueDay: 10,
      ),
      FixedExpenseConfig(
        name: 'Связь, касса, ПО, санобработка',
        amountGross: Money(48000), // 400 Br + 20% НДС = 480 Br
        vatRateBp: 2000,
        paymentDueDay: 10,
      ),
      FixedExpenseConfig(
        name: 'Маркетинг',
        amountGross: Money(36000), // 300 Br без НДС + 20% НДС = 360 Br
        vatRateBp: 2000,
        paymentDueDay: 1,
      ),
      FixedExpenseConfig(
        name: 'Плановое ТО оборудования',
        amountGross: Money(24000), // 200 Br без НДС + 20% НДС = 240 Br
        vatRateBp: 2000,
        paymentDueDay: 20,
      ),
    ];

    return BakeryPreset(
      enterpriseName: 'ООО «Пекарня „Успех“»',
      location: 'областной город РБ',
      areaM2: 100,
      startDate: const SimDate(2026, 1, 1),
      products: products,
      materials: materials,
      consumptionNorms: consumptionNorms,
      variableElectricityPriceNet: const Money(30), // 0.30 Br/кВт·ч
      variableElectricityVatBp: 2000, // 20%
      variableElectricityNorms: variableElectricityNorms,
      equipment: equipment,
      employees: employees,
      fixedExpenses: fixedExpenses,
      initialCharterCapital: const Money(5500000), // 55 000 Br
      initialCash: const Money(1874420), // 18 744.20 Br
      loanAmount: const Money(3000000), // 30 000 Br
      loanAnnualRate: 0.14, // 14%
      loanTermMonths: 36,
      loanMonthlyAnnuity: const Money(102533), // 1 025.33 Br
    );
  }

  /// Прямые переменные затраты на единицу продукции в рублях (§11.2).
  double directCostPerUnit(ProductConfig product) {
    var totalCost = 0.0;
    final norms = consumptionNorms[product.id] ?? {};
    for (final mat in materials) {
      final norm = norms[mat.id] ?? 0.0;
      totalCost += norm * mat.priceNet.toByn();
    }
    final elecNorm = variableElectricityNorms[product.id] ?? 0.0;
    totalCost += elecNorm * variableElectricityPriceNet.toByn();
    return totalCost;
  }

  /// Первоначальная стоимость основных средств (65 000 Br).
  Money get initialFixedAssets {
    var total = Money.zero;
    for (final eq in equipment) {
      total = total + eq.cost;
    }
    return total;
  }

  /// Первоначальная стоимость запасов материалов (1 255.80 Br).
  Money get initialMaterials {
    var total = Money.zero;
    for (final mat in materials) {
      total = total + mat.initialStockCost;
    }
    return total;
  }

  /// Стартовый уставный капитал (55 000 Br).
  Money get initialEquity => initialCharterCapital;

  /// Стартовый долг по кредиту (30 000 Br).
  Money get initialLoan => loanAmount;

  /// Суммарные активы на дату старта: ОС (65 000) + Материалы (1 255.80) + р/с (18 744.20) = 85 000 Br.
  Money get totalInitialAssets =>
      initialFixedAssets + initialMaterials + initialCash;

  /// Суммарные пассивы на дату старта: Капитал (55 000) + Кредит (30 000) = 85 000 Br.
  Money get totalInitialLiabilitiesAndEquity => initialEquity + initialLoan;

  /// Общая стоимость оборудования (65 000 Br).
  Money get totalEquipmentCost => initialFixedAssets;

  /// Общая ежемесячная амортизация оборудования (950.00 Br).
  Money get totalMonthlyDepreciation {
    var total = Money.zero;
    for (final eq in equipment) {
      total = total + eq.monthlyDepreciation;
    }
    return total;
  }

  /// Общая численность персонала (8 человек).
  int get totalHeadcount {
    var total = 0;
    for (final emp in employees) {
      total += emp.count;
    }
    return total;
  }

  /// Общий месячный ФОТ (11 400.00 Br).
  Money get totalMonthlyPayroll {
    var total = Money.zero;
    for (final emp in employees) {
      total = total + emp.totalMonthlySalary;
    }
    return total;
  }

  /// Создаёт копию пресета с новым стартовым остатком денег и сбалансированным капиталом.
  BakeryPreset withInitialCash(Money newInitialCash) {
    final delta = newInitialCash - initialCash;
    return copyWith(
      initialCharterCapital: initialCharterCapital + delta,
      initialCash: newInitialCash,
    );
  }
}
