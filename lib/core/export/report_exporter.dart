import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

import '../../engine/accounting/statements.dart';
import '../../engine/formulas/result.dart';
import '../../engine/money.dart';
import '../../engine/reports/efficiency_report.dart';
import '../format/money_format.dart';

/// Поддерживаемые форматы экспорта финансовых отчётов.
enum ReportExportFormat {
  markdown('md', 'Markdown (.md)'),
  csv('csv', 'Таблица CSV (.csv)');

  final String extension;
  final String label;

  const ReportExportFormat(this.extension, this.label);
}

/// Экспорт закрытых и текущих отчётов в `.md` и `.csv` (для отчётов по практике/зачёту).
abstract final class ReportExporter {
  /// Возвращает каталог `Documents/EconomicLab_Exports` с фолбэком в `Directory.systemTemp`
  /// в headless/тестовых окружениях без платформенного канала `path_provider`.
  static Future<Directory> resolveExportsDirectory() async {
    Directory baseDir;
    try {
      baseDir = await getApplicationDocumentsDirectory();
    } on MissingPluginException {
      baseDir = Directory.systemTemp;
    } catch (_) {
      baseDir = Directory.systemTemp;
    }
    final exportsDir = Directory('${baseDir.path}/EconomicLab_Exports');
    if (!await exportsDir.exists()) {
      await exportsDir.create(recursive: true);
    }
    return exportsDir;
  }

