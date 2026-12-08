import '../calendar.dart';
import '../money.dart';
import 'monthly_report.dart';

/// Структурированные автоматические выводы по итогам закрытого месяца.
///
/// Чистый Dart без зависимостей от Flutter (AGENTS.md §5).
class MonthSummary {
  /// Закрытый отчётный месяц.
  final SimDate month;

  /// Чистая прибыль за месяц.
  final Money netProfit;

  /// Изменение чистой прибыли к предыдущему закрытому месяцу (если он был).
  final Money? profitDeltaVsPrev;

  /// Выручка без НДС за месяц.
  final Money revenueNet;

  /// Остаток денежных средств на конец месяца.
  final Money endingCash;

  /// Чистое изменение денег за месяц (по ДДС).
  final Money netCashFlow;

  /// Рентабельность продаж (ROS чистая, %).
  final double rosPercent;

  /// Количество списанных (испорченных) изделий за месяц.
  final int spoilageCount;

  /// Доля списаний от выпуска (%).
  final double spoilageRatePercent;

  /// Краткий заголовок-вердикт по итогам месяца.
  final String headline;

  /// Пояснение главного фактора финансового результата.
  final String mainFactorNote;

  /// Пояснение расхождения между прибылью и деньгами на счёте.
  final String profitVsCashNote;

  /// Практическая рекомендация на следующий месяц.
  final String recommendation;

  const MonthSummary({
    required this.month,
    required this.netProfit,
    required this.profitDeltaVsPrev,
    required this.revenueNet,
    required this.endingCash,
    required this.netCashFlow,
    required this.rosPercent,
    required this.spoilageCount,
    required this.spoilageRatePercent,
    required this.headline,
    required this.mainFactorNote,
    required this.profitVsCashNote,
    required this.recommendation,
  });

  bool get isProfitable => netProfit >= Money.zero;
}

/// Формирует автоматические выводы по последнему закрытому месяцу из [reports].
///
/// Возвращает `null`, если ещё нет ни одного закрытого месяца.
MonthSummary? buildLastMonthSummary(List<MonthlyReport> reports) {
  if (reports.isEmpty) return null;

  final latest = reports.last;
  final prev = reports.length >= 2 ? reports[reports.length - 2] : null;

  final pnl = latest.incomeStatement;
  final cf = latest.cashFlowStatement;
  final netProfit = pnl.netProfit;
  final revenueNet = pnl.revenueNet;
  final profitDelta = prev != null
      ? netProfit - prev.incomeStatement.netProfit
      : null;

  final rosPercent = revenueNet > Money.zero
      ? (netProfit.kopecks / revenueNet.kopecks * 100.0)
      : 0.0;

  final spoilageRate = latest.totalProduced > 0
      ? (latest.totalSpoiled / latest.totalProduced * 100.0)
      : 0.0;

  final netCashFlow = cf.netCashFlow;

  final headline = _buildHeadline(netProfit: netProfit, rosPercent: rosPercent);
  final mainFactorNote = _buildMainFactorNote(
    latest: latest,
    prev: prev,
    profitDelta: profitDelta,
    spoilageRate: spoilageRate,
    rosPercent: rosPercent,
  );
  final profitVsCashNote = _buildProfitVsCashNote(
    netProfit: netProfit,
    netCashFlow: netCashFlow,
    depreciation: latest.depreciationExpense,
    cfFinancing: cf.netFinancingCashFlow,
  );
  final recommendation = _buildRecommendation(
    netProfit: netProfit,
    endingCash: latest.endingCash,
    spoilageRate: spoilageRate,
    rosPercent: rosPercent,
  );

  return MonthSummary(
    month: latest.month,
    netProfit: netProfit,
    profitDeltaVsPrev: profitDelta,
    revenueNet: revenueNet,
    endingCash: latest.endingCash,
    netCashFlow: netCashFlow,
    rosPercent: rosPercent,
    spoilageCount: latest.totalSpoiled,
    spoilageRatePercent: spoilageRate,
    headline: headline,
    mainFactorNote: mainFactorNote,
    profitVsCashNote: profitVsCashNote,
    recommendation: recommendation,
  );
}

String _fmtByn(Money m) {
  final negative = m.kopecks < 0;
  final absByn = (m.kopecks.abs() / 100.0).round();
  final digits = absByn.toString();
  final buf = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    final posFromRight = digits.length - i;
    if (i > 0 && posFromRight % 3 == 0) {
      buf.write(' ');
    }
    buf.write(digits[i]);
  }
  return '${negative ? '−' : ''}$buf Br';
}

