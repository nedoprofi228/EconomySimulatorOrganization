import '../calendar.dart';
import '../money.dart';

/// Тип финансового обязательства предприятия.
enum ObligationType {
  /// Заработная плата к выплате «на руки» (счёт 70).
  payrollSalary,

  /// Аванс по заработной плате (счёт 70).
  payrollAdvance,

  /// Подоходный налог с физических лиц (счёт 68.Подоходный).
  payrollIncomeTax,

  /// Страховые взносы в ФСЗН (счёт 69).
  payrollFszn,

  /// Обязательное страхование в Белгосстрах (счёт 76.Белгосстрах).
  payrollInsurance,

  /// НДС к уплате в бюджет (счёт 68.НДС).
  vatTax,

  /// Налог на прибыль (счёт 68.Прибыль).
  profitTax,

  /// Аннуитетный платёж по кредиту (счёт 67 + 91.Проценты).
  loanAnnuity,

  /// Аренда помещения (предоплата до 5-го числа).
  rent,

  /// Коммунальные услуги и базовая электроэнергия.
  utilities,

  /// Бухгалтерское обслуживание на аутсорсе.
  accountingService,

  /// Связь, ПО, касса, санобработка.
  telecomAndSoftware,

  /// Маркетинг.
  marketing,

  /// Плановое ТО оборудования.
  maintenance,

  /// Оплата поставщику сырья (счёт 60).
  supplierOrder,

  /// Прочие разовые или договорные обязательства.
  custom;

  /// Является ли платёж обязательным по правилам кризиса (ECONOMIC_MODEL.md §9).
  ///
  /// Обязательные платежи (§9): зарплата, налоги, взносы, кредит, аренда.
  /// Просрочка любого из них переводит предприятие в критический статус.
  bool get isMandatory => switch (this) {
    ObligationType.payrollSalary => true,
    ObligationType.payrollAdvance => true,
    ObligationType.payrollIncomeTax => true,
    ObligationType.payrollFszn => true,
    ObligationType.payrollInsurance => true,
    ObligationType.vatTax => true,
    ObligationType.profitTax => true,
    ObligationType.loanAnnuity => true,
    ObligationType.rent => true,
    _ => false,
  };
}

/// Уровни финансового кризиса предприятия (ECONOMIC_MODEL.md §9).
enum CrisisLevel {
  /// Нормальный режим: кассовых разрывов нет, просрочек нет.
  none,

  /// Предупреждение: прогноз кассового разрыва на 30 дней > 0 (F214).
  warning,

  /// Критично: есть хотя бы один просроченный обязательный платёж
  /// (зарплата, налоги, взносы, кредит, аренда).
  critical,

  /// Финансовый крах: просрочка >= 90 дней, сумма просрочки >= 10 000 Br
  /// и нет доступного финансирования (§9).
  bankruptcy,
}

/// Финансовое обязательство предприятия с контролем срока, оплаты и просрочки.
class Obligation {
  /// Уникальный идентификатор обязательства.
  final String id;

  /// Человекочитаемое описание обязательства.
  final String description;

  /// Категория/тип обязательства.
  final ObligationType type;

  /// Срок платежа (календарная дата, на которую или до которой платёж должен быть внесён).
  final SimDate dueDate;

  /// Исходная сумма обязательства.
  final Money originalAmount;

  /// Фактически оплаченная сумма.
  Money paidAmount;

  /// Накопленная пеня за просрочку платежа (1/360 ставки рефинансирования в день).
  Money accumulatedPenalty;

  /// Флаг просрочки платежа.
  bool isOverdue;

  /// Число дней непрерывной просрочки (0 если наступил срок сегодня или оплачено вовремя).
  int daysOverdue;

  /// Дополнительные данные (orderId, назначение платежа и т.д.).
  final Map<String, dynamic>? metadata;

  Obligation({
    required this.id,
    required this.description,
    required this.type,
    required this.dueDate,
    required this.originalAmount,
    this.paidAmount = Money.zero,
    this.accumulatedPenalty = Money.zero,
    this.isOverdue = false,
    this.daysOverdue = 0,
    this.metadata,
  });

  /// Неоплаченный остаток обязательства.
  Money get remainingAmount {
    final diff = originalAmount - paidAmount;
    return diff > Money.zero ? diff : Money.zero;
  }

  /// Полностью ли погашено данное обязательство.
  bool get isFullyPaid => paidAmount >= originalAmount;

  /// Относится ли данное обязательство к категории обязательных платежей (§9).
  bool get isMandatory => type.isMandatory;

  Map<String, dynamic> toJson() => {
    'id': id,
    'description': description,
    'type': type.name,
    'dueDate': dueDate.toJson(),
    'originalAmount': originalAmount.kopecks,
    'paidAmount': paidAmount.kopecks,
    'accumulatedPenalty': accumulatedPenalty.kopecks,
    'isOverdue': isOverdue,
    'daysOverdue': daysOverdue,
    if (metadata != null) 'metadata': metadata,
  };

  factory Obligation.fromJson(Map<String, dynamic> json) {
    return Obligation(
      id: json['id'] as String,
      description: json['description'] as String,
      type: ObligationType.values.byName(json['type'] as String),
      dueDate: SimDate.fromJson(json['dueDate'] as Map<String, dynamic>),
      originalAmount: Money(json['originalAmount'] as int),
      paidAmount: Money(json['paidAmount'] as int? ?? 0),
      accumulatedPenalty: Money(json['accumulatedPenalty'] as int? ?? 0),
      isOverdue: json['isOverdue'] as bool? ?? false,
      daysOverdue: json['daysOverdue'] as int? ?? 0,
      metadata: json['metadata'] as Map<String, dynamic>?,
    );
  }

  Obligation copyWith({
    String? id,
    String? description,
    ObligationType? type,
    SimDate? dueDate,
    Money? originalAmount,
    Money? paidAmount,
    Money? accumulatedPenalty,
    bool? isOverdue,
    int? daysOverdue,
    Map<String, dynamic>? metadata,
  }) => Obligation(
    id: id ?? this.id,
    description: description ?? this.description,
    type: type ?? this.type,
    dueDate: dueDate ?? this.dueDate,
    originalAmount: originalAmount ?? this.originalAmount,
    paidAmount: paidAmount ?? this.paidAmount,
    accumulatedPenalty: accumulatedPenalty ?? this.accumulatedPenalty,
    isOverdue: isOverdue ?? this.isOverdue,
    daysOverdue: daysOverdue ?? this.daysOverdue,
    metadata: metadata ?? this.metadata,
  );
}