  /// Формирует аккуратный Markdown-отчёт (`.md`) по всем основным формам и показателям РБ.
  static String buildMarkdownReport({
    required String enterpriseName,
    required String periodLabel,
    required String asOfLabel,
    required IncomeStatement pnl,
    required MarginalStatement margin,
    required CashFlowStatement cashFlow,
    required BalanceSheet balance,
    EfficiencyReport? efficiency,
    String? prevPeriodLabel,
    IncomeStatement? prevPnl,
    MarginalStatement? prevMargin,
    CashFlowStatement? prevCashFlow,
    BalanceSheet? prevBalance,
  }) {
    final buf = StringBuffer();
    final hasPrev = prevPeriodLabel != null && prevPnl != null;

    buf.writeln('# Финансовый отчёт — $enterpriseName');
    buf.writeln();
    buf.writeln('- **Период:** $periodLabel ($asOfLabel)');
    if (hasPrev) {
      buf.writeln('- **Сравнение с периодом:** $prevPeriodLabel');
    }
    buf.writeln(
      '- **Примечание:** сформировано в учебном симуляторе «Экономическая лаборатория»',
    );
    buf.writeln();

    // 1. ОПиУ
    buf.writeln('## 1. Отчёт о прибылях и убытках (ОПиУ)');
    buf.writeln();
    if (hasPrev) {
      buf.writeln('| Статья | $periodLabel | $prevPeriodLabel | Δ % |');
      buf.writeln('|---|---:|---:|---:|');
    } else {
      buf.writeln('| Статья | $periodLabel |');
      buf.writeln('|---|---:|');
    }

    void addMoneyRow(String title, Money cur, Money? prev) {
      if (hasPrev && prev != null) {
        buf.writeln(
          '| $title | ${_fmtMoney(cur)} | ${_fmtMoney(prev)} | ${_fmtDeltaPct(cur, prev)} |',
        );
      } else {
        buf.writeln('| $title | ${_fmtMoney(cur)} |');
      }
    }

    addMoneyRow('Выручка без НДС', pnl.revenueNet, prevPnl?.revenueNet);
    addMoneyRow(
      'Себестоимость реализации',
      pnl.costOfGoodsSold,
      prevPnl?.costOfGoodsSold,
    );
    addMoneyRow('Валовая прибыль', pnl.grossProfit, prevPnl?.grossProfit);
    addMoneyRow(
      'Управленческие расходы',
      pnl.administrativeExpenses,
      prevPnl?.administrativeExpenses,
    );
    addMoneyRow(
      'Расходы на реализацию',
      pnl.sellingExpenses,
      prevPnl?.sellingExpenses,
    );
    addMoneyRow(
      '**Прибыль от реализации**',
      pnl.operatingProfit,
      prevPnl?.operatingProfit,
    );
    addMoneyRow(
      'Проценты по кредиту',
      pnl.interestExpense,
      prevPnl?.interestExpense,
    );
    addMoneyRow('Прочие доходы', pnl.otherIncome, prevPnl?.otherIncome);
    addMoneyRow('Прочие расходы', pnl.otherExpenses, prevPnl?.otherExpenses);
    addMoneyRow('Налог на прибыль (20%)', pnl.incomeTax, prevPnl?.incomeTax);
    addMoneyRow('**Чистая прибыль**', pnl.netProfit, prevPnl?.netProfit);
    buf.writeln();

    // 2. Маржинальный (CVP)
    buf.writeln('## 2. Маржинальный анализ (CVP)');
    buf.writeln();
    if (hasPrev && prevMargin != null) {
      buf.writeln('| Показатель | $periodLabel | $prevPeriodLabel | Δ % |');
      buf.writeln('|---|---:|---:|---:|');
    } else {
      buf.writeln('| Показатель | $periodLabel |');
      buf.writeln('|---|---:|');
    }
    addMoneyRow(
      'Переменные затраты',
      margin.variableCosts,
      prevMargin?.variableCosts,
    );
    addMoneyRow(
      '**Маржинальный доход**',
      margin.contributionMargin,
      prevMargin?.contributionMargin,
    );
    addMoneyRow(
      'Постоянные затраты',
      margin.fixedCosts,
      prevMargin?.fixedCosts,
    );
    final bep = _breakEven(margin);
    final prevBep = prevMargin != null ? _breakEven(prevMargin) : null;
    addMoneyRow('Точка безубыточности', bep, prevBep);
    buf.writeln();

    // 3. ДДС
    buf.writeln('## 3. Отчёт о движении денежных средств (ДДС)');
    buf.writeln();
    if (hasPrev && prevCashFlow != null) {
      buf.writeln('| Поток | $periodLabel | $prevPeriodLabel | Δ % |');
      buf.writeln('|---|---:|---:|---:|');
    } else {
      buf.writeln('| Поток | $periodLabel |');
      buf.writeln('|---|---:|');
    }
    addMoneyRow(
      'Остаток на начало периода',
      cashFlow.beginningCash,
      prevCashFlow?.beginningCash,
    );
    addMoneyRow(
      'Чистый денежный поток (операционный)',
      cashFlow.netOperatingCashFlow,
      prevCashFlow?.netOperatingCashFlow,
    );
    addMoneyRow(
      'Чистый денежный поток (инвестиционный)',
      cashFlow.netInvestingCashFlow,
      prevCashFlow?.netInvestingCashFlow,
    );
    addMoneyRow(
      'Чистый денежный поток (финансовый)',
      cashFlow.netFinancingCashFlow,
      prevCashFlow?.netFinancingCashFlow,
    );
    addMoneyRow(
      '**Остаток на конец периода**',
      cashFlow.endingCash,
      prevCashFlow?.endingCash,
    );
    buf.writeln();

    // 4. Баланс
    buf.writeln('## 4. Бухгалтерский баланс ($asOfLabel)');
    buf.writeln();
    if (hasPrev && prevBalance != null) {
      buf.writeln('| Раздел баланса | $periodLabel | $prevPeriodLabel | Δ % |');
      buf.writeln('|---|---:|---:|---:|');
    } else {
      buf.writeln('| Раздел баланса | $periodLabel |');
      buf.writeln('|---|---:|');
    }
    addMoneyRow(
      'Основные средства (остаточная)',
      balance.fixedAssetsNet,
      prevBalance?.fixedAssetsNet,
    );
    addMoneyRow(
      'Запасы',
      balance.totalInventories,
      prevBalance?.totalInventories,
    );
    addMoneyRow('Денежные средства', balance.totalCash, prevBalance?.totalCash);
    addMoneyRow(
      '**ИТОГО АКТИВЫ**',
      balance.totalAssets,
      prevBalance?.totalAssets,
    );
    addMoneyRow(
      'Собственный капитал',
      balance.totalEquity,
      prevBalance?.totalEquity,
    );
    addMoneyRow(
      'Долгосрочные обязательства',
      balance.longTermLiabilities,
      prevBalance?.longTermLiabilities,
    );
    addMoneyRow(
      'Краткосрочные обязательства',
      balance.currentLiabilities,
      prevBalance?.currentLiabilities,
    );
    addMoneyRow(
      '**ИТОГО ПАССИВЫ**',
      balance.totalLiabilitiesAndEquity,
      prevBalance?.totalLiabilitiesAndEquity,
    );
    buf.writeln();

    // 5. Эффективность РБ
    if (efficiency != null) {
      buf.writeln('## 5. Эффективность и платёжеспособность (ориентиры РБ)');
      buf.writeln();
      buf.writeln('| Показатель | Значение | Норматив |');
      buf.writeln('|---|---:|---|');
      buf.writeln(
        '| ROS (рентабельность продаж) | ${_fmtPct(efficiency.profitability.rosOperating)} | — |',
      );
      buf.writeln(
        '| ROE (рентабельность капитала, год.) | ${_fmtPct(efficiency.profitability.roeAnnualized)} | — |',
      );
      buf.writeln(
        '| Фондоотдача | ${_fmtRatio(efficiency.resources.capitalProductivityAnnual)} | — |',
      );
      buf.writeln(
        '| К1 (текущая ликвидность) | ${_fmtRatio(efficiency.solvency.k1CurrentLiquidity)} | ≥ 1,50 |',
      );
      buf.writeln(
        '| К2 (обеспеченность СОС) | ${_fmtRatio(efficiency.solvency.k2OwnWorkingCapital)} | ≥ 0,20 |',
      );
      buf.writeln(
        '| К3 (обязательства к активам) | ${_fmtRatio(efficiency.solvency.k3LiabilitiesToAssets)} | ≤ 0,85 |',
      );
    }

    return buf.toString();
  }

