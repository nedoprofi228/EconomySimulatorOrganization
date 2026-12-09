import '../money.dart';

/// Максимальные сроки годности скоропортящегося сырья в днях (§3.5).
const Map<String, int> kPerishableShelfLifeDays = {'butter': 14, 'eggs': 10};

/// Максимальная вместимость склада по каждому материалу (§3.5).
const Map<String, double> kWarehouseMaterialLimits = {
  'flour': 3500.0,
  'butter': 80.0,
  'eggs': 2500.0,
  'sugar': 500.0,
  'other_raw': 200.0,
  'packaging': 15000.0,
};

/// Партия скоропортящегося сырья для учёта срока годности по FIFO (§3.5).
class MaterialLot {
  final String materialId;
  double qty;
  Money totalCostNet;
  final int receivedDayIndex;
  final int shelfLifeDays;

  MaterialLot({
    required this.materialId,
    required this.qty,
    required this.totalCostNet,
    required this.receivedDayIndex,
    required this.shelfLifeDays,
  });

  /// День симуляции, начиная с которого партия считается просроченной.
  int get expiryDayIndex => receivedDayIndex + shelfLifeDays;

  /// Истёк ли срок годности партии на день [dayIndex].
  bool isExpiredAt(int dayIndex) => dayIndex >= expiryDayIndex;

  Map<String, dynamic> toJson() => {
    'materialId': materialId,
    'qty': qty,
    'totalCostNet': totalCostNet.kopecks,
    'receivedDayIndex': receivedDayIndex,
    'shelfLifeDays': shelfLifeDays,
  };

  factory MaterialLot.fromJson(Map<String, dynamic> json) => MaterialLot(
    materialId: json['materialId'] as String,
    qty: (json['qty'] as num).toDouble(),
    totalCostNet: Money(json['totalCostNet'] as int),
    receivedDayIndex: json['receivedDayIndex'] as int,
    shelfLifeDays: json['shelfLifeDays'] as int,
  );
}
