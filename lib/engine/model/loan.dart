import '../money.dart';

/// Состояние кредита предприятия (§11.7, F04).
class LoanState {
  /// Идентификатор кредита (например, 'loan_start', 'loan_1').
  final String id;

  /// Первоначальная сумма основного долга.
  final Money originalPrincipal;

  /// Текущий остаток основного долга.
  Money remainingPrincipal;

  /// Годовая процентная ставка (например, 0.14 для 14%).
  final double annualRate;

  /// Полный срок кредита в месяцах (например, 36).
  final int totalTermMonths;

  /// Оставшийся срок кредита в месяцах.
  int remainingMonths;

  /// Ежемесячный аннуитетный платёж.
  Money monthlyAnnuity;

  /// День месяца для уплаты аннуитета (по умолчанию 5-е число).
  final int paymentDay;

  /// Счёт бухгалтерского учёта ('67' для долгосрочных > 12 мес, '66' для краткосрочных).
  final String accountCode;

  LoanState({
    required this.id,
    required this.originalPrincipal,
    required this.remainingPrincipal,
    required this.annualRate,
    required this.totalTermMonths,
    required this.remainingMonths,
    required this.monthlyAnnuity,
    this.paymentDay = 5,
    this.accountCode = '67',
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'originalPrincipal': originalPrincipal.kopecks,
    'remainingPrincipal': remainingPrincipal.kopecks,
    'annualRate': annualRate,
    'totalTermMonths': totalTermMonths,
    'remainingMonths': remainingMonths,
    'monthlyAnnuity': monthlyAnnuity.kopecks,
    'paymentDay': paymentDay,
    'accountCode': accountCode,
  };

  factory LoanState.fromJson(Map<String, dynamic> json) => LoanState(
    id: json['id'] as String,
    originalPrincipal: Money(json['originalPrincipal'] as int),
    remainingPrincipal: Money(json['remainingPrincipal'] as int),
    annualRate: (json['annualRate'] as num).toDouble(),
    totalTermMonths: json['totalTermMonths'] as int,
    remainingMonths: json['remainingMonths'] as int,
    monthlyAnnuity: Money(json['monthlyAnnuity'] as int),
    paymentDay: json['paymentDay'] as int? ?? 5,
    accountCode: json['accountCode'] as String? ?? '67',
  );

  LoanState copyWith({
    String? id,
    Money? originalPrincipal,
    Money? remainingPrincipal,
    double? annualRate,
    int? totalTermMonths,
    int? remainingMonths,
    Money? monthlyAnnuity,
    int? paymentDay,
    String? accountCode,
  }) => LoanState(
    id: id ?? this.id,
    originalPrincipal: originalPrincipal ?? this.originalPrincipal,
    remainingPrincipal: remainingPrincipal ?? this.remainingPrincipal,
    annualRate: annualRate ?? this.annualRate,
    totalTermMonths: totalTermMonths ?? this.totalTermMonths,
    remainingMonths: remainingMonths ?? this.remainingMonths,
    monthlyAnnuity: monthlyAnnuity ?? this.monthlyAnnuity,
    paymentDay: paymentDay ?? this.paymentDay,
    accountCode: accountCode ?? this.accountCode,
  );
}