  /// Формирует CSV-таблицу с разделителем `;` и UTF-8 BOM для открытия в Excel.
  static String buildCsvReport({
    required String enterpriseName,
    required String periodLabel,
    required String asOfLabel,
    required IncomeStatement pnl,
    required MarginalStatement margin,
    required CashFlowStatement cashFlow,
    required BalanceSheet balance,
    EfficiencyReport? efficiency,
    String? prevPeriodLabel,
    IncomeStatement? prevPnl,
    MarginalStatement? prevMargin,
    CashFlowStatement? prevCashFlow,
    BalanceSheet? prevBalance,
  }) {
    final buf = StringBuffer('\uFEFF');
    final prevHeader = prevPeriodLabel ?? 'Прошлый период';
    buf.writeln('Предприятие;$enterpriseName');
    buf.writeln('Период;$periodLabel ($asOfLabel)');
    buf.writeln(
      'Раздел;Показатель;$periodLabel (Br);$prevHeader (Br);Дельта (%)',
    );

    void row(String section, String name, Money cur, Money? prev) {
      final curStr = cur.toByn().toStringAsFixed(2).replaceAll('.', ',');
      final prevStr = prev != null
          ? prev.toByn().toStringAsFixed(2).replaceAll('.', ',')
          : '—';
      final deltaStr = prev != null ? _fmtDeltaPct(cur, prev) : '—';
      buf.writeln(
        '${_csvCell(section)};${_csvCell(name)};$curStr;$prevStr;${_csvCell(deltaStr)}',
      );
    }

    row('ОПиУ', 'Выручка без НДС', pnl.revenueNet, prevPnl?.revenueNet);
    row(
      'ОПиУ',
      'Себестоимость реализации',
      pnl.costOfGoodsSold,
      prevPnl?.costOfGoodsSold,
    );
    row('ОПиУ', 'Валовая прибыль', pnl.grossProfit, prevPnl?.grossProfit);
    row(
      'ОПиУ',
      'Управленческие расходы',
      pnl.administrativeExpenses,
      prevPnl?.administrativeExpenses,
    );
    row(
      'ОПиУ',
      'Расходы на реализацию',
      pnl.sellingExpenses,
      prevPnl?.sellingExpenses,
    );
    row(
      'ОПиУ',
      'Прибыль от реализации',
      pnl.operatingProfit,
      prevPnl?.operatingProfit,
    );
    row(
      'ОПиУ',
      'Проценты по кредиту',
      pnl.interestExpense,
      prevPnl?.interestExpense,
    );
    row('ОПиУ', 'Прочие доходы', pnl.otherIncome, prevPnl?.otherIncome);
    row('ОПиУ', 'Прочие расходы', pnl.otherExpenses, prevPnl?.otherExpenses);
    row('ОПиУ', 'Налог на прибыль (20%)', pnl.incomeTax, prevPnl?.incomeTax);
    row('ОПиУ', 'Чистая прибыль', pnl.netProfit, prevPnl?.netProfit);

    row(
      'CVP',
      'Переменные затраты',
      margin.variableCosts,
      prevMargin?.variableCosts,
    );
    row(
      'CVP',
      'Маржинальный доход',
      margin.contributionMargin,
      prevMargin?.contributionMargin,
    );
    row('CVP', 'Постоянные затраты', margin.fixedCosts, prevMargin?.fixedCosts);
    row(
      'CVP',
      'Точка безубыточности',
      _breakEven(margin),
      prevMargin != null ? _breakEven(prevMargin) : null,
    );

    row(
      'ДДС',
      'Остаток на начало периода',
      cashFlow.beginningCash,
      prevCashFlow?.beginningCash,
    );
    row(
      'ДДС',
      'Чистый операционный поток',
      cashFlow.netOperatingCashFlow,
      prevCashFlow?.netOperatingCashFlow,
    );
    row(
      'ДДС',
      'Чистый инвестиционный поток',
      cashFlow.netInvestingCashFlow,
      prevCashFlow?.netInvestingCashFlow,
    );
    row(
      'ДДС',
      'Чистый финансовый поток',
      cashFlow.netFinancingCashFlow,
      prevCashFlow?.netFinancingCashFlow,
    );
    row(
      'ДДС',
      'Остаток на конец периода',
      cashFlow.endingCash,
      prevCashFlow?.endingCash,
    );

    row(
      'Баланс',
      'Основные средства (остаточная)',
      balance.fixedAssetsNet,
      prevBalance?.fixedAssetsNet,
    );
    row(
      'Баланс',
      'Запасы',
      balance.totalInventories,
      prevBalance?.totalInventories,
    );
    row(
      'Баланс',
      'Денежные средства',
      balance.totalCash,
      prevBalance?.totalCash,
    );
    row(
      'Баланс',
      'Итого активы',
      balance.totalAssets,
      prevBalance?.totalAssets,
    );
    row(
      'Баланс',
      'Собственный капитал',
      balance.totalEquity,
      prevBalance?.totalEquity,
    );
    row(
      'Баланс',
      'Обязательства итого',
      balance.longTermLiabilities + balance.currentLiabilities,
      prevBalance != null
          ? prevBalance.longTermLiabilities + prevBalance.currentLiabilities
          : null,
    );

    if (efficiency != null) {
      buf.writeln(
        'РБ;ROS (%);${_csvCell(_fmtPct(efficiency.profitability.rosOperating))};—;—',
      );
      buf.writeln(
        'РБ;ROE (год., %);${_csvCell(_fmtPct(efficiency.profitability.roeAnnualized))};—;—',
      );
      buf.writeln(
        'РБ;Фондоотдача;${_csvCell(_fmtRatio(efficiency.resources.capitalProductivityAnnual))};—;—',
      );
      buf.writeln(
        'РБ;К1 (тек. ликв. >= 1,50);${_csvCell(_fmtRatio(efficiency.solvency.k1CurrentLiquidity))};—;—',
      );
      buf.writeln(
        'РБ;К2 (СОС >= 0,20);${_csvCell(_fmtRatio(efficiency.solvency.k2OwnWorkingCapital))};—;—',
      );
      buf.writeln(
        'РБ;К3 (обязат. <= 0,85);${_csvCell(_fmtRatio(efficiency.solvency.k3LiabilitiesToAssets))};—;—',
      );
    }

    return buf.toString();
  }