String _fmtPct(double v) => v.toStringAsFixed(1).replaceAll('.', ',');

String _buildHeadline({required Money netProfit, required double rosPercent}) {
  if (netProfit > Money.zero) {
    return 'Месяц закрыт с прибылью +${_fmtByn(netProfit)} (рентабельность ${_fmtPct(rosPercent)}%).';
  }
  if (netProfit < Money.zero) {
    return 'Месяц закрыт с убытком ${_fmtByn(netProfit)}.';
  }
  return 'Месяц закрыт в ноль (выручка покрыла все затраты).';
}

String _buildMainFactorNote({
  required MonthlyReport latest,
  required MonthlyReport? prev,
  required Money? profitDelta,
  required double spoilageRate,
  required double rosPercent,
}) {
  final parts = <String>[];

  if (profitDelta != null && prev != null) {
    if (profitDelta > const Money(10000)) {
      parts.add(
        'Чистая прибыль выросла на +${_fmtByn(profitDelta)} к прошлому месяцу.',
      );
    } else if (profitDelta < const Money(-10000)) {
      parts.add(
        'Чистая прибыль снизилась на ${_fmtByn(-profitDelta)} к прошлому месяцу.',
      );
    } else {
      parts.add('Результат стабилен относительно прошлого месяца.');
    }
  } else {
    parts.add(
      'Выручка без НДС составила ${_fmtByn(latest.incomeStatement.revenueNet)}, продано ${latest.totalSold} шт.',
    );
  }

  if (spoilageRate >= 5.0) {
    parts.add(
      'Высокие списания нераспроданной продукции (${_fmtPct(spoilageRate)}%, ${latest.totalSpoiled} шт.) заметно снизили маржу.',
    );
  } else if (latest.incomeStatement.otherExpenses > const Money(50000)) {
    parts.add(
      'На результат повлияли прочие/разовые расходы (${_fmtByn(latest.incomeStatement.otherExpenses)}).',
    );
  } else if (rosPercent >= 6.0) {
    parts.add(
      'Выручка уверенно покрыла постоянные затраты, ФОТ и амортизацию.',
    );
  } else if (latest.incomeStatement.netProfit < Money.zero) {
    parts.add(
      'Маржинального дохода не хватило на покрытие постоянных расходов и разовых затрат.',
    );
  }

  return parts.join(' ');
}

String _buildProfitVsCashNote({
  required Money netProfit,
  required Money netCashFlow,
  required Money depreciation,
  required Money cfFinancing,
}) {
  final diff = netCashFlow - netProfit;
  if (diff.kopecks.abs() < 20000) {
    return 'Деньги на счёте изменились на ${netCashFlow >= Money.zero ? '+' : ''}${_fmtByn(netCashFlow)} — почти вровень с чистой прибылью.';
  }
  if (netCashFlow < netProfit) {
    final reasons = <String>[];
    if (cfFinancing < Money.zero) {
      reasons.add('погашение основного долга по кредиту');
    }
    reasons.add('график оплаты налогов, зарплаты и закупок сырья');
    return 'Прибыль ≠ деньги: денежный поток (${netCashFlow >= Money.zero ? '+' : ''}${_fmtByn(netCashFlow)}) ниже прибыли из-за ${reasons.join(' и ')}.';
  }
  return 'Прибыль ≠ деньги: денежный поток (${netCashFlow >= Money.zero ? '+' : ''}${_fmtByn(netCashFlow)}) выше прибыли, в том числе за счёт неденежной амортизации (${_fmtByn(depreciation)}) и сдвига оплат на следующий месяц.';
}

String _buildRecommendation({
  required Money netProfit,
  required Money endingCash,
  required double spoilageRate,
  required double rosPercent,
}) {
  if (endingCash < const Money(500000)) {
    return 'Резерв денег невелик (${_fmtByn(endingCash)}) — проверьте календарь платежей, чтобы избежать кассового разрыва.';
  }
  if (spoilageRate >= 5.0) {
    return 'Снизьте суточный план выпуска в разделе «Управление», чтобы сократить списания.';
  }
  if (netProfit < Money.zero || rosPercent < 4.0) {
    return 'Откройте «Эффективность → Продукты» и «Отчёты → Маржинальный», чтобы проверить наценку и точку безубыточности.';
  }
  return 'Показатели устойчивые — можно тестировать изменения цен и плана в «Управлении» или «Сценариях».';
}
