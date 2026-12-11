import '../calendar.dart';
import '../money.dart';
import '../presets/bakery_preset.dart';

/// Тип инвестиционного проекта в пути / на стройке (учитывается на сч. 08 до ввода на сч. 01).
enum InvestmentKind {
  /// Покупка и монтаж оборудования (3–5 дней).
  equipment,

  /// Расширение арендуемого головного помещения (14 дней).
  expandRent,

  /// Строительство / выкуп собственного головного помещения (45 дней, аренда → 0).
  buildOwnHq,

  /// Открытие нового арендованного филиала (14 дней).
  openRentBranch,

  /// Строительство собственного филиала (45 дней, аренда = 0).
  buildOwnBranch,

  /// Выкуп / постройка здания для существующего арендованного филиала (45 дней).
  buyoutBranch,
}

/// Состояние помещения (головная точка или филиал).
class PremisesState {
  final String id;
  final String name;
  final bool isHeadquarters;
  int areaSqm;
  bool isOwned;

  /// Для головного помещения (`isHeadquarters == true`): дополнительная аренда сверх базовой из пресета (0 если базовая или `isOwned`).
  /// Для филиала: полная ежемесячная аренда филиала с НДС (0 если `isOwned`).
  Money monthlyRentGross;

  /// Дополнительные коммунальные услуги сверх базовых из пресета (с НДС).
  Money monthlyUtilitiesExtraGross;

  /// Прирост спроса (доля, напр. 0.35 = +35% к базовому спросу).
  double demandBonusFactor;

  /// Лимит слотов крупного оборудования в данном помещении.
  int equipmentSlots;

  /// Лимит сотрудников в данном помещении.
  int staffSlots;

  /// Добавка к множителю вместимости склада сырья (напр. 0.50 = +50%).
  double warehouseMultiplierBonus;

  PremisesState({
    required this.id,
    required this.name,
    required this.isHeadquarters,
    required this.areaSqm,
    required this.isOwned,
    required this.monthlyRentGross,
    required this.monthlyUtilitiesExtraGross,
    required this.demandBonusFactor,
    required this.equipmentSlots,
    required this.staffSlots,
    this.warehouseMultiplierBonus = 0.0,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'isHeadquarters': isHeadquarters,
    'areaSqm': areaSqm,
    'isOwned': isOwned,
    'monthlyRentGross': monthlyRentGross.kopecks,
    'monthlyUtilitiesExtraGross': monthlyUtilitiesExtraGross.kopecks,
    'demandBonusFactor': demandBonusFactor,
    'equipmentSlots': equipmentSlots,
    'staffSlots': staffSlots,
    'warehouseMultiplierBonus': warehouseMultiplierBonus,
  };

  factory PremisesState.fromJson(Map<String, dynamic> json) => PremisesState(
    id: json['id'] as String,
    name: json['name'] as String,
    isHeadquarters: json['isHeadquarters'] as bool? ?? false,
    areaSqm: json['areaSqm'] as int,
    isOwned: json['isOwned'] as bool? ?? false,
    monthlyRentGross: Money(json['monthlyRentGross'] as int? ?? 0),
    monthlyUtilitiesExtraGross: Money(
      json['monthlyUtilitiesExtraGross'] as int? ?? 0,
    ),
    demandBonusFactor: (json['demandBonusFactor'] as num?)?.toDouble() ?? 0.0,
    equipmentSlots: json['equipmentSlots'] as int,
    staffSlots: json['staffSlots'] as int,
    warehouseMultiplierBonus:
        (json['warehouseMultiplierBonus'] as num?)?.toDouble() ?? 0.0,
  );
}

/// Инвестиционный проект в пути / на ремонте / на стройке (сч. 08 → 01).
class PendingInvestment {
  final String id;
  final InvestmentKind kind;
  final String title;
  final String catalogItemId;
  final SimDate startDate;
  final SimDate completionDate;

  /// Сумма капитальных вложений на сч. 08 (без НДС при ОСН), переносимая на сч. 01 при вводе.
  final Money netCost;
  final int usefulLifeYears;
  final String debitAccountCode;
  final String? targetBranchId;

