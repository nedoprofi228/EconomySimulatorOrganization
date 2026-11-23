import '../accounting/accounts.dart';
import '../accounting/ledger.dart';
import '../calendar.dart';
import '../money.dart';

/// Тип записи в ленте операций предприятия.
enum FeedItemType {
  /// Продажи и поступления выручки (касса, эквайринг).
  sales,

  /// Оплата сырья поставщикам.
  supplies,

  /// Оплата труда и зарплатные налоги.
  payroll,

  /// Налоги (НДС, налог на прибыль).
  tax,

  /// Платежи по кредиту и овердрафту.
  credit,

  /// Регулярные постоянные расходы (аренда, коммуналка, бухгалтерия и т.д.).
  fixedExpense,

  /// Расходы на ремонт и ТО оборудования.
  maintenance,

  /// Штрафы и пени за просрочку.
  penalty,

  /// Прочие финансовые операции.
  other,
}

/// Отдельная запись в ленте операций предприятия.
class FeedItem {
  final String id;
  final SimDate date;
  final String title;
  final String description;
  final Money amount;
  final FeedItemType type;
  final List<String> tags;
  final String? debitAccount;
  final String? creditAccount;

  const FeedItem({
    required this.id,
    required this.date,
    required this.title,
    required this.description,
    required this.amount,
    required this.type,
    this.tags = const [],
    this.debitAccount,
    this.creditAccount,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'date': date.toJson(),
    'title': title,
    'description': description,
    'amount': amount.kopecks,
    'type': type.name,
    'tags': tags,
    if (debitAccount != null) 'debitAccount': debitAccount,
    if (creditAccount != null) 'creditAccount': creditAccount,
  };

  factory FeedItem.fromJson(Map<String, dynamic> json) {
    return FeedItem(
      id: json['id'] as String,
      date: SimDate.fromJson(json['date']),
      title: json['title'] as String,
      description: json['description'] as String,
      amount: Money(json['amount'] as int),
      type: FeedItemType.values.byName(json['type'] as String),
      tags: (json['tags'] as List<dynamic>?)?.cast<String>() ?? const [],
      debitAccount: json['debitAccount'] as String?,
      creditAccount: json['creditAccount'] as String?,
    );
  }
}

/// Агрегированная недельная сводка ленты операций.
class WeeklyFeedGroup {
  /// Номер недели симуляции (1-based: неделя 1, 2, ...).
  final int weekNumber;

  /// Дата начала недели.
  final SimDate startDate;

  /// Дата конца недели.
  final SimDate endDate;

  /// Совокупная выручка за неделю.
  final Money totalRevenue;

  /// Совокупные расходы за неделю.
  final Money totalExpenses;

  /// Чистый денежный поток за неделю (Выручка - Расходы).
  final Money netCashFlow;

  /// Список записей ленты за эту неделю.
  final List<FeedItem> items;

  const WeeklyFeedGroup({
    required this.weekNumber,
    required this.startDate,
    required this.endDate,
    required this.totalRevenue,
    required this.totalExpenses,
    required this.netCashFlow,
    required this.items,
  });

  Map<String, dynamic> toJson() => {
    'weekNumber': weekNumber,
    'startDate': startDate.toJson(),
    'endDate': endDate.toJson(),
    'totalRevenue': totalRevenue.kopecks,
    'totalExpenses': totalExpenses.kopecks,
    'netCashFlow': netCashFlow.kopecks,
    'items': items.map((i) => i.toJson()).toList(),
  };

  factory WeeklyFeedGroup.fromJson(Map<String, dynamic> json) {
    return WeeklyFeedGroup(
      weekNumber: json['weekNumber'] as int,
      startDate: SimDate.fromJson(json['startDate']),
      endDate: SimDate.fromJson(json['endDate']),
      totalRevenue: Money(json['totalRevenue'] as int),
      totalExpenses: Money(json['totalExpenses'] as int),
      netCashFlow: Money(json['netCashFlow'] as int),
      items: (json['items'] as List<dynamic>)
          .map((i) => FeedItem.fromJson(i as Map<String, dynamic>))
          .toList(),
    );
  }
}

/// Генератор и агрегатор ленты операций предприятия.
class OperationFeed {
  const OperationFeed();

  /// Извлекает ленту операций из проводок журнала [Ledger].
  static List<FeedItem> fromLedger(
    Ledger ledger, {
    SimDate? from,
    SimDate? to,
  }) {
    final list = <FeedItem>[];
    var idCounter = 1;

    for (final p in ledger.postings) {
      if (from != null && p.date.compareTo(from) < 0) continue;
      if (to != null && p.date.compareTo(to) > 0) continue;

      // Пропускаем технические проводки ввода начальных остатков (сч. 00)
      if (p.debit == Account.a00 || p.credit == Account.a00) continue;

      // Пропускаем внутренние реформационные закрытия счетов на 99
      if (p.hasTag('month_close') &&
          (p.debit == Account.a99 || p.credit == Account.a99)) {
        continue;
      }

      final type = _detectFeedType(p);
      final title = _generateTitle(p, type);

      list.add(
        FeedItem(
          id: 'feed_${idCounter++}_${p.date.dayIndex}',
          date: p.date,
          title: title,
          description: p.description,
          amount: p.amount,
          type: type,
          tags: p.tags,
          debitAccount: '${p.debit.code} (${p.debit.name})',
          creditAccount: '${p.credit.code} (${p.credit.name})',
        ),
      );
    }

    return list;
  }

