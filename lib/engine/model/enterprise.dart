import '../accounting/accounts.dart';
import '../accounting/ledger.dart';
import '../accounting/statements.dart';
import '../calendar.dart';
import '../money.dart';
import '../presets/bakery_preset.dart';
import '../settings/sim_settings.dart';
import 'material_order.dart';

/// Состояние предприятия (пекарни) в симуляции.
class Enterprise {
  SimDate currentDate;
  int dayIndex;
  final SimSettings settings;
  final BakeryPreset preset;
  final Ledger ledger;

  /// Физические остатки сырья на складе (id материала -> количество в кг/шт).
  final Map<String, double> materialStock;

  /// Физические остатки готовой продукции на складе (id продукта -> количество в шт).
  final Map<String, int> finishedGoodsStock;

  /// Состояние оборудования (id оборудования -> износ/состояние от 0.0 до 1.0).
  final Map<String, double> equipmentCondition;

  /// Список заказов сырья и материалов.
  final List<MaterialOrder> orders;

  /// Включён ли автозаказ сырья по точке заказа (§8).
  bool isAutoOrderEnabled;

  int _nextOrderId = 1;

  Enterprise({
    required this.currentDate,
    required this.dayIndex,
    required this.settings,
    required this.preset,
    required this.ledger,
    required this.materialStock,
    required this.finishedGoodsStock,
    required this.equipmentCondition,
    List<MaterialOrder>? orders,
    this.isAutoOrderEnabled = true,
  }) : orders = orders ?? [];

  /// Размещает заказ сырья у поставщика (§8, §11.3).
  MaterialOrder orderMaterial({
    required String materialId,
    required double quantity,
  }) {
    final material = preset.materials.firstWhere(
      (m) => m.id == materialId,
      orElse: () => throw ArgumentError('Неизвестный материал: $materialId'),
    );

    final net = Money((quantity * material.priceNet.kopecks).round());
    final vat = net.percentBp(material.vatRateBp);
    final gross = net + vat;

    final deliveryDate = currentDate.addDays(material.deliveryDays);
    final paymentDueDate = material.isPrepayment
        ? currentDate
        : deliveryDate.addDays(material.deferredPaymentDays);

    final order = MaterialOrder(
      id: _nextOrderId++,
      materialId: materialId,
      quantity: quantity,
      orderDate: currentDate,
      deliveryDate: deliveryDate,
      paymentDueDate: paymentDueDate,
      totalCostNet: net,
      vatAmount: vat,
      totalCostGross: gross,
      isPrepayment: material.isPrepayment,
    );

    if (material.isPrepayment) {
      // Предоплата перечисляется поставщику в день заказа
      ledger.post(
        date: currentDate,
        debit: Account.a60,
        credit: Account.a51,
        amount: gross,
        description: 'Предоплата поставщику: ${material.name}',
      );
      order.isPaid = true;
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

    // Начальные физические остатки материалов
    final matStock = <String, double>{};
    for (final mat in preset.materials) {
      matStock[mat.id] = mat.initialStock;
    }

    // Начальные остатки готовой продукции (0 на утро 1 января)
    final prodStock = <String, int>{};
    for (final prod in preset.products) {
      prodStock[prod.id] = 0;
    }

    // Начальное состояние оборудования (1.0 = новое / исправное)
    final eqCondition = <String, double>{};
    for (final eq in preset.equipment) {
      eqCondition[eq.id] = 1.0;
    }

    return Enterprise(
      currentDate: startDate,
      dayIndex: 0,
      settings: settings,
      preset: preset,
      ledger: ledger,
      materialStock: matStock,
      finishedGoodsStock: prodStock,
      equipmentCondition: eqCondition,
    );
  }

  /// Переход на следующий календарный день симуляции.
  void advanceDay() {
    currentDate = currentDate.addDays(1);
    dayIndex++;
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
  }

  Map<String, dynamic> toJson() => {
    'currentDate': currentDate.toJson(),
    'dayIndex': dayIndex,
    'settings': settings.toJson(),
    'ledger': ledger.toJson(),
    'materialStock': materialStock,
    'finishedGoodsStock': finishedGoodsStock,
    'equipmentCondition': equipmentCondition,
    'orders': orders.map((o) => o.toJson()).toList(),
    'isAutoOrderEnabled': isAutoOrderEnabled,
    'nextOrderId': _nextOrderId,
  };

  factory Enterprise.fromJson(
    Map<String, dynamic> json, {
    BakeryPreset? preset,
  }) {
    final effectivePreset = preset ?? BakeryPreset.defaultPreset();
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

    final prodStock = <String, int>{};
    final rawProd =
        json['finishedGoodsStock'] as Map<String, dynamic>? ?? const {};
    for (final e in rawProd.entries) {
      prodStock[e.key] = e.value as int;
    }

    final eqCond = <String, double>{};
    final rawEq =
        json['equipmentCondition'] as Map<String, dynamic>? ?? const {};
    for (final e in rawEq.entries) {
      eqCond[e.key] = (e.value as num).toDouble();
    }

    final orderList = (json['orders'] as List<dynamic>? ?? const [])
        .map((item) => MaterialOrder.fromJson(item as Map<String, dynamic>))
        .toList();

    final enterprise = Enterprise(
      currentDate: SimDate.fromJson(json['currentDate']),
      dayIndex: json['dayIndex'] as int? ?? 0,
      settings: settings,
      preset: effectivePreset,
      ledger: ledger,
      materialStock: matStock,
      finishedGoodsStock: prodStock,
      equipmentCondition: eqCond,
      orders: orderList,
      isAutoOrderEnabled: json['isAutoOrderEnabled'] as bool? ?? true,
    );
    if (json.containsKey('nextOrderId')) {
      enterprise._nextOrderId = json['nextOrderId'] as int;
    }
    return enterprise;
  }
}