  // Эффекты при вводе в эксплуатацию
  final double capacityBonusUnits;
  final double laborProductivityBonus;
  final double demandBonus;
  final double warehouseBonus;
  final int areaSqmDelta;
  final int equipmentSlotsDelta;
  final int staffSlotsDelta;
  final Money monthlyRentGrossDelta;
  final Money monthlyUtilitiesGrossDelta;
  final String? equipmentIdPrefix;

  const PendingInvestment({
    required this.id,
    required this.kind,
    required this.title,
    required this.catalogItemId,
    required this.startDate,
    required this.completionDate,
    required this.netCost,
    required this.usefulLifeYears,
    this.debitAccountCode = '26',
    this.targetBranchId,
    this.capacityBonusUnits = 0.0,
    this.laborProductivityBonus = 0.0,
    this.demandBonus = 0.0,
    this.warehouseBonus = 0.0,
    this.areaSqmDelta = 0,
    this.equipmentSlotsDelta = 0,
    this.staffSlotsDelta = 0,
    this.monthlyRentGrossDelta = Money.zero,
    this.monthlyUtilitiesGrossDelta = Money.zero,
    this.equipmentIdPrefix,
  });

  int totalDays() => completionDate.dayIndex - startDate.dayIndex;

  int daysRemaining(SimDate currentDate) {
    final rem = completionDate.dayIndex - currentDate.dayIndex;
    return rem > 0 ? rem : 0;
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'kind': kind.name,
    'title': title,
    'catalogItemId': catalogItemId,
    'startDate': startDate.toJson(),
    'completionDate': completionDate.toJson(),
    'netCost': netCost.kopecks,
    'usefulLifeYears': usefulLifeYears,
    'debitAccountCode': debitAccountCode,
    if (targetBranchId != null) 'targetBranchId': targetBranchId,
    if (capacityBonusUnits != 0.0) 'capacityBonusUnits': capacityBonusUnits,
    if (laborProductivityBonus != 0.0)
      'laborProductivityBonus': laborProductivityBonus,
    if (demandBonus != 0.0) 'demandBonus': demandBonus,
    if (warehouseBonus != 0.0) 'warehouseBonus': warehouseBonus,
    if (areaSqmDelta != 0) 'areaSqmDelta': areaSqmDelta,
    if (equipmentSlotsDelta != 0) 'equipmentSlotsDelta': equipmentSlotsDelta,
    if (staffSlotsDelta != 0) 'staffSlotsDelta': staffSlotsDelta,
    if (monthlyRentGrossDelta != Money.zero)
      'monthlyRentGrossDelta': monthlyRentGrossDelta.kopecks,
    if (monthlyUtilitiesGrossDelta != Money.zero)
      'monthlyUtilitiesGrossDelta': monthlyUtilitiesGrossDelta.kopecks,
    if (equipmentIdPrefix != null) 'equipmentIdPrefix': equipmentIdPrefix,
  };

  factory PendingInvestment.fromJson(
    Map<String, dynamic> json,
  ) => PendingInvestment(
    id: json['id'] as String,
    kind: InvestmentKind.values.firstWhere(
      (k) => k.name == json['kind'],
      orElse: () => InvestmentKind.equipment,
    ),
    title: json['title'] as String,
    catalogItemId: json['catalogItemId'] as String,
    startDate: SimDate.fromJson(json['startDate']),
    completionDate: SimDate.fromJson(json['completionDate']),
    netCost: Money(json['netCost'] as int? ?? 0),
    usefulLifeYears: json['usefulLifeYears'] as int? ?? 5,
    debitAccountCode: json['debitAccountCode'] as String? ?? '26',
    targetBranchId: json['targetBranchId'] as String?,
    capacityBonusUnits: (json['capacityBonusUnits'] as num?)?.toDouble() ?? 0.0,
    laborProductivityBonus:
        (json['laborProductivityBonus'] as num?)?.toDouble() ?? 0.0,
    demandBonus: (json['demandBonus'] as num?)?.toDouble() ?? 0.0,
    warehouseBonus: (json['warehouseBonus'] as num?)?.toDouble() ?? 0.0,
    areaSqmDelta: json['areaSqmDelta'] as int? ?? 0,
    equipmentSlotsDelta: json['equipmentSlotsDelta'] as int? ?? 0,
    staffSlotsDelta: json['staffSlotsDelta'] as int? ?? 0,
    monthlyRentGrossDelta: Money(json['monthlyRentGrossDelta'] as int? ?? 0),
    monthlyUtilitiesGrossDelta: Money(
      json['monthlyUtilitiesGrossDelta'] as int? ?? 0,
    ),
    equipmentIdPrefix: json['equipmentIdPrefix'] as String?,
  );
}

/// Позиция каталога покупаемого оборудования для развития предприятия.
class EquipmentCatalogItem {
  final String id;
  final String industry;
  final String name;
  final String shortEffect;
  final String description;
  final Money priceGross;
  final int vatRateBp;
  final int deliveryDays;
  final int usefulLifeYears;
  final String debitAccountCode;
  final String equipmentIdPrefix;
  final double capacityBonusUnits;
  final double laborProductivityBonus;
  final double demandBonus;
  final double warehouseBonus;
  final int loanTermMonths;