  /// Сохраняет отчёт на диск и возвращает созданный [File].
  static Future<File> exportToFile({
    required ReportExportFormat format,
    required String enterpriseName,
    required String periodLabel,
    required String asOfLabel,
    required IncomeStatement pnl,
    required MarginalStatement margin,
    required CashFlowStatement cashFlow,
    required BalanceSheet balance,
    EfficiencyReport? efficiency,
    String? prevPeriodLabel,
    IncomeStatement? prevPnl,
    MarginalStatement? prevMargin,
    CashFlowStatement? prevCashFlow,
    BalanceSheet? prevBalance,
    Directory? directoryOverride,
  }) async {
    final dir = directoryOverride ?? await resolveExportsDirectory();
    if (!dir.existsSync()) {
      dir.createSync(recursive: true);
    }

    final content = switch (format) {
      ReportExportFormat.markdown => buildMarkdownReport(
        enterpriseName: enterpriseName,
        periodLabel: periodLabel,
        asOfLabel: asOfLabel,
        pnl: pnl,
        margin: margin,
        cashFlow: cashFlow,
        balance: balance,
        efficiency: efficiency,
        prevPeriodLabel: prevPeriodLabel,
        prevPnl: prevPnl,
        prevMargin: prevMargin,
        prevCashFlow: prevCashFlow,
        prevBalance: prevBalance,
      ),
      ReportExportFormat.csv => buildCsvReport(
        enterpriseName: enterpriseName,
        periodLabel: periodLabel,
        asOfLabel: asOfLabel,
        pnl: pnl,
        margin: margin,
        cashFlow: cashFlow,
        balance: balance,
        efficiency: efficiency,
        prevPeriodLabel: prevPeriodLabel,
        prevPnl: prevPnl,
        prevMargin: prevMargin,
        prevCashFlow: prevCashFlow,
        prevBalance: prevBalance,
      ),
    };

    final safePeriod = periodLabel
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-zа-я0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    final fileName =
        'report_${safePeriod.isEmpty ? 'current' : safePeriod}.${format.extension}';
    final file = File('${dir.path}/$fileName');
    file.writeAsStringSync(content);
    return file;
  }

