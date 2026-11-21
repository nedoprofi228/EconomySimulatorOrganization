import '../calendar.dart';
import '../money.dart';

/// Заказ сырья или материалов у поставщика (§8, §11.3).
class MaterialOrder {
  final int id;
  final String materialId;
  final double quantity;
  final SimDate orderDate;
  final SimDate deliveryDate;
  final SimDate paymentDueDate;
  final Money totalCostNet;
  final Money vatAmount;
  final Money totalCostGross;
  final bool isPrepayment;
  bool isDelivered;
  bool isPaid;

  MaterialOrder({
    required this.id,
    required this.materialId,
    required this.quantity,
    required this.orderDate,
    required this.deliveryDate,
    required this.paymentDueDate,
    required this.totalCostNet,
    required this.vatAmount,
    required this.totalCostGross,
    required this.isPrepayment,
    this.isDelivered = false,
    this.isPaid = false,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'materialId': materialId,
    'quantity': quantity,
    'orderDate': orderDate.toJson(),
    'deliveryDate': deliveryDate.toJson(),
    'paymentDueDate': paymentDueDate.toJson(),
    'totalCostNet': totalCostNet.kopecks,
    'vatAmount': vatAmount.kopecks,
    'totalCostGross': totalCostGross.kopecks,
    'isPrepayment': isPrepayment,
    'isDelivered': isDelivered,
    'isPaid': isPaid,
  };

  factory MaterialOrder.fromJson(Map<String, dynamic> json) => MaterialOrder(
    id: json['id'] as int,
    materialId: json['materialId'] as String,
    quantity: (json['quantity'] as num).toDouble(),
    orderDate: SimDate.fromJson(json['orderDate']),
    deliveryDate: SimDate.fromJson(json['deliveryDate']),
    paymentDueDate: SimDate.fromJson(json['paymentDueDate']),
    totalCostNet: Money(json['totalCostNet'] as int),
    vatAmount: Money(json['vatAmount'] as int),
    totalCostGross: Money(json['totalCostGross'] as int),
    isPrepayment: json['isPrepayment'] as bool? ?? false,
    isDelivered: json['isDelivered'] as bool? ?? false,
    isPaid: json['isPaid'] as bool? ?? false,
  );
}