  const EquipmentCatalogItem({
    required this.id,
    required this.industry,
    required this.name,
    required this.shortEffect,
    required this.description,
    required this.priceGross,
    this.vatRateBp = 2000,
    required this.deliveryDays,
    required this.usefulLifeYears,
    this.debitAccountCode = '26',
    required this.equipmentIdPrefix,
    this.capacityBonusUnits = 0.0,
    this.laborProductivityBonus = 0.0,
    this.demandBonus = 0.0,
    this.warehouseBonus = 0.0,
    this.loanTermMonths = 36,
  });
}

/// Опция расширения/постройки помещения или открытия филиала.
class PremisesOption {
  final String id;
  final String industry;
  final InvestmentKind kind;
  final String title;
  final String subtitle;
  final Money costGross;
  final int vatRateBp;
  final int leadDays;
  final int usefulLifeYears;
  final int areaSqmDelta;
  final int equipmentSlotsDelta;
  final int staffSlotsDelta;
  final Money monthlyRentGrossDelta;
  final Money monthlyUtilitiesGrossDelta;
  final double demandBonus;
  final double warehouseBonus;
  final bool allowLoan;
  final int loanTermMonths;

  const PremisesOption({
    required this.id,
    required this.industry,
    required this.kind,
    required this.title,
    required this.subtitle,
    required this.costGross,
    this.vatRateBp = 2000,
    required this.leadDays,
    required this.usefulLifeYears,
    required this.areaSqmDelta,
    required this.equipmentSlotsDelta,
    required this.staffSlotsDelta,
    required this.monthlyRentGrossDelta,
    required this.monthlyUtilitiesGrossDelta,
    required this.demandBonus,
    required this.warehouseBonus,
    this.allowLoan = true,
    this.loanTermMonths = 60,
  });
}

/// Каталог стартовых площадей, покупаемого оборудования и вариантов расширения/филиалов
/// для всех 3 предприятий («Пекарня», «Мебельная фабрика», «Швейное предприятие»).
abstract final class ExpansionCatalog {
  /// Максимум дополнительных филиалов сверх головного помещения.
  static const int maxBranches = 3;

  /// Инвестиционная кредитная ставка (14% годовых, как базовый долгосрочный кредит §11.7).
  static const double investmentLoanRate = 0.14;

  /// Стартовое головное помещение по умолчанию для пресета.
  static PremisesState initialHeadquarters(BakeryPreset preset) {
    return switch (preset.industry) {
      'furniture' => PremisesState(
        id: 'hq',
        name: 'Основной цех «Лесной Мастер»',
        isHeadquarters: true,
        areaSqm: 240,
        isOwned: false,
        monthlyRentGross: Money.zero,
        monthlyUtilitiesExtraGross: Money.zero,
        demandBonusFactor: 0.0,
        equipmentSlots: 6,
        staffSlots: 13,
      ),
      'textile' => PremisesState(
        id: 'hq',
        name: 'Основной цех «БелСтиль»',
        isHeadquarters: true,
        areaSqm: 180,
        isOwned: false,
        monthlyRentGross: Money.zero,
        monthlyUtilitiesExtraGross: Money.zero,
        demandBonusFactor: 0.0,
        equipmentSlots: 6,
        staffSlots: 18,
      ),
      _ => PremisesState(
        id: 'hq',
        name: 'Основная пекарня «Успех»',
        isHeadquarters: true,
        areaSqm: 65,
        isOwned: false,
        monthlyRentGross: Money.zero,
        monthlyUtilitiesExtraGross: Money.zero,
        demandBonusFactor: 0.0,
        equipmentSlots: 6,
        staffSlots: 10,
      ),
    };
  }

