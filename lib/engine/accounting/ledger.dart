import '../calendar.dart';
import '../money.dart';
import 'accounts.dart';

/// Хозяйственная операция (бухгалтерская проводка).
///
/// Каждая проводка содержит дату [date], счёт дебета [debit], счёт кредита [credit],
/// сумму [amount] (строго положительную), текстовое описание [description]
/// и необязательный список меток [tags] для категоризации.
class Posting {
  final int id;
  final SimDate date;
  final Account debit;
  final Account credit;
  final Money amount;
  final String description;
  final List<String> tags;

  const Posting({
    required this.id,
    required this.date,
    required this.debit,
    required this.credit,
    required this.amount,
    required this.description,
    this.tags = const [],
  });

  /// Проверяет наличие указанной метки.
  bool hasTag(String tag) => tags.contains(tag);

  Map<String, dynamic> toJson() => {
    'id': id,
    'date': date.toJson(),
    'debit': debit.code,
    'credit': credit.code,
    'amount': amount.kopecks,
    'description': description,
    'tags': tags,
  };

  factory Posting.fromJson(Map<String, dynamic> json) {
    return Posting(
      id: json['id'] as int,
      date: SimDate.fromJson(json['date']),
      debit: Account.fromCode(json['debit'] as String),
      credit: Account.fromCode(json['credit'] as String),
      amount: Money(json['amount'] as int),
      description: json['description'] as String,
      tags: (json['tags'] as List<dynamic>?)?.cast<String>() ?? const [],
    );
  }

  @override
  String toString() =>
      '#$id [$date] Дт ${debit.code} Кт ${credit.code} : $amount ($description)';
}

/// Сальдо бухгалтерского счёта на определённую дату.
class AccountBalance {
  final Account account;

  /// Дебетовое сальдо.
  final Money debit;

  /// Кредитовое сальдо.
  final Money credit;

  const AccountBalance({
    required this.account,
    required this.debit,
    required this.credit,
  });

  /// Чистое сальдо с учётом нормального типа счёта:
  /// - для активного счёта: Дт − Кт;
  /// - для пассивного счёта: Кт − Дт;
  /// - для активно-пассивного: Дт − Кт.
  Money get netAmount {
    switch (account.type) {
      case AccountType.active:
        return debit - credit;
      case AccountType.passive:
        return credit - debit;
      case AccountType.activePassive:
        return debit - credit;
    }
  }

  @override
  String toString() =>
      '${account.code}: Дт $debit | Кт $credit (net: $netAmount)';
}

/// Строка оборотно-сальдовой ведомости (ОСВ) по счёту.
class TrialBalanceEntry {
  final Account account;
  final Money openingDebit;
  final Money openingCredit;
  final Money periodDebit;
  final Money periodCredit;
  final Money closingDebit;
  final Money closingCredit;

  const TrialBalanceEntry({
    required this.account,
    required this.openingDebit,
    required this.openingCredit,
    required this.periodDebit,
    required this.periodCredit,
    required this.closingDebit,
    required this.closingCredit,
  });

  @override
  String toString() =>
      '${account.code}: Нач [Дт $openingDebit, Кт $openingCredit] | '
      'Об [Дт $periodDebit, Кт $periodCredit] | '
      'Кон [Дт $closingDebit, Кт $closingCredit]';
}

/// Оборотно-сальдовая ведомость (ОСВ) за период.
class TrialBalance {
  final SimDate from;
  final SimDate to;
  final List<TrialBalanceEntry> entries;

  final Money totalOpeningDebit;
  final Money totalOpeningCredit;
  final Money totalPeriodDebit;
  final Money totalPeriodCredit;
  final Money totalClosingDebit;
  final Money totalClosingCredit;

  const TrialBalance({
    required this.from,
    required this.to,
    required this.entries,
    required this.totalOpeningDebit,
    required this.totalOpeningCredit,
    required this.totalPeriodDebit,
    required this.totalPeriodCredit,
    required this.totalClosingDebit,
    required this.totalClosingCredit,
  });

  /// Проверяет выполнение трёх золотых бухгалтерских равенств:
  /// 1. Сумма дебетовых начальных сальдо равна сумме кредитовых начальных сальдо.
  /// 2. Сумма дебетовых оборотов равна сумме кредитовых оборотов.
  /// 3. Сумма дебетовых конечных сальдо равна сумме кредитовых конечных сальдо.
  bool get isBalanced =>
      totalOpeningDebit == totalOpeningCredit &&
      totalPeriodDebit == totalPeriodCredit &&
      totalClosingDebit == totalClosingCredit;
}

