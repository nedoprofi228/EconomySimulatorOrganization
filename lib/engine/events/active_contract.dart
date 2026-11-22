import '../calendar.dart';
import '../money.dart';

/// Активный B2B-договор поставки продукции (EVENTS.md §2, E07).
class ActiveContract {
  final String contractId;
  final String productId;
  final int qtyPerDay;
  final Money priceNet;
  final int vatRateBp;
  final int totalDays;
  int daysRemaining;
  int paymentDelayDays;
  final double prepayPercent;

  /// Накопленная дебиторская задолженность заказчика (с НДС).
  Money accumulatedReceivableGross;

  /// Срок оплаты по договору (устанавливается после окончания отгрузок или с учётом отсрочки).
  SimDate? paymentDueDate;

  /// Оплачен ли договор полностью.
  bool isPaid;

  /// Скидка за досрочную оплату.
  double discountPercent;

  /// Сколько дней осталось для досрочной оплаты со скидкой.
  int? discountPaymentDaysRemaining;

  ActiveContract({
    required this.contractId,
    required this.productId,
    required this.qtyPerDay,
    required this.priceNet,
    this.vatRateBp = 2000,
    required this.totalDays,
    required this.daysRemaining,
    required this.paymentDelayDays,
    this.prepayPercent = 0.0,
    this.accumulatedReceivableGross = Money.zero,
    this.paymentDueDate,
    this.isPaid = false,
    this.discountPercent = 0.0,
    this.discountPaymentDaysRemaining,
  });

  Map<String, dynamic> toJson() => {
    'contractId': contractId,
    'productId': productId,
    'qtyPerDay': qtyPerDay,
    'priceNet': priceNet.kopecks,
    'vatRateBp': vatRateBp,
    'totalDays': totalDays,
    'daysRemaining': daysRemaining,
    'paymentDelayDays': paymentDelayDays,
    'prepayPercent': prepayPercent,
    'accumulatedReceivableGross': accumulatedReceivableGross.kopecks,
    if (paymentDueDate != null) 'paymentDueDate': paymentDueDate!.toJson(),
    'isPaid': isPaid,
    'discountPercent': discountPercent,
    if (discountPaymentDaysRemaining != null)
      'discountPaymentDaysRemaining': discountPaymentDaysRemaining,
  };

  factory ActiveContract.fromJson(Map<String, dynamic> json) => ActiveContract(
    contractId: json['contractId'] as String,
    productId: json['productId'] as String,
    qtyPerDay: json['qtyPerDay'] as int,
    priceNet: Money(json['priceNet'] as int),
    vatRateBp: json['vatRateBp'] as int? ?? 2000,
    totalDays: json['totalDays'] as int,
    daysRemaining: json['daysRemaining'] as int,
    paymentDelayDays: json['paymentDelayDays'] as int,
    prepayPercent: (json['prepayPercent'] as num?)?.toDouble() ?? 0.0,
    accumulatedReceivableGross: Money(
      json['accumulatedReceivableGross'] as int? ?? 0,
    ),
    paymentDueDate: json['paymentDueDate'] != null
        ? SimDate.fromJson(json['paymentDueDate'] as Map<String, dynamic>)
        : null,
    isPaid: json['isPaid'] as bool? ?? false,
    discountPercent: (json['discountPercent'] as num?)?.toDouble() ?? 0.0,
    discountPaymentDaysRemaining: json['discountPaymentDaysRemaining'] as int?,
  );
}