  /// Все доступные к покупке единицы оборудования для указанной отрасли.
  static List<EquipmentCatalogItem> equipmentForIndustry(String industry) {
    return switch (industry) {
      'furniture' => _furnitureEquipment,
      'textile' => _textileEquipment,
      _ => _bakeryEquipment,
    };
  }

  static EquipmentCatalogItem? findEquipment(String id) {
    for (final list in [
      _bakeryEquipment,
      _furnitureEquipment,
      _textileEquipment,
    ]) {
      for (final item in list) {
        if (item.id == id) return item;
      }
    }
    return null;
  }

  /// Варианты расширения/постройки головного помещения и открытия филиалов.
  static List<PremisesOption> premisesOptionsForIndustry(String industry) {
    return switch (industry) {
      'furniture' => _furniturePremises,
      'textile' => _textilePremises,
      _ => _bakeryPremises,
    };
  }

  static PremisesOption? findPremisesOption(String id) {
    for (final list in [
      _bakeryPremises,
      _furniturePremises,
      _textilePremises,
    ]) {
      for (final item in list) {
        if (item.id == id) return item;
      }
    }
    return null;
  }

  /// Стоимость выкупа/постройки собственного здания для существующего арендованного филиала.
  static Money branchBuyoutCostGross(PremisesState branch, String industry) {
    final pricePerSqmKopecks = switch (industry) {
      'furniture' => 40000, // 400 Br/м² (производственный ангар)
      'textile' => 42000, // 420 Br/м²
      _ => 52000, // 520 Br/м² (торгово-производственное помещение)
    };
    return Money(branch.areaSqm * pricePerSqmKopecks);
  }

  // ---------------------------------------------------------------------------
  // ОБОРУДОВАНИЕ: ПЕКАРНЯ
  // ---------------------------------------------------------------------------
  static const List<EquipmentCatalogItem> _bakeryEquipment = [
    EquipmentCatalogItem(
      id: 'buy_bakery_oven',
      industry: 'bakery',
      name: 'Конвекционная печь (доп.)',
      shortEffect: '+330 у.е. мощности (+50%) · резерв при поломке',
      description:
          'Вторая промышленная печь увеличивает суточный потолок выпечки на +50% и не даёт цеху остановиться при поломке первой печи.',
      priceGross: Money(2400000), // 24 000 Br с НДС
      deliveryDays: 4,
      usefulLifeYears: 7,
      debitAccountCode: '26',
      equipmentIdPrefix: 'extra_oven',
      capacityBonusUnits: 330.0,
    ),
    EquipmentCatalogItem(
      id: 'buy_bakery_proofer_mixer',
      industry: 'bakery',
      name: 'Промышленный тестомес и расстойка',
      shortEffect: '+15% к производительности труда пекарей',
      description:
          'Автоматизирует замес и расстойку теста, позволяя пекарям выпускать больше продукции за ту же смену.',
      priceGross: Money(1440000), // 14 400 Br с НДС
      deliveryDays: 3,
      usefulLifeYears: 5,
      debitAccountCode: '26',
      equipmentIdPrefix: 'extra_mixer',
      laborProductivityBonus: 0.15,
    ),
    EquipmentCatalogItem(
      id: 'buy_bakery_showcase',
      industry: 'bakery',
      name: 'Премиум-витрина и кофе-зона',
      shortEffect: '+10% к розничному спросу',
      description:
          'Расширяет выкладку свежей выпечки и привлекает проходящий трафик, увеличивая спрос по всей линейке.',
      priceGross: Money(1080000), // 10 800 Br с НДС
      deliveryDays: 3,
      usefulLifeYears: 5,
      debitAccountCode: '44',
      equipmentIdPrefix: 'showcase_zone',
      demandBonus: 0.10,
    ),
    EquipmentCatalogItem(
      id: 'buy_bakery_cold_storage',
      industry: 'bakery',
      name: 'Складская холодильная камера',
      shortEffect: '+50% к ёмкости склада сырья',
      description:
          'Позволяет хранить крупные оптовые партии муки, масла и яиц без ограничений склада.',
      priceGross: Money(960000), // 9 600 Br с НДС
      deliveryDays: 3,
      usefulLifeYears: 7,
      debitAccountCode: '26',
      equipmentIdPrefix: 'storage_fridge',
      warehouseBonus: 0.50,
    ),
  ];