  /// Агрегирует список записей ленты по календарным неделям симуляции (по 7 дней).
  static List<WeeklyFeedGroup> aggregateByWeek(
    List<FeedItem> items, {
    SimDate? simulationStart,
  }) {
    if (items.isEmpty) return const [];

    final startDate = simulationStart ?? items.first.date;
    final groups = <int, List<FeedItem>>{};

    for (final item in items) {
      final daysSinceStart = item.date.dayIndex - startDate.dayIndex;
      final weekIndex = daysSinceStart >= 0 ? (daysSinceStart ~/ 7) + 1 : 1;
      groups.putIfAbsent(weekIndex, () => []).add(item);
    }

    final sortedWeekNumbers = groups.keys.toList()..sort();
    final result = <WeeklyFeedGroup>[];

    for (final weekNum in sortedWeekNumbers) {
      final weekItems = groups[weekNum]!;
      final weekStartDate = startDate.addDays((weekNum - 1) * 7);
      final weekEndDate = weekStartDate.addDays(6);

      var rev = Money.zero;
      var exp = Money.zero;

      for (final item in weekItems) {
        if (item.type == FeedItemType.sales) {
          rev = rev + item.amount;
        } else if (item.type != FeedItemType.other) {
          exp = exp + item.amount;
        }
      }

      result.add(
        WeeklyFeedGroup(
          weekNumber: weekNum,
          startDate: weekStartDate,
          endDate: weekEndDate,
          totalRevenue: rev,
          totalExpenses: exp,
          netCashFlow: rev - exp,
          items: weekItems,
        ),
      );
    }

    return result;
  }

  static FeedItemType _detectFeedType(Posting p) {
    if (p.hasTag('sales') || p.credit == Account.a90Revenue) {
      return FeedItemType.sales;
    }
    if (p.hasTag('supplier') || p.credit == Account.a60) {
      return FeedItemType.supplies;
    }
    if (p.hasTag('payroll') ||
        p.debit == Account.a70 ||
        p.credit == Account.a70) {
      return FeedItemType.payroll;
    }
    if (p.hasTag('tax') ||
        p.debit == Account.a68Vat ||
        p.debit == Account.a68IncomeTax ||
        p.debit == Account.a68Pit ||
        p.debit == Account.a69) {
      return FeedItemType.tax;
    }
    if (p.hasTag('loan') ||
        p.hasTag('annuity') ||
        p.hasTag('overdraft') ||
        p.debit == Account.a67 ||
        p.debit == Account.a66 ||
        p.debit == Account.a91Interest) {
      return FeedItemType.credit;
    }
    if (p.hasTag('penalty') ||
        p.hasTag('spoilage') ||
        p.debit == Account.a90Spoilage) {
      return FeedItemType.penalty;
    }
    if (p.hasTag('fixed_expense') ||
        p.debit == Account.a26 ||
        p.debit == Account.a44) {
      return FeedItemType.fixedExpense;
    }
    if (p.hasTag('repair') || p.hasTag('maintenance')) {
      return FeedItemType.maintenance;
    }
    return FeedItemType.other;
  }

  static String _generateTitle(Posting p, FeedItemType type) {
    final desc = p.description.toLowerCase();
    if (p.debit == Account.a90Spoilage ||
        p.hasTag('spoilage') ||
        desc.contains('просроч') ||
        desc.contains('списан')) {
      return 'Списание просрочки';
    }
    if (desc.contains('аренд')) {
      return 'Оплата аренды';
    }
    if (desc.contains('коммунал') ||
        desc.contains('электроэн') ||
        desc.contains('отоплен')) {
      return 'Коммунальные платежи';
    }
    if (desc.contains('то ') ||
        desc.contains('обслуживан') ||
        desc.contains('ремонт')) {
      return 'Техническое обслуживание';
    }
    if (desc.contains('маркетинг') || desc.contains('реклам')) {
      return 'Расходы на маркетинг';
    }
    if (desc.contains('бухгалтер')) {
      return 'Бухгалтерские услуги';
    }
    if (p.debit == Account.a20 && p.credit == Account.a10) {
      return 'Передача сырья в производство';
    }
    if (p.debit == Account.a43 && p.credit == Account.a20) {
      return 'Выпуск готовой продукции';
    }
    if (p.debit == Account.a90Cost && p.credit == Account.a43) {
      return 'Себестоимость отгруженной продукции';
    }
    if (p.credit == Account.a02 || desc.contains('амортиз')) {
      return 'Начисление амортизации';
    }

    return switch (type) {
      FeedItemType.sales => 'Выручка от продаж',
      FeedItemType.supplies => 'Закупка сырья',
      FeedItemType.payroll => 'Выплата зарплаты',
      FeedItemType.tax => 'Уплата налогов',
      FeedItemType.credit => 'Платёж по кредиту',
      FeedItemType.fixedExpense => 'Оплата расходов',
      FeedItemType.maintenance => 'Техническое обслуживание',
      FeedItemType.penalty => 'Пеня за просрочку',
      FeedItemType.other =>
        p.description.isNotEmpty ? p.description : 'Хозяйственная операция',
    };
  }
}
