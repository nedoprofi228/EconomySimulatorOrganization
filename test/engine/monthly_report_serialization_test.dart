import 'package:economic_lab/engine/calendar.dart';
import 'package:economic_lab/engine/money.dart';
import 'package:economic_lab/engine/reports/monthly_report.dart';
import 'package:economic_lab/engine/settings/sim_settings.dart';
import 'package:economic_lab/engine/simulation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('E01: MonthlyReport full serialization & product counters', () {
    test(
      '35-day simulation populates all MonthlyReport fields, resets monthly maps on Feb 1, and preserves every BalanceSheet field on round-trip',
      () {
        final defaults = SimSettings.defaults();
        final settings = defaults.copyWith(
          simulation: defaults.simulation.copyWith(
            demandNoise: 0.0,
            purchaseInflationYearly: 0.0,
          ),
        );
        final sim = Simulation.fromPreset(
          settings: settings,
          seed: 42,
          registerEvents: false,
        );

        sim.runDays(35);

        // Январь закрыт (1 отчёт), текущая дата 5 февраля 2026
        expect(sim.currentDate, equals(const SimDate(2026, 2, 5)));
        expect(sim.enterprise.monthlyReports.length, equals(1));

        final jan = sim.enterprise.monthlyReports.first;

        // Операционная сводка января
        expect(jan.headcount, equals(8));
        expect(jan.bakersCount, equals(4));
        expect(jan.payrollGross, equals(const Money(1140000))); // 11 400 Br
        expect(
          jan.payrollEmployerContributions,
          equals(const Money(394440)),
        ); // 3 944.40 Br
        expect(jan.materialCosts > Money.zero, isTrue);
        expect(jan.depreciationExpense, equals(const Money(95000))); // 950 Br
        expect(
          jan.activeFixedAssetsGross,
          equals(const Money(5700000)),
        ); // 57 000 Br

        // Продуктовые счётчики января
        expect(
          jan.producedByProduct.keys,
          containsAll(['baton', 'bun', 'croissant']),
        );
        expect(
          jan.soldByProduct.keys,
          containsAll(['baton', 'bun', 'croissant']),
        );
        expect(
          jan.producedByProduct.values.fold<int>(0, (s, v) => s + v),
          equals(jan.totalProduced),
        );
        expect(
          jan.soldByProduct.values.fold<int>(0, (s, v) => s + v),
          equals(jan.totalSold),
        );
        final sumProdRev = jan.revenueNetByProduct.values.fold<Money>(
          Money.zero,
          (s, v) => s + v,
        );
        expect(sumProdRev, equals(jan.incomeStatement.revenueNet));
        final sumProdVarCost = jan.variableCostByProduct.values.fold<Money>(
          Money.zero,
          (s, v) => s + v,
        );
        expect(sumProdVarCost > Money.zero, isTrue);

        // В феврале счётчики за 4 дня (1..4 фев) строго меньше январских
        final febProduced = sim.enterprise.monthlyProducedByProduct.values
            .fold<int>(0, (s, v) => s + v);
        expect(febProduced, equals(sim.enterprise.monthlyProduced));
        expect(febProduced, lessThan(jan.totalProduced));

        // Полный round-trip JSON без потери ни одного поля BalanceSheet
        final jsonMap = jan.toJson();
        final restored = MonthlyReport.fromJson(jsonMap);

        final bsOrig = jan.balanceSheet;
        final bsRest = restored.balanceSheet;
        expect(bsRest.asOf, equals(bsOrig.asOf));
        expect(bsRest.fixedAssetsGross, equals(bsOrig.fixedAssetsGross));
        expect(
          bsRest.accumulatedDepreciation,
          equals(bsOrig.accumulatedDepreciation),
        );
        expect(bsRest.fixedAssetsNet, equals(bsOrig.fixedAssetsNet));
        expect(
          bsRest.constructionInProgress,
          equals(bsOrig.constructionInProgress),
        );
        expect(bsRest.nonCurrentAssets, equals(bsOrig.nonCurrentAssets));
        expect(bsRest.materials, equals(bsOrig.materials));
        expect(bsRest.workInProgress, equals(bsOrig.workInProgress));
        expect(bsRest.finishedGoods, equals(bsOrig.finishedGoods));
        expect(bsRest.totalInventories, equals(bsOrig.totalInventories));
        expect(bsRest.vatReceivable, equals(bsOrig.vatReceivable));
        expect(bsRest.accountsReceivable, equals(bsOrig.accountsReceivable));
        expect(bsRest.cashRegister, equals(bsOrig.cashRegister));
        expect(bsRest.bankAccount, equals(bsOrig.bankAccount));
        expect(bsRest.cashInTransit, equals(bsOrig.cashInTransit));
        expect(bsRest.totalCash, equals(bsOrig.totalCash));
        expect(bsRest.currentAssets, equals(bsOrig.currentAssets));
        expect(bsRest.totalAssets, equals(bsOrig.totalAssets));
        expect(bsRest.charterCapital, equals(bsOrig.charterCapital));
        expect(bsRest.retainedEarnings, equals(bsOrig.retainedEarnings));
        expect(bsRest.currentYearProfit, equals(bsOrig.currentYearProfit));
        expect(bsRest.totalEquity, equals(bsOrig.totalEquity));
        expect(bsRest.longTermLoans, equals(bsOrig.longTermLoans));
        expect(bsRest.longTermLiabilities, equals(bsOrig.longTermLiabilities));
        expect(bsRest.shortTermLoans, equals(bsOrig.shortTermLoans));
        expect(
          bsRest.accountsPayableSuppliers,
          equals(bsOrig.accountsPayableSuppliers),
        );
        expect(bsRest.taxesPayable, equals(bsOrig.taxesPayable));
        expect(
          bsRest.socialInsurancePayable,
          equals(bsOrig.socialInsurancePayable),
        );
        expect(bsRest.payrollPayable, equals(bsOrig.payrollPayable));
        expect(bsRest.otherPayables, equals(bsOrig.otherPayables));
        expect(bsRest.currentLiabilities, equals(bsOrig.currentLiabilities));
        expect(
          bsRest.totalLiabilitiesAndEquity,
          equals(bsOrig.totalLiabilitiesAndEquity),
        );
        expect(bsRest.isBalanced, isTrue);

        // ДДС и Маржинальный отчёт тоже сохранены до копейки
        expect(
          restored.cashFlowStatement.operatingInflows,
          equals(jan.cashFlowStatement.operatingInflows),
        );
        expect(
          restored.cashFlowStatement.beginningCash,
          equals(jan.cashFlowStatement.beginningCash),
        );
        expect(
          restored.cashFlowStatement.netFinancingCashFlow,
          equals(jan.cashFlowStatement.netFinancingCashFlow),
        );
        expect(
          restored.marginalStatement.variableCosts,
          equals(jan.marginalStatement.variableCosts),
        );

        // Новые поля операционной сводки сохранились
        expect(restored.headcount, equals(jan.headcount));
        expect(restored.bakersCount, equals(jan.bakersCount));
        expect(restored.payrollGross, equals(jan.payrollGross));
        expect(
          restored.payrollEmployerContributions,
          equals(jan.payrollEmployerContributions),
        );
        expect(restored.materialCosts, equals(jan.materialCosts));
        expect(restored.depreciationExpense, equals(jan.depreciationExpense));
        expect(
          restored.activeFixedAssetsGross,
          equals(jan.activeFixedAssetsGross),
        );
        expect(restored.producedByProduct, equals(jan.producedByProduct));
        expect(restored.soldByProduct, equals(jan.soldByProduct));
        expect(restored.revenueNetByProduct, equals(jan.revenueNetByProduct));
        expect(
          restored.variableCostByProduct,
          equals(jan.variableCostByProduct),
        );
      },
    );

    test(
      'Backward compatibility: loads minimal legacy JSON without balanceSheet or new operational keys',
      () {
        final legacyJson = <String, dynamic>{
          'month': const SimDate(2026, 1, 1).toJson(),
          'revenueGross': 4000000,
          'vatOnSales': 363636,
          'revenueNet': 3636364,
          'costOfGoodsSold': 1200000,
          'grossProfit': 2436364,
          'administrativeExpenses': 1500000,
          'sellingExpenses': 500000,
          'operatingProfit': 436364,
          'interestExpense': 35000,
          'profitBeforeTax': 401364,
          'incomeTax': 0,
          'netProfit': 401364,
          'totalAssets': 8901364,
          'totalEquity': 5901364,
          'totalLiabilities': 3000000,
          'netOperatingCashFlow': 500000,
          'contributionMargin': 2400000,
          'fixedCosts': 1963636,
          'totalProduced': 19000,
          'totalSold': 18500,
          'totalSpoiled': 500,
          'endingCash': 2000000,
        };

        final restored = MonthlyReport.fromJson(legacyJson);
        expect(restored.month, equals(const SimDate(2026, 1, 1)));
        expect(restored.balanceSheet.totalAssets, equals(const Money(8901364)));
        expect(restored.balanceSheet.totalEquity, equals(const Money(5901364)));
        expect(restored.balanceSheet.isBalanced, isTrue);
        expect(restored.headcount, equals(0));
        expect(restored.payrollGross, equals(Money.zero));
        expect(restored.producedByProduct, isEmpty);
        expect(restored.revenueNetByProduct, isEmpty);
      },
    );
  });
}