  // ---------------------------------------------------------------------------
  // ОБОРУДОВАНИЕ: МЕБЕЛЬНАЯ ФАБРИКА
  // ---------------------------------------------------------------------------
  static const List<EquipmentCatalogItem> _furnitureEquipment = [
    EquipmentCatalogItem(
      id: 'buy_furniture_cnc',
      industry: 'furniture',
      name: 'Форматно-раскроечный станок ЧПУ (доп.)',
      shortEffect: '+180 у.е. мощности (+60%) · резерв при поломке',
      description:
          'Удваивает возможности раскроя ЛДСП и массива, позволяя масштабировать выпуск и брать крупные B2B-заказы.',
      priceGross: Money(5400000), // 54 000 Br с НДС
      deliveryDays: 5,
      usefulLifeYears: 7,
      debitAccountCode: '26',
      equipmentIdPrefix: 'extra_cnc',
      capacityBonusUnits: 180.0,
    ),
    EquipmentCatalogItem(
      id: 'buy_furniture_edger',
      industry: 'furniture',
      name: 'Автоматический кромкооблицовочный станок',
      shortEffect: '+18% к производительности столяров',
      description:
          'Ускоряет обработку торцов и сборку корпусной мебели за ту же рабочую смену.',
      priceGross: Money(2880000), // 28 800 Br с НДС
      deliveryDays: 4,
      usefulLifeYears: 6,
      debitAccountCode: '26',
      equipmentIdPrefix: 'extra_edger',
      laborProductivityBonus: 0.18,
    ),
    EquipmentCatalogItem(
      id: 'buy_furniture_showroom',
      industry: 'furniture',
      name: 'Мебельный шоурум и экспозиция',
      shortEffect: '+12% к спросу на мебель',
      description:
          'Выставочный зал с образцами столов и шкафов повышает конверсию и средний поток заказов.',
      priceGross: Money(2160000), // 21 600 Br с НДС
      deliveryDays: 4,
      usefulLifeYears: 5,
      debitAccountCode: '44',
      equipmentIdPrefix: 'showcase_furniture',
      demandBonus: 0.12,
    ),
    EquipmentCatalogItem(
      id: 'buy_furniture_racks',
      industry: 'furniture',
      name: 'Стеллажная система склада плит',
      shortEffect: '+50% к ёмкости склада материалов',
      description:
          'Увеличивает запас ЛДСП, бруса и фурнитуры под крупные производственные партии.',
      priceGross: Money(1440000), // 14 400 Br с НДС
      deliveryDays: 3,
      usefulLifeYears: 7,
      debitAccountCode: '26',
      equipmentIdPrefix: 'storage_racks',
      warehouseBonus: 0.50,
    ),
  ];

  // ---------------------------------------------------------------------------
  // ОБОРУДОВАНИЕ: ШВЕЙНОЕ ПРЕДПРИЯТИЕ
  // ---------------------------------------------------------------------------
  static const List<EquipmentCatalogItem> _textileEquipment = [
    EquipmentCatalogItem(
      id: 'buy_textile_cutter',
      industry: 'textile',
      name: 'Автоматический раскройный комплекс (доп.)',
      shortEffect: '+45 у.е. мощности (+55%) · резерв при поломке',
      description:
          'Увеличивает суточную мощность раскроя тканей и защищает цех от простоя при поломке.',
      priceGross: Money(3360000), // 33 600 Br с НДС
      deliveryDays: 4,
      usefulLifeYears: 7,
      debitAccountCode: '26',
      equipmentIdPrefix: 'extra_cutting',
      capacityBonusUnits: 45.0,
    ),
    EquipmentCatalogItem(
      id: 'buy_textile_line',
      industry: 'textile',
      name: 'Промышленная линия оверлоков и ВТО',
      shortEffect: '+18% к производительности швей',
      description:
          'Ускоряет пошив и влажно-тепловую обработку коллекций без найма дополнительной смены.',
      priceGross: Money(2040000), // 20 400 Br с НДС
      deliveryDays: 4,
      usefulLifeYears: 5,
      debitAccountCode: '26',
      equipmentIdPrefix: 'extra_sewing',
      laborProductivityBonus: 0.18,
    ),
    EquipmentCatalogItem(
      id: 'buy_textile_showroom',
      industry: 'textile',
      name: 'Фирменный шоурум и примерочная',
      shortEffect: '+12% к спросу на коллекции',
      description:
          'Привлекает розничных покупателей и повышает продажи всей линейки одежды.',
      priceGross: Money(1680000), // 16 800 Br с НДС
      deliveryDays: 3,
      usefulLifeYears: 5,
      debitAccountCode: '44',
      equipmentIdPrefix: 'showcase_textile',
      demandBonus: 0.12,
    ),
    EquipmentCatalogItem(
      id: 'buy_textile_storage',
      industry: 'textile',
      name: 'Стеллажный склад рулонов ткани',
      shortEffect: '+50% к ёмкости склада тканей',
      description:
          'Расширяет хранение льна, костюмной ткани и фурнитуры перед сезонными пиками.',
      priceGross: Money(1200000), // 12 000 Br с НДС
      deliveryDays: 3,
      usefulLifeYears: 7,
      debitAccountCode: '26',
      equipmentIdPrefix: 'storage_textile',
      warehouseBonus: 0.50,
    ),
  ];

