import '../calendar.dart';
import '../money.dart';
import 'bakery_preset.dart';

/// Пресет «Мебельная фабрика „Лесной Мастер“» (средний уровень, Этап 2).
///
/// Экономические особенности:
/// - Высокая фондоёмкость (основные средства 132 000 Br, существенная амортизация).
/// - Готовая продукция НЕ портится (остаётся на складе ГП сч. 43 и замораживает оборотные средства).
/// - НДС на продукцию и все материалы — 20% (РБ).
abstract final class FurniturePreset {
  static const String presetId = 'furniture_default';

  static BakeryPreset create() {
    const products = [
      ProductConfig(
        id: 'table_oak',
        name: 'Стол обеденный',
        retailPriceWithVat: Money(42000), // 420.00 Br
        baseDemandDaily: 4,
        priceElasticity: -1.1,
        bakerTimeMinutes: 90.0,
        ovenLoadingUnits: 25.0,
        dailyProductionPlan: 4,
      ),
      ProductConfig(
        id: 'wardrobe',
        name: 'Шкаф-купе 2-дв.',
        retailPriceWithVat: Money(89000), // 890.00 Br
        baseDemandDaily: 2,
        priceElasticity: -1.4,
        bakerTimeMinutes: 165.0,
        ovenLoadingUnits: 45.0,
        dailyProductionPlan: 2,
      ),
      ProductConfig(
        id: 'chair_set',
        name: 'Стул деревянный',
        retailPriceWithVat: Money(13500), // 135.00 Br
        baseDemandDaily: 10,
        priceElasticity: -0.9,
        bakerTimeMinutes: 36.0,
        ovenLoadingUnits: 10.0,
        dailyProductionPlan: 10,
      ),
    ];

    const materials = [
      MaterialConfig(
        id: 'ldsp',
        name: 'ЛДСП 18 мм, м²',
        priceNet: Money(2800), // 28.00 Br
        vatRateBp: 2000,
        unit: 'м²',
        deliveryDays: 3,
        isPrepayment: false,
        deferredPaymentDays: 14,
        minBatch: 120,
        initialStock: 180, // 5 040.00 Br
      ),
      MaterialConfig(
        id: 'pine_wood',
        name: 'Массив сосны, м³',
        priceNet: Money(52000), // 520.00 Br
        vatRateBp: 2000,
        unit: 'м³',
        deliveryDays: 4,
        isPrepayment: false,
        deferredPaymentDays: 14,
        minBatch: 5,
        initialStock: 8, // 4 160.00 Br
      ),
      MaterialConfig(
        id: 'hardware',
        name: 'Мебельная фурнитура, компл.',
        priceNet: Money(1800), // 18.00 Br
        vatRateBp: 2000,
        unit: 'компл.',
        deliveryDays: 2,
        isPrepayment: true,
        deferredPaymentDays: 0,
        minBatch: 80,
        initialStock: 120, // 2 160.00 Br
      ),
      MaterialConfig(
        id: 'edge_glue',
        name: 'Кромка и клей, м.п.',
        priceNet: Money(250), // 2.50 Br
        vatRateBp: 2000,
        unit: 'м.п.',
        deliveryDays: 2,
        isPrepayment: false,
        deferredPaymentDays: 14,
        minBatch: 500,
        initialStock: 800, // 2 000.00 Br
      ),
      MaterialConfig(
        id: 'carton_pack',
        name: 'Гофроупаковка, компл.',
        priceNet: Money(450), // 4.50 Br
        vatRateBp: 2000,
        unit: 'компл.',
        deliveryDays: 3,
        isPrepayment: false,
        deferredPaymentDays: 14,
        minBatch: 200,
        initialStock: 300, // 1 350.00 Br
      ),
    ];

    final consumptionNorms = {
      'table_oak': {
        'ldsp': 2.2,
        'pine_wood': 0.08,
        'hardware': 1.5,
        'edge_glue': 8.0,
        'carton_pack': 1.0,
      },
      'wardrobe': {
        'ldsp': 7.5,
        'pine_wood': 0.05,
        'hardware': 4.5,
        'edge_glue': 22.0,
        'carton_pack': 2.0,
      },
      'chair_set': {
        'ldsp': 0.35,
        'pine_wood': 0.045,
        'hardware': 0.5,
        'edge_glue': 2.0,
        'carton_pack': 0.5,
      },
    };

    final variableElectricityNorms = {
      'table_oak': 12.0,
      'wardrobe': 24.0,
      'chair_set': 4.5,
    };

    const equipment = [
      EquipmentConfig(
        id: 'cnc_saw',
        name: 'Форматно-раскроечный станок ЧПУ',
        cost: Money(5400000), // 54 000 Br
        usefulLifeYears: 8,
        monthlyDepreciation: Money(56250), // 562.50 Br
        roleDescription: 'мощность раскроя 400 станко-ед/день',
      ),
      EquipmentConfig(
        id: 'edge_bander',
        name: 'Кромкооблицовочный станок',
        cost: Money(2800000), // 28 000 Br
        usefulLifeYears: 7,
        monthlyDepreciation: Money(33333), // 333.33 Br
        roleDescription: 'без него выпуск 0',
      ),
      EquipmentConfig(
        id: 'drilling_machine',
        name: 'Сверлильно-присадочный станок',
        cost: Money(1800000), // 18 000 Br
        usefulLifeYears: 6,
        monthlyDepreciation: Money(25000), // 250.00 Br
        roleDescription: 'при поломке мощность −50%',
      ),
      EquipmentConfig(
        id: 'paint_booth',
        name: 'Покрасочно-сушильная камера',
        cost: Money(2000000), // 20 000 Br
        usefulLifeYears: 6,
        monthlyDepreciation: Money(27778), // 277.78 Br
        roleDescription: 'финишная отделка изделий',
      ),
      EquipmentConfig(
        id: 'furniture_racks',
        name: 'Складские стеллажи и оснастка',
        cost: Money(1200000), // 12 000 Br
        usefulLifeYears: 5,
        monthlyDepreciation: Money(20000), // 200.00 Br
        roleDescription: 'хранение ЛДСП и готовой мебели',
      ),
    ];

    const employees = [
      EmployeeConfig(
        position: 'Столяр-сборщик',
        count: 4,
        monthlySalary: Money(220000), // 2 200 Br
        schedule: '2/2, по 2 на смене, 08:00–19:00',
        departmentAccountCode: '20',
      ),
      EmployeeConfig(
        position: 'Менеджер продаж',
        count: 2,
        monthlySalary: Money(190000), // 1 900 Br
        schedule: '2/2, шоурум и B2B-заказы',
        departmentAccountCode: '44',
      ),
      EmployeeConfig(
        position: 'Кладовщик-комплектовщик',
        count: 1,
        monthlySalary: Money(170000), // 1 700 Br
        schedule: '5/2, склад сырья и отгрузки',
        departmentAccountCode: '44',
      ),
      EmployeeConfig(
        position: 'Технолог производства',
        count: 1,
        monthlySalary: Money(240000), // 2 400 Br
        schedule: '5/2, карты раскроя и контроль качества',
        departmentAccountCode: '20',
      ),
      EmployeeConfig(
        position: 'Директор',
        count: 1,
        monthlySalary: Money(250000), // 2 500 Br
        schedule: '5/2',
        departmentAccountCode: '26',
      ),
    ];

    const fixedExpenses = [
      FixedExpenseConfig(
        name: 'Аренда цеха и шоурума (320 м²)',
        amountGross: Money(1100000), // 11 000 Br
        vatRateBp: 2000,
        paymentDueDay: 5,
      ),
      FixedExpenseConfig(
        name: 'Коммунальные и отопление',
        amountGross: Money(240000), // 2 400 Br
        vatRateBp: 2000,
        paymentDueDay: 15,
      ),
      FixedExpenseConfig(
        name: 'Бухгалтерия (аутсорс, УСН)',
        amountGross: Money(120000), // 1 200 Br
        vatRateBp: 0,
        paymentDueDay: 10,
      ),
      FixedExpenseConfig(
        name: 'Маркетинг и реклама',
        amountGross: Money(250000), // 2 500 Br
        vatRateBp: 2000,
        paymentDueDay: 10,
      ),
      FixedExpenseConfig(
        name: 'ТО станков',
        amountGross: Money(140000), // 1 400 Br
        vatRateBp: 2000,
        paymentDueDay: 20,
      ),
      FixedExpenseConfig(
        name: 'Связь, CRM и логистика',
        amountGross: Money(90000), // 900 Br
        vatRateBp: 2000,
        paymentDueDay: 10,
      ),
    ];

    // Баланс: ОС 132 000 + Сырьё 14 710 + Деньги 63 290 = 210 000 Br
    // Пассивы: УК 150 000 + Кредит 60 000 = 210 000 Br
    return BakeryPreset(
      presetId: presetId,
      industry: 'furniture',
      baseMachineCapacity: 400.0,
      primaryMachineId: 'cnc_saw',
      primaryMachineLabel: 'Загрузка станков',
      primaryWorkerLabel: 'Загрузка столяров',
      criticalEquipmentIds: const ['cnc_saw', 'edge_bander'],
      halfCapacityEquipmentId: 'drilling_machine',
      productionRoleKeywords: const ['столяр', 'сборщик', 'оператор'],
      salesRoleKeywords: const ['менеджер продаж', 'продавец', 'кладовщик'],
      isFinishedGoodsPerishable: false,
      productVatRateBp: 2000,
      anchorProductId: null,
      enterpriseName: 'ООО «Мебельная фабрика „Лесной Мастер“»',
      location: 'Республика Беларусь, г. Минск',
      areaM2: 320,
      startDate: const SimDate(2026, 1, 1),
      products: products,
      materials: materials,
      consumptionNorms: consumptionNorms,
      variableElectricityPriceNet: const Money(30),
      variableElectricityVatBp: 2000,
      variableElectricityNorms: variableElectricityNorms,
      equipment: equipment,
      employees: employees,
      fixedExpenses: fixedExpenses,
      initialCharterCapital: const Money(15000000), // 150 000 Br
      initialCash: const Money(6329000), // 63 290.00 Br
      loanAmount: const Money(6000000), // 60 000 Br
      loanAnnualRate: 0.14,
      loanTermMonths: 36,
      loanMonthlyAnnuity: const Money(205066), // 2 050.66 Br
    );
  }
}
