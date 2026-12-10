import '../calendar.dart';
import '../money.dart';
import 'bakery_preset.dart';

/// Пресет «Швейное предприятие „БелСтиль“» (сложный уровень, Этап 2).
///
/// Экономические особенности:
/// - Высокая трудоёмкость: 14 сотрудников, ФОТ — крупнейшая статья постоянных расходов.
/// - Сильная сезонность коллекций (весна/осень пики, зима/лето спады).
/// - Готовая продукция НЕ портится (остаётся на складе ГП сч. 43).
/// - НДС на одежду и ткани — 20% (РБ).
abstract final class TextilePreset {
  static const String presetId = 'textile_default';

  static BakeryPreset create() {
    const products = [
      ProductConfig(
        id: 'shirt_linen',
        name: 'Рубашка льняная',
        retailPriceWithVat: Money(9500), // 95.00 Br
        baseDemandDaily: 22,
        priceElasticity: -1.2,
        bakerTimeMinutes: 45.0,
        ovenLoadingUnits: 1.0,
        dailyProductionPlan: 22,
      ),
      ProductConfig(
        id: 'trousers',
        name: 'Брюки классические',
        retailPriceWithVat: Money(12500), // 125.00 Br
        baseDemandDaily: 15,
        priceElasticity: -1.3,
        bakerTimeMinutes: 62.0,
        ovenLoadingUnits: 1.2,
        dailyProductionPlan: 15,
      ),
      ProductConfig(
        id: 'coat_autumn',
        name: 'Пальто демисезонное',
        retailPriceWithVat: Money(31000), // 310.00 Br
        baseDemandDaily: 5,
        priceElasticity: -1.6,
        bakerTimeMinutes: 120.0,
        ovenLoadingUnits: 2.5,
        dailyProductionPlan: 5,
      ),
    ];

    const materials = [
      MaterialConfig(
        id: 'linen_fabric',
        name: 'Ткань льняная и хлопковая, м.п.',
        priceNet: Money(1400), // 14.00 Br
        vatRateBp: 2000,
        unit: 'м.п.',
        deliveryDays: 3,
        isPrepayment: false,
        deferredPaymentDays: 14,
        minBatch: 300,
        initialStock: 500, // 7 000.00 Br
      ),
      MaterialConfig(
        id: 'wool_fabric',
        name: 'Костюмная и пальтовая ткань, м.п.',
        priceNet: Money(3200), // 32.00 Br
        vatRateBp: 2000,
        unit: 'м.п.',
        deliveryDays: 4,
        isPrepayment: false,
        deferredPaymentDays: 14,
        minBatch: 150,
        initialStock: 250, // 8 000.00 Br
      ),
      MaterialConfig(
        id: 'lining',
        name: 'Подкладка и дублерин, м.п.',
        priceNet: Money(650), // 6.50 Br
        vatRateBp: 2000,
        unit: 'м.п.',
        deliveryDays: 2,
        isPrepayment: false,
        deferredPaymentDays: 14,
        minBatch: 200,
        initialStock: 300, // 1 950.00 Br
      ),
      MaterialConfig(
        id: 'notions',
        name: 'Фурнитура (пуговицы, молнии, нитки), компл.',
        priceNet: Money(500), // 5.00 Br
        vatRateBp: 2000,
        unit: 'компл.',
        deliveryDays: 2,
        isPrepayment: true,
        deferredPaymentDays: 0,
        minBatch: 250,
        initialStock: 400, // 2 000.00 Br
      ),
      MaterialConfig(
        id: 'garment_pack',
        name: 'Упаковка, бирки и вешалки, шт.',
        priceNet: Money(180), // 1.80 Br
        vatRateBp: 2000,
        unit: 'шт',
        deliveryDays: 3,
        isPrepayment: false,
        deferredPaymentDays: 14,
        minBatch: 500,
        initialStock: 750, // 1 350.00 Br
      ),
    ];

    final consumptionNorms = {
      'shirt_linen': {
        'linen_fabric': 1.8,
        'wool_fabric': 0.0,
        'lining': 0.2,
        'notions': 1.0,
        'garment_pack': 1.0,
      },
      'trousers': {
        'linen_fabric': 0.0,
        'wool_fabric': 1.3,
        'lining': 0.4,
        'notions': 1.2,
        'garment_pack': 1.0,
      },
      'coat_autumn': {
        'linen_fabric': 0.0,
        'wool_fabric': 2.8,
        'lining': 2.2,
        'notions': 3.0,
        'garment_pack': 1.5,
      },
    };

    final variableElectricityNorms = {
      'shirt_linen': 1.2,
      'trousers': 1.6,
      'coat_autumn': 3.5,
    };

    const equipment = [
      EquipmentConfig(
        id: 'sewing_line',
        name: 'Промышленные швейные линии (10 ед.)',
        cost: Money(2800000), // 28 000 Br
        usefulLifeYears: 7,
        monthlyDepreciation: Money(33333), // 333.33 Br
        roleDescription: 'мощность пошива 72 усл. ед/день',
      ),
      EquipmentConfig(
        id: 'cutting_table',
        name: 'Автоматический раскройный комплекс',
        cost: Money(1800000), // 18 000 Br
        usefulLifeYears: 7,
        monthlyDepreciation: Money(21429), // 214.29 Br
        roleDescription: 'без него выпуск 0',
      ),
      EquipmentConfig(
        id: 'overlock_press',
        name: 'Оверлоки и парогенератор ВТО',
        cost: Money(1200000), // 12 000 Br
        usefulLifeYears: 5,
        monthlyDepreciation: Money(20000), // 200.00 Br
        roleDescription: 'при поломке мощность −50%',
      ),
      EquipmentConfig(
        id: 'shop_furniture',
        name: 'Раскройные столы и складские вешала',
        cost: Money(1000000), // 10 000 Br
        usefulLifeYears: 5,
        monthlyDepreciation: Money(16667), // 166.67 Br
        roleDescription: 'хранение тканей и готовых коллекций',
      ),
    ];

    const employees = [
      EmployeeConfig(
        position: 'Швея',
        count: 10,
        monthlySalary: Money(170000), // 1 700 Br
        schedule: '2/2, по 5 на смене, 08:00–19:00',
        departmentAccountCode: '20',
      ),
      EmployeeConfig(
        position: 'Технолог-закройщик',
        count: 1,
        monthlySalary: Money(230000), // 2 300 Br
        schedule: '5/2, лекала и контроль качества',
        departmentAccountCode: '20',
      ),
      EmployeeConfig(
        position: 'Менеджер продаж и логистики',
        count: 2,
        monthlySalary: Money(180000), // 1 800 Br
        schedule: '2/2, отгрузки и розница',
        departmentAccountCode: '44',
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
        name: 'Аренда швейного цеха и склада (240 м²)',
        amountGross: Money(960000), // 9 600 Br
        vatRateBp: 2000,
        paymentDueDay: 5,
      ),
      FixedExpenseConfig(
        name: 'Логистика и доставка партий',
        amountGross: Money(600000), // 6 000 Br
        vatRateBp: 2000,
        paymentDueDay: 15,
      ),
      FixedExpenseConfig(
        name: 'Коммунальные услуги',
        amountGross: Money(180000), // 1 800 Br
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
        name: 'Маркетинг и продвижение бренда',
        amountGross: Money(420000), // 4 200 Br
        vatRateBp: 2000,
        paymentDueDay: 10,
      ),
      FixedExpenseConfig(
        name: 'ТО швейного оборудования',
        amountGross: Money(100000), // 1 000 Br
        vatRateBp: 2000,
        paymentDueDay: 20,
      ),
      FixedExpenseConfig(
        name: 'Связь и ПО маркировки',
        amountGross: Money(70000), // 700 Br
        vatRateBp: 2000,
        paymentDueDay: 10,
      ),
    ];

    // Сильная сезонность коллекций одежды (весна/осень пики)
    const seasonality = <int, double>{
      1: 0.90,
      2: 0.92,
      3: 1.12,
      4: 1.15,
      5: 1.05,
      6: 0.95,
      7: 0.86,
      8: 0.94,
      9: 1.18,
      10: 1.15,
      11: 1.06,
      12: 1.10,
    };

    // Баланс: ОС 68 000 + Ткани 20 300 + Деньги 76 700 = 165 000 Br
    // Пассивы: УК 120 000 + Кредит 45 000 = 165 000 Br
    return BakeryPreset(
      presetId: presetId,
      industry: 'textile',
      baseMachineCapacity: 72.0,
      primaryMachineId: 'sewing_line',
      primaryMachineLabel: 'Загрузка швейных линий',
      primaryWorkerLabel: 'Загрузка швей',
      criticalEquipmentIds: const ['sewing_line', 'cutting_table'],
      halfCapacityEquipmentId: 'overlock_press',
      productionRoleKeywords: const ['швея', 'закройщик'],
      salesRoleKeywords: const ['менеджер продаж', 'логист', 'продавец'],
      isFinishedGoodsPerishable: false,
      productVatRateBp: 2000,
      anchorProductId: null,
      customSeasonality: seasonality,
      enterpriseName: 'ООО «Швейное предприятие „БелСтиль“»',
      location: 'Республика Беларусь, г. Брест',
      areaM2: 240,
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
      initialCharterCapital: const Money(12000000), // 120 000 Br
      initialCash: const Money(7670000), // 76 700.00 Br
      loanAmount: const Money(4500000), // 45 000 Br
      loanAnnualRate: 0.14,
      loanTermMonths: 36,
      loanMonthlyAnnuity: const Money(153800), // 1 538.00 Br
    );
  }
}