  // ---------------------------------------------------------------------------
  // ПОМЕЩЕНИЯ И ФИЛИАЛЫ: ПЕКАРНЯ
  // ---------------------------------------------------------------------------
  static const List<PremisesOption> _bakeryPremises = [
    PremisesOption(
      id: 'bakery_hq_expand_rent',
      industry: 'bakery',
      kind: InvestmentKind.expandRent,
      title: 'Расширить аренду пекарни (+45 м²)',
      subtitle:
          'Соседний зал и цех: +3 слота оборудования, +5 мест штата, +50% склада, +10% спроса',
      costGross: Money(450000), // 4 500 Br ремонт/переезд
      leadDays: 14,
      usefulLifeYears: 0,
      areaSqmDelta: 45,
      equipmentSlotsDelta: 3,
      staffSlotsDelta: 5,
      monthlyRentGrossDelta: Money(180000), // +1 800 Br/мес аренда
      monthlyUtilitiesGrossDelta: Money(60000), // +600 Br/мес коммуналка
      demandBonus: 0.10,
      warehouseBonus: 0.50,
      allowLoan: false,
    ),
    PremisesOption(
      id: 'bakery_hq_build_own',
      industry: 'bakery',
      kind: InvestmentKind.buildOwnHq,
      title: 'Построить / выкупить своё помещение (120 м²)',
      subtitle:
          'Аренда станет 0 Br/мес навсегда! +5 слотов оборудования, +8 мест штата, +100% склада',
      costGross: Money(6600000), // 66 000 Br с НДС (55 000 Br без НДС)
      leadDays: 45,
      usefulLifeYears: 30,
      areaSqmDelta: 55, // итого 120 м² (65 + 55)
      equipmentSlotsDelta: 5,
      staffSlotsDelta: 8,
      monthlyRentGrossDelta: Money.zero,
      monthlyUtilitiesGrossDelta: Money(50000), // +500 Br/мес коммуналка
      demandBonus: 0.12,
      warehouseBonus: 1.0,
      allowLoan: true,
      loanTermMonths: 60,
    ),
    PremisesOption(
      id: 'bakery_branch_mini_rent',
      industry: 'bakery',
      kind: InvestmentKind.openRentBranch,
      title: 'Мини-пекарня в аренду (35 м²)',
      subtitle:
          'Новая точка в спальном районе: +35% к спросу, +2 слота оборудования, +4 места штата',
      costGross: Money(540000), // 5 400 Br запуск/ремонт
      leadDays: 14,
      usefulLifeYears: 0,
      areaSqmDelta: 35,
      equipmentSlotsDelta: 2,
      staffSlotsDelta: 4,
      monthlyRentGrossDelta: Money(190000), // 1 900 Br/мес
      monthlyUtilitiesGrossDelta: Money(65000), // 650 Br/мес
      demandBonus: 0.35,
      warehouseBonus: 0.30,
      allowLoan: false,
    ),
    PremisesOption(
      id: 'bakery_branch_full_rent',
      industry: 'bakery',
      kind: InvestmentKind.openRentBranch,
      title: 'Полноценный филиал в аренду (70 м²)',
      subtitle:
          'Вторая крупная пекарня: +60% к спросу, +4 слота оборудования, +7 мест штата, +60% склада',
      costGross: Money(960000), // 9 600 Br запуск/ремонт
      leadDays: 14,
      usefulLifeYears: 0,
      areaSqmDelta: 70,
      equipmentSlotsDelta: 4,
      staffSlotsDelta: 7,
      monthlyRentGrossDelta: Money(320000), // 3 200 Br/мес
      monthlyUtilitiesGrossDelta: Money(110000), // 1 100 Br/мес
      demandBonus: 0.60,
      warehouseBonus: 0.60,
      allowLoan: false,
    ),
    PremisesOption(
      id: 'bakery_branch_build_own',
      industry: 'bakery',
      kind: InvestmentKind.buildOwnBranch,
      title: 'Построить собственный филиал (70 м²)',
      subtitle:
          'Своё здание без аренды (0 Br/мес): +60% к спросу, +4 слота оборудования, +7 мест штата',
      costGross: Money(4200000), // 42 000 Br с НДС
      leadDays: 45,
      usefulLifeYears: 30,
      areaSqmDelta: 70,
      equipmentSlotsDelta: 4,
      staffSlotsDelta: 7,
      monthlyRentGrossDelta: Money.zero,
      monthlyUtilitiesGrossDelta: Money(110000),
      demandBonus: 0.60,
      warehouseBonus: 0.60,
      allowLoan: true,
      loanTermMonths: 60,
    ),
  ];