/// Главная книга / журнал хозяйственных операций предприятия.
///
/// Реализует двойную бухгалтерскую запись, расчёт остатков и оборотов
/// за произвольный период в виртуальном календаре.
class Ledger {
  final List<Posting> _postings = [];
  int _nextId = 1;

  Ledger();

  /// Список всех проведённых операций (неизменяемый).
  List<Posting> get postings => List.unmodifiable(_postings);

  /// Выполняет и регистрирует бухгалтерскую проводку в журнале.
  ///
  /// Бросает [ArgumentError], если сумма [amount] <= 0
  /// или если счёт дебета совпадает со счётом кредита.
  Posting post({
    required SimDate date,
    required Account debit,
    required Account credit,
    required Money amount,
    required String description,
    List<String> tags = const [],
  }) {
    if (amount <= Money.zero) {
      throw ArgumentError.value(
        amount,
        'amount',
        'Сумма проводки должна быть строго больше нуля',
      );
    }
    if (debit == credit) {
      throw ArgumentError(
        'Счёт дебета не может совпадать со счётом кредита: ${debit.code}',
      );
    }

    final posting = Posting(
      id: _nextId++,
      date: date,
      debit: debit,
      credit: credit,
      amount: amount,
      description: description,
      tags: List.unmodifiable(tags),
    );
    _postings.add(posting);
    return posting;
  }

  /// Регистрирует готовую проводку (используется при восстановлении из JSON).
  void record(Posting posting) {
    if (posting.amount <= Money.zero) {
      throw ArgumentError.value(
        posting.amount,
        'amount',
        'Сумма проводки должна быть строго больше нуля',
      );
    }
    if (posting.debit == posting.credit) {
      throw ArgumentError(
        'Счёт дебета не может совпадать со счётом кредита: ${posting.debit.code}',
      );
    }

    _postings.add(posting);
    if (posting.id >= _nextId) {
      _nextId = posting.id + 1;
    }
  }

  /// Возвращает дебетовый оборот по счёту [account] за указанный период.
  ///
  /// Если [includeSubaccounts] = true, учитываются также проводки
  /// по всем дочерним субсчетам данного счёта.
  Money getDebitTurnover(
    Account account, {
    SimDate? from,
    SimDate? to,
    bool includeSubaccounts = false,
  }) {
    var totalKopecks = 0;
    for (final p in _postings) {
      if (from != null && p.date.compareTo(from) < 0) continue;
      if (to != null && p.date.compareTo(to) > 0) continue;

      final matches = includeSubaccounts
          ? (p.debit == account || p.debit.parentCode == account.code)
          : (p.debit == account);

      if (matches) {
        totalKopecks += p.amount.kopecks;
      }
    }
    return Money(totalKopecks);
  }

  /// Возвращает кредитовый оборот по счёту [account] за указанный период.
  Money getCreditTurnover(
    Account account, {
    SimDate? from,
    SimDate? to,
    bool includeSubaccounts = false,
  }) {
    var totalKopecks = 0;
    for (final p in _postings) {
      if (from != null && p.date.compareTo(from) < 0) continue;
      if (to != null && p.date.compareTo(to) > 0) continue;

      final matches = includeSubaccounts
          ? (p.credit == account || p.credit.parentCode == account.code)
          : (p.credit == account);

      if (matches) {
        totalKopecks += p.amount.kopecks;
      }
    }
    return Money(totalKopecks);
  }

  /// Суммарный дебетовый оборот по всем счетам за период.
  Money totalDebitTurnover({SimDate? from, SimDate? to}) {
    var totalKopecks = 0;
    for (final p in _postings) {
      if (from != null && p.date.compareTo(from) < 0) continue;
      if (to != null && p.date.compareTo(to) > 0) continue;
      totalKopecks += p.amount.kopecks;
    }
    return Money(totalKopecks);
  }

  /// Суммарный кредитовый оборот по всем счетам за период.
  Money totalCreditTurnover({SimDate? from, SimDate? to}) {
    var totalKopecks = 0;
    for (final p in _postings) {
      if (from != null && p.date.compareTo(from) < 0) continue;
      if (to != null && p.date.compareTo(to) > 0) continue;
      totalKopecks += p.amount.kopecks;
    }
    return Money(totalKopecks);
  }

