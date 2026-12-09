import 'dart:math' as math;

import '../accounting/accounts.dart';
import '../accounting/statements.dart';
import '../formulas/liquidity.dart';
import '../model/enterprise.dart';
import '../model/obligation.dart';
import '../money.dart';
import '../reports/cash_reserve.dart';
import '../reports/efficiency_report.dart';
import 'case_definition.dart';

/// Чистая функция оценки прогресса и результатов учебного кейса (§4).
CaseEvaluationResult evaluateCase(Enterprise ent, CaseDefinition def) {
  final elapsedMonths = ent.monthlyReports.length;
  final totalMonths = def.durationMonths;
  final isTermCompleted = elapsedMonths >= totalMonths;
  final isCollapsed = ent.crisisLevel == CrisisLevel.bankruptcy;

  final goals = switch (def.id) {
    'case_01_start' => _evaluateCase01(ent, def),
    'case_02_shock' => _evaluateCase02(ent, def),
    'case_03_capex' => _evaluateCase03(ent, def),
    'case_04_crisis' => _evaluateCase04(ent, def),
    _ => const <CaseGoalStatus>[],
  };

  final achieved = goals.where((g) => g.isAchieved).length;
  final CaseVerdict verdict;
  if (isCollapsed) {
    verdict = CaseVerdict.failed;
  } else if (!isTermCompleted) {
    verdict = CaseVerdict.inProgress;
  } else if (achieved == goals.length && goals.isNotEmpty) {
    verdict = CaseVerdict.passed;
  } else if (achieved > 0) {
    verdict = CaseVerdict.partial;
  } else {
    verdict = CaseVerdict.failed;
  }

  return CaseEvaluationResult(
    caseDefinition: def,
    goals: goals,
    elapsedMonths: elapsedMonths,
    totalMonths: totalMonths,
    isTermCompleted: isTermCompleted,
    isCollapsed: isCollapsed,
    verdict: verdict,
  );
}

List<CaseGoalStatus> _evaluateCase01(Enterprise ent, CaseDefinition def) {
  // 1) 0 просрочек обязательств (ни текущих, ни исторических пеней)
  final overdueCount = ent.obligations
      .where((o) => !o.isFullyPaid && o.isOverdue)
      .length;
  final penaltyPostings = ent.ledger.postings
      .where((p) => p.tags.contains('penalty'))
      .length;
  final hasZeroOverdue = overdueCount == 0 && penaltyPostings == 0;

  // 2) Средний ROS >= 12% за последние 2 месяца
  double rosPct;
  if (ent.monthlyReports.length >= 2) {
    final last2 = ent.monthlyReports.sublist(ent.monthlyReports.length - 2);
    final rev =
        last2[0].incomeStatement.revenueNet +
        last2[1].incomeStatement.revenueNet;
    final profit =
        last2[0].incomeStatement.netProfit + last2[1].incomeStatement.netProfit;
    rosPct = rev > Money.zero ? (profit.kopecks / rev.kopecks * 100.0) : 0.0;
  } else if (ent.monthlyReports.length == 1) {
    final pnl = ent.monthlyReports.last.incomeStatement;
    rosPct = pnl.revenueNet > Money.zero
        ? (pnl.netProfit.kopecks / pnl.revenueNet.kopecks * 100.0)
        : 0.0;
  } else {
    final start = ent.preset.startDate;
    final pnl = generateIncomeStatement(
      ent.ledger,
      from: start,
      to: ent.currentDate,
    );
    rosPct = pnl.revenueNet > Money.zero
        ? (pnl.netProfit.kopecks / pnl.revenueNet.kopecks * 100.0)
        : 0.0;
  }
  final rosAchieved = rosPct >= 12.0;

  // 3) Доля порчи <= 4% в последнем месяце
  final double spoilagePct;
  final bool hasOutput;
  if (ent.monthlyReports.isNotEmpty) {
    final last = ent.monthlyReports.last;
    hasOutput = last.totalProduced > 0;
    spoilagePct = last.totalProduced > 0
        ? (last.totalSpoiled / last.totalProduced * 100.0)
        : 0.0;
  } else {
    hasOutput = ent.monthlyProduced > 0;
    spoilagePct = ent.monthlyProduced > 0
        ? (ent.monthlySpoiled / ent.monthlyProduced * 100.0)
        : 0.0;
  }
  final spoilageAchieved = hasOutput && spoilagePct <= 4.0;

  return [
    CaseGoalStatus(
      definition: def.goals[0],
      isAchieved: hasZeroOverdue,
      currentValueText: hasZeroOverdue
          ? '0'
          : '${overdueCount > 0 ? overdueCount : penaltyPostings}',
      progress: hasZeroOverdue ? 1.0 : 0.0,
    ),
    CaseGoalStatus(
      definition: def.goals[1],
      isAchieved: rosAchieved,
      currentValueText: '${_fmtPct(rosPct)}%',
      progress: (rosPct / 12.0).clamp(0.0, 1.0),
    ),
    CaseGoalStatus(
      definition: def.goals[2],
      isAchieved: spoilageAchieved,
      currentValueText: hasOutput ? '${_fmtPct(spoilagePct)}%' : '—',
      progress: hasOutput
          ? (spoilagePct <= 4.0 ? 1.0 : (4.0 / spoilagePct))
          : 0.0,
    ),
  ];
}