  // ---------------------------------------------------------------------------
  // ПОМЕЩЕНИЯ И ФИЛИАЛЫ: МЕБЕЛЬНАЯ ФАБРИКА
  // ---------------------------------------------------------------------------
  static const List<PremisesOption> _furniturePremises = [
    PremisesOption(
      id: 'furniture_hq_expand_rent',
      industry: 'furniture',
      kind: InvestmentKind.expandRent,
      title: 'Расширить аренду цеха (+150 м²)',
      subtitle:
          'Дополнительный пролёт цеха: +3 слота станков, +6 мест штата, +50% склада, +10% спроса',
      costGross: Money(900000), // 9 000 Br
      leadDays: 14,
      usefulLifeYears: 0,
      areaSqmDelta: 150,
      equipmentSlotsDelta: 3,
      staffSlotsDelta: 6,
      monthlyRentGrossDelta: Money(380000), // 3 800 Br/мес
      monthlyUtilitiesGrossDelta: Money(120000), // 1 200 Br/мес
      demandBonus: 0.10,
      warehouseBonus: 0.50,
      allowLoan: false,
    ),
    PremisesOption(
      id: 'furniture_hq_build_own',
      industry: 'furniture',
      kind: InvestmentKind.buildOwnHq,
      title: 'Построить собственный цех (420 м²)',
      subtitle:
          'Аренда станет 0 Br/мес навсегда! +5 слотов станков, +10 мест штата, +100% склада',
      costGross: Money(16800000), // 168 000 Br с НДС
      leadDays: 45,
      usefulLifeYears: 30,
      areaSqmDelta: 180,
      equipmentSlotsDelta: 5,
      staffSlotsDelta: 10,
      monthlyRentGrossDelta: Money.zero,
      monthlyUtilitiesGrossDelta: Money(110000),
      demandBonus: 0.12,
      warehouseBonus: 1.0,
      allowLoan: true,
      loanTermMonths: 60,
    ),
    PremisesOption(
      id: 'furniture_branch_showroom_rent',
      industry: 'furniture',
      kind: InvestmentKind.openRentBranch,
      title: 'Салон-филиал в аренду (120 м²)',
      subtitle:
          'Точка продаж и сборки: +40% к спросу, +2 слота оборудования, +5 мест штата',
      costGross: Money(1200000), // 12 000 Br
      leadDays: 14,
      usefulLifeYears: 0,
      areaSqmDelta: 120,
      equipmentSlotsDelta: 2,
      staffSlotsDelta: 5,
      monthlyRentGrossDelta: Money(340000),
      monthlyUtilitiesGrossDelta: Money(100000),
      demandBonus: 0.40,
      warehouseBonus: 0.35,
      allowLoan: false,
    ),
    PremisesOption(
      id: 'furniture_branch_build_own',
      industry: 'furniture',
      kind: InvestmentKind.buildOwnBranch,
      title: 'Построить свой мебельный филиал (220 м²)',
      subtitle:
          'Собственный цех-салон без аренды: +60% к спросу, +4 слота станков, +8 мест штата',
      costGross: Money(9600000), // 96 000 Br с НДС
      leadDays: 45,
      usefulLifeYears: 30,
      areaSqmDelta: 220,
      equipmentSlotsDelta: 4,
      staffSlotsDelta: 8,
      monthlyRentGrossDelta: Money.zero,
      monthlyUtilitiesGrossDelta: Money(160000),
      demandBonus: 0.60,
      warehouseBonus: 0.60,
      allowLoan: true,
      loanTermMonths: 60,
    ),
  ];