  /// Рассчитывает сальдо по счёту [account] на дату [asOf] (включительно).
  AccountBalance getBalance(
    Account account, {
    SimDate? asOf,
    bool includeSubaccounts = false,
  }) {
    final d = getDebitTurnover(
      account,
      to: asOf,
      includeSubaccounts: includeSubaccounts,
    );
    final c = getCreditTurnover(
      account,
      to: asOf,
      includeSubaccounts: includeSubaccounts,
    );

    if (d.kopecks >= c.kopecks) {
      return AccountBalance(
        account: account,
        debit: Money(d.kopecks - c.kopecks),
        credit: Money.zero,
      );
    } else {
      return AccountBalance(
        account: account,
        debit: Money.zero,
        credit: Money(c.kopecks - d.kopecks),
      );
    }
  }

  /// Формирует оборотно-сальдовую ведомость (ОСВ) за период от [from] до [to].
  TrialBalance getTrialBalance({
    required SimDate from,
    required SimDate to,
    bool includeSubaccounts = true,
  }) {
    final accountsToInclude = includeSubaccounts
        ? Account.values
        : Account.values.where((a) => !a.isSubaccount).toList();

    final entries = <TrialBalanceEntry>[];
    var sumOpenDebit = 0;
    var sumOpenCredit = 0;
    var sumPeriodDebit = 0;
    var sumPeriodCredit = 0;
    var sumCloseDebit = 0;
    var sumCloseCredit = 0;

    final beforeFrom = from.addDays(-1);

    for (final acc in accountsToInclude) {
      // Начальное сальдо (накопленное до даты from)
      final dBefore = getDebitTurnover(acc, to: beforeFrom);
      final cBefore = getCreditTurnover(acc, to: beforeFrom);
      final openDebit = dBefore.kopecks >= cBefore.kopecks
          ? dBefore.kopecks - cBefore.kopecks
          : 0;
      final openCredit = cBefore.kopecks > dBefore.kopecks
          ? cBefore.kopecks - dBefore.kopecks
          : 0;

      // Обороты за период
      final pDebit = getDebitTurnover(acc, from: from, to: to).kopecks;
      final pCredit = getCreditTurnover(acc, from: from, to: to).kopecks;

      // Конечное сальдо (на дату to включительно)
      final dTotal = dBefore.kopecks + pDebit;
      final cTotal = cBefore.kopecks + pCredit;
      final closeDebit = dTotal >= cTotal ? dTotal - cTotal : 0;
      final closeCredit = cTotal > dTotal ? cTotal - dTotal : 0;

      // Включаем в ведомость только счета с ненулевыми сальдо или оборотами
      if (openDebit != 0 ||
          openCredit != 0 ||
          pDebit != 0 ||
          pCredit != 0 ||
          closeDebit != 0 ||
          closeCredit != 0) {
        entries.add(
          TrialBalanceEntry(
            account: acc,
            openingDebit: Money(openDebit),
            openingCredit: Money(openCredit),
            periodDebit: Money(pDebit),
            periodCredit: Money(pCredit),
            closingDebit: Money(closeDebit),
            closingCredit: Money(closeCredit),
          ),
        );
      }

      sumOpenDebit += openDebit;
      sumOpenCredit += openCredit;
      sumPeriodDebit += pDebit;
      sumPeriodCredit += pCredit;
      sumCloseDebit += closeDebit;
      sumCloseCredit += closeCredit;
    }

    return TrialBalance(
      from: from,
      to: to,
      entries: List.unmodifiable(entries),
      totalOpeningDebit: Money(sumOpenDebit),
      totalOpeningCredit: Money(sumOpenCredit),
      totalPeriodDebit: Money(sumPeriodDebit),
      totalPeriodCredit: Money(sumPeriodCredit),
      totalClosingDebit: Money(sumCloseDebit),
      totalClosingCredit: Money(sumCloseCredit),
    );
  }

  Map<String, dynamic> toJson() => {
    'postings': _postings.map((p) => p.toJson()).toList(),
    'nextId': _nextId,
  };

  factory Ledger.fromJson(Map<String, dynamic> json) {
    final ledger = Ledger();
    final list = json['postings'] as List<dynamic>? ?? const [];
    for (final item in list) {
      ledger.record(Posting.fromJson(item as Map<String, dynamic>));
    }
    if (json.containsKey('nextId')) {
      ledger._nextId = json['nextId'] as int;
    }
    return ledger;
  }
}
