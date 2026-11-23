/// Режимы и правила автоматических поставок сырья и материалов (§8, U01).
enum SupplyMode {
  /// Автоматический заказ при снижении запаса (склад + в пути) до точки заказа (ROP).
  autoRop,

  /// Заказ по графику с фиксированным интервалом в днях.
  scheduled,

  /// Ручное управление закупками (автозаказ для данного материала отключён).
  manual,
}

/// Настройка правил поставки для конкретного сырья или материала (U01).
class SupplyRule {
  /// Идентификатор материала (например, 'flour', 'butter', 'packaging').
  final String materialId;

  /// Режим управления поставками.
  final SupplyMode mode;

  /// Страховой запас в днях для режима `autoRop` (по умолчанию 2, диапазон 0..10).
  final int safetyDays;

  /// Целевой уровень запаса в днях для режима `autoRop` (по умолчанию 7, диапазон 2..21).
  /// Используется, если не задан [orderQuantity].
  final int targetDays;

  /// Фиксированный объём партии заказа в единицах материала (кг/шт).
  /// Если задан — заказывается не менее этого объёма (и не менее minBatch).
  final double? orderQuantity;

  /// Интервал заказа в днях для режима `scheduled` (по умолчанию 5, диапазон 1..30).
  final int intervalDays;

  /// Индекс дня (dayIndex) последнего размещённого планового заказа для режима `scheduled`.
  final int? lastScheduledOrderDayIndex;

  const SupplyRule({
    required this.materialId,
    this.mode = SupplyMode.autoRop,
    this.safetyDays = 2,
    this.targetDays = 7,
    this.orderQuantity,
    this.intervalDays = 5,
    this.lastScheduledOrderDayIndex,
  });

  /// Создаёт копию правила с возможностью изменения отдельных полей.
  SupplyRule copyWith({
    String? materialId,
    SupplyMode? mode,
    int? safetyDays,
    int? targetDays,
    double? orderQuantity,
    bool clearOrderQuantity = false,
    int? intervalDays,
    int? lastScheduledOrderDayIndex,
    bool clearLastScheduledOrderDayIndex = false,
  }) {
    return SupplyRule(
      materialId: materialId ?? this.materialId,
      mode: mode ?? this.mode,
      safetyDays: safetyDays ?? this.safetyDays,
      targetDays: targetDays ?? this.targetDays,
      orderQuantity: clearOrderQuantity
          ? null
          : (orderQuantity ?? this.orderQuantity),
      intervalDays: intervalDays ?? this.intervalDays,
      lastScheduledOrderDayIndex: clearLastScheduledOrderDayIndex
          ? null
          : (lastScheduledOrderDayIndex ?? this.lastScheduledOrderDayIndex),
    );
  }

  Map<String, dynamic> toJson() => {
    'materialId': materialId,
    'mode': mode.name,
    'safetyDays': safetyDays,
    'targetDays': targetDays,
    if (orderQuantity != null) 'orderQuantity': orderQuantity,
    'intervalDays': intervalDays,
    if (lastScheduledOrderDayIndex != null)
      'lastScheduledOrderDayIndex': lastScheduledOrderDayIndex,
  };

  factory SupplyRule.fromJson(Map<String, dynamic> json) => SupplyRule(
    materialId: json['materialId'] as String,
    mode: SupplyMode.values.byName(json['mode'] as String),
    safetyDays: json['safetyDays'] as int? ?? 2,
    targetDays: json['targetDays'] as int? ?? 7,
    orderQuantity: (json['orderQuantity'] as num?)?.toDouble(),
    intervalDays: json['intervalDays'] as int? ?? 5,
    lastScheduledOrderDayIndex: json['lastScheduledOrderDayIndex'] as int?,
  );

  @override
  String toString() =>
      'SupplyRule(materialId: $materialId, mode: $mode, safety: ${safetyDays}d, target: ${targetDays}d, batch: $orderQuantity, interval: ${intervalDays}d, last: $lastScheduledOrderDayIndex)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SupplyRule &&
          runtimeType == other.runtimeType &&
          materialId == other.materialId &&
          mode == other.mode &&
          safetyDays == other.safetyDays &&
          targetDays == other.targetDays &&
          orderQuantity == other.orderQuantity &&
          intervalDays == other.intervalDays &&
          lastScheduledOrderDayIndex == other.lastScheduledOrderDayIndex;

  @override
  int get hashCode => Object.hash(
    materialId,
    mode,
    safetyDays,
    targetDays,
    orderQuantity,
    intervalDays,
    lastScheduledOrderDayIndex,
  );
}