  // ---------------------------------------------------------------------------
  // ПОМЕЩЕНИЯ И ФИЛИАЛЫ: ШВЕЙНОЕ ПРЕДПРИЯТИЕ
  // ---------------------------------------------------------------------------
  static const List<PremisesOption> _textilePremises = [
    PremisesOption(
      id: 'textile_hq_expand_rent',
      industry: 'textile',
      kind: InvestmentKind.expandRent,
      title: 'Расширить аренду швейного цеха (+110 м²)',
      subtitle:
          'Дополнительный зал пошива: +3 слота линий, +8 мест штата, +50% склада, +10% спроса',
      costGross: Money(720000), // 7 200 Br
      leadDays: 14,
      usefulLifeYears: 0,
      areaSqmDelta: 110,
      equipmentSlotsDelta: 3,
      staffSlotsDelta: 8,
      monthlyRentGrossDelta: Money(280000),
      monthlyUtilitiesGrossDelta: Money(90000),
      demandBonus: 0.10,
      warehouseBonus: 0.50,
      allowLoan: false,
    ),
    PremisesOption(
      id: 'textile_hq_build_own',
      industry: 'textile',
      kind: InvestmentKind.buildOwnHq,
      title: 'Построить собственную фабрику (320 м²)',
      subtitle:
          'Аренда станет 0 Br/мес навсегда! +5 слотов линий, +12 мест штата, +100% склада',
      costGross: Money(12600000), // 126 000 Br с НДС
      leadDays: 45,
      usefulLifeYears: 30,
      areaSqmDelta: 140,
      equipmentSlotsDelta: 5,
      staffSlotsDelta: 12,
      monthlyRentGrossDelta: Money.zero,
      monthlyUtilitiesGrossDelta: Money(95000),
      demandBonus: 0.12,
      warehouseBonus: 1.0,
      allowLoan: true,
      loanTermMonths: 60,
    ),
    PremisesOption(
      id: 'textile_branch_boutique_rent',
      industry: 'textile',
      kind: InvestmentKind.openRentBranch,
      title: 'Фирменный магазин-ателье в аренду (85 м²)',
      subtitle:
          'Новая точка продаж: +40% к спросу, +2 слота оборудования, +5 мест штата',
      costGross: Money(840000),
      leadDays: 14,
      usefulLifeYears: 0,
      areaSqmDelta: 85,
      equipmentSlotsDelta: 2,
      staffSlotsDelta: 5,
      monthlyRentGrossDelta: Money(260000),
      monthlyUtilitiesGrossDelta: Money(80000),
      demandBonus: 0.40,
      warehouseBonus: 0.35,
      allowLoan: false,
    ),
    PremisesOption(
      id: 'textile_branch_build_own',
      industry: 'textile',
      kind: InvestmentKind.buildOwnBranch,
      title: 'Построить собственный швейный филиал (160 м²)',
      subtitle:
          'Своё здание без аренды (0 Br/мес): +60% к спросу, +4 слота линий, +9 мест штата',
      costGross: Money(7800000), // 78 000 Br с НДС
      leadDays: 45,
      usefulLifeYears: 30,
      areaSqmDelta: 160,
      equipmentSlotsDelta: 4,
      staffSlotsDelta: 9,
      monthlyRentGrossDelta: Money.zero,
      monthlyUtilitiesGrossDelta: Money(130000),
      demandBonus: 0.60,
      warehouseBonus: 0.60,
      allowLoan: true,
      loanTermMonths: 60,
    ),
  ];
}