List<CaseGoalStatus> _evaluateCase02(Enterprise ent, CaseDefinition def) {
  final bs = generateBalanceSheet(ent.ledger, asOf: ent.currentDate);
  final k1Res = currentLiquidityRatio(
    currentAssets: bs.currentAssets,
    shortTermLiabilities: bs.currentLiabilities,
  );
  final k1 = k1Res.isDefined
      ? k1Res.valueOrThrow
      : (bs.currentAssets > Money.zero ? 9.99 : 0.0);
  final k1Achieved = k1 >= 1.50;

  final pnlTotal = generateIncomeStatement(
    ent.ledger,
    from: ent.preset.startDate,
    to: ent.currentDate,
  );
  final cumProfit = pnlTotal.netProfit;
  final profitAchieved = cumProfit > Money.zero;

  final overdraftDebt = ent.ledger.getBalance(Account.a51).credit;
  final noOverdraft = overdraftDebt == Money.zero;

  return [
    CaseGoalStatus(
      definition: def.goals[0],
      isAchieved: k1Achieved,
      currentValueText: k1.toStringAsFixed(2).replaceAll('.', ','),
      progress: (k1 / 1.50).clamp(0.0, 1.0),
    ),
    CaseGoalStatus(
      definition: def.goals[1],
      isAchieved: profitAchieved,
      currentValueText: _fmtByn(cumProfit),
      progress: profitAchieved ? 1.0 : 0.0,
    ),
    CaseGoalStatus(
      definition: def.goals[2],
      isAchieved: noOverdraft,
      currentValueText: _fmtByn(overdraftDebt),
      progress: noOverdraft ? 1.0 : 0.0,
    ),
  ];
}

List<CaseGoalStatus> _evaluateCase03(Enterprise ent, CaseDefinition def) {
  final ovenCond =
      ent.equipmentCondition['oven'] ??
      ent.equipmentCondition['oven_deck'] ??
      0.0;
  final ovenPct = ovenCond * 100.0;
  final ovenAchieved = ovenCond >= 0.80;

  // Годовая ROE (на основе накопительной чистой прибыли с начала кейса и среднего капитала)
  final bs = generateBalanceSheet(ent.ledger, asOf: ent.currentDate);
  final pnlTotal = generateIncomeStatement(
    ent.ledger,
    from: ent.preset.startDate,
    to: ent.currentDate,
  );
  final avgEquityKopecks =
      (ent.preset.initialEquity.kopecks + bs.totalEquity.kopecks) / 2.0;
  final days = math.max(1, ent.dayIndex);
  final annualizedProfitKopecks = pnlTotal.netProfit.kopecks * (365.0 / days);
  final roePct = avgEquityKopecks > 0
      ? (annualizedProfitKopecks / avgEquityKopecks) * 100.0
      : 0.0;
  final roeAchieved = roePct >= 35.0;

  // Эффект финансового рычага по последнему закрытому месяцу (или текущему MTD)
  final reportIdx = ent.monthlyReports.isNotEmpty
      ? ent.monthlyReports.length - 1
      : null;
  final eff = buildEfficiencyReport(
    enterprise: ent,
    monthlyReportIndex: reportIdx,
  );
  final efrRes = eff.solvency.financialLeverageEffect;
  final efrVal = efrRes.isDefined ? efrRes.valueOrThrow : 0.0;
  final efrAchieved = efrRes.isDefined && efrVal > 0.0;

  return [
    CaseGoalStatus(
      definition: def.goals[0],
      isAchieved: ovenAchieved,
      currentValueText: '${ovenPct.round()}%',
      progress: (ovenCond / 0.80).clamp(0.0, 1.0),
    ),
    CaseGoalStatus(
      definition: def.goals[1],
      isAchieved: roeAchieved,
      currentValueText: '${_fmtPct(roePct)}%',
      progress: (roePct / 35.0).clamp(0.0, 1.0),
    ),
    CaseGoalStatus(
      definition: def.goals[2],
      isAchieved: efrAchieved,
      currentValueText: efrRes.isDefined
          ? '${efrVal >= 0 ? '+' : ''}${_fmtPct(efrVal)} п.п.'
          : '—',
      progress: efrAchieved ? 1.0 : 0.0,
    ),
  ];
}

List<CaseGoalStatus> _evaluateCase04(Enterprise ent, CaseDefinition def) {
  final overdue = ent.totalOverdueAmount;
  final hasOverdueFlag = ent.obligations.any(
    (o) => !o.isFullyPaid && o.isOverdue,
  );
  final overdueZero = overdue == Money.zero && !hasOverdueFlag;

  final reports = ent.monthlyReports;
  final twoProfitableMonths =
      reports.length >= 2 &&
      reports[reports.length - 1].incomeStatement.operatingProfit >
          Money.zero &&
      reports[reports.length - 2].incomeStatement.operatingProfit > Money.zero;
  var profitableStreak = 0;
  for (var i = reports.length - 1; i >= 0; i--) {
    if (reports[i].incomeStatement.operatingProfit > Money.zero) {
      profitableStreak++;
    } else {
      break;
    }
  }
  final streakDisplay = math.min(2, profitableStreak);

  final freeCash = computeCashReserve(ent).freeCash;
  final freeCashAchieved = freeCash >= const Money(500000);

  return [
    CaseGoalStatus(
      definition: def.goals[0],
      isAchieved: overdueZero,
      currentValueText: _fmtByn(overdue),
      progress: overdueZero ? 1.0 : 0.0,
    ),
    CaseGoalStatus(
      definition: def.goals[1],
      isAchieved: twoProfitableMonths,
      currentValueText: '$streakDisplay из 2 мес.',
      progress: (streakDisplay / 2.0).clamp(0.0, 1.0),
    ),
    CaseGoalStatus(
      definition: def.goals[2],
      isAchieved: freeCashAchieved,
      currentValueText: _fmtByn(freeCash),
      progress: (freeCash.kopecks / 500000.0).clamp(0.0, 1.0),
    ),
  ];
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