  static Money _breakEven(MarginalStatement m) {
    if (m.contributionMarginRatio <= 0 || !m.fixedCosts.isPositive) {
      return Money.zero;
    }
    return Money((m.fixedCosts.kopecks / m.contributionMarginRatio).round());
  }

  static String _fmtMoney(Money m) {
    final sign = m < Money.zero ? '−' : '';
    return '$sign${formatMoney(m.abs())}';
  }

  static String _fmtDeltaPct(Money cur, Money prev) {
    if (prev.kopecks == 0) return '—';
    final pct = ((cur.kopecks - prev.kopecks) / prev.kopecks.abs()) * 100.0;
    final sign = pct > 0.05 ? '+' : (pct < -0.05 ? '−' : '');
    return '$sign${pct.abs().toStringAsFixed(1).replaceAll('.', ',')}%';
  }

  static String _fmtPct(FormulaResult<double> r) {
    if (!r.isDefined) return '—';
    return '${r.valueOrThrow.toStringAsFixed(1).replaceAll('.', ',')}%';
  }

  static String _fmtRatio(FormulaResult<double> r) {
    if (!r.isDefined) return '—';
    return r.valueOrThrow.toStringAsFixed(2).replaceAll('.', ',');
  }

  static String _csvCell(String raw) {
    final escaped = raw.replaceAll('"', '""');
    return escaped.contains(';') || escaped.contains('\n')
        ? '"$escaped"'
        : escaped;
  }
}
