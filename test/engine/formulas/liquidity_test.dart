import 'package:economic_lab/engine/formulas/liquidity.dart';
import 'package:economic_lab/engine/money.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Liquidity, Credit, and Cash Gap Formulas (T16, F207–F214)', () {
    test(
      'F214: Audit counterexample #2 catches intermediate cash shortfall (100, -120, +50 -> gap 20 Br)',
      () {
        // Контрпример из аудита:
        // Деньги на начало периода: 100 руб.
        // День 1: платёж 120 руб. (дефицит 20 руб.)
        // День 2: нет движений
        // День 3: поступление 50 руб.
        // Конечный баланс = 100 - 120 + 50 = +30 руб. (положителен!),
        // но в день 1 возник дефицит 20 руб.
        final startCash = Money.parse('100.00');
        final flows = [
          (inflow: Money.zero, outflow: Money.parse('120.00')), // День 1
          (inflow: Money.zero, outflow: Money.zero), // День 2
          (inflow: Money.parse('50.00'), outflow: Money.zero), // День 3
        ];

        final forecast = forecastCashGap(
          startingCash: startCash,
          dailyCashFlows: flows,
        );

        // Проверка: дефицит обнаружен!
        expect(forecast.hasShortfall, isTrue);
        expect(forecast.maximumShortfall, equals(Money.parse('20.00')));
        expect(forecast.firstShortfallDayIndex, equals(1));
        expect(forecast.lowestBalance, equals(Money.parse('-20.00')));
        expect(forecast.endingBalance, equals(Money.parse('30.00')));

        // Сценарий без дефицита:
        final positiveFlows = [
          (inflow: Money.parse('30.00'), outflow: Money.parse('20.00')),
          (inflow: Money.parse('40.00'), outflow: Money.parse('10.00')),
        ];
        final okForecast = forecastCashGap(
          startingCash: startCash,
          dailyCashFlows: positiveFlows,
        );
        expect(okForecast.hasShortfall, isFalse);
        expect(okForecast.maximumShortfall, equals(Money.zero));
        expect(okForecast.firstShortfallDayIndex, isNull);
      },
    );

    test('F207: Daily interest on credit debt (base 365 days)', () {
      // Долг 30 000 Br, 14% годовых, расчёт за 1 день при базе 365 дней:
      // 30 000 * 0.14 * (1 / 365) = 4 200 / 365 ≈ 11.5068 Br -> 11.51 Br (1151 коп.)
      final dailyInterest = interestForPeriod(
        remainingPrincipal: Money.parse('30000.00'),
        annualInterestRate: 0.14,
        daysInPeriod: 1,
        baseDays: 365,
      );
      expect(dailyInterest, equals(Money.parse('11.51')));

      // За 30 дней: 30 000 * 0.14 * (30 / 365) = 126 000 / 365 ≈ 345.205 Br -> 345.21 Br
      final monthInterest = interestForPeriod(
        remainingPrincipal: Money.parse('30000.00'),
        annualInterestRate: 0.14,
        daysInPeriod: 30,
        baseDays: 365,
      );
      expect(monthInterest, equals(Money.parse('345.21')));
    });

    test('F208: Credit ending balance updates accurately', () {
      final ending = creditEndingBalance(
        openingDebt: Money.parse('30000.00'),
        newDisbursements: Money.parse('5000.00'),
        principalRepayments: Money.parse('7000.00'),
      );
      expect(ending, equals(Money.parse('28000.00')));
    });

    test('F210, §12: Current, quick, and absolute liquidity ratios', () {
      final curAssets = Money.parse('50000.00');
      final inv = Money.parse('20000.00');
      final cash = Money.parse('15000.00');
      final stInvestments = Money.parse('5000.00');
      final liabilities = Money.parse('25000.00');

      // F210: Текущая ликвидность: 50 000 / 25 000 = 2.0
      final cur = currentLiquidityRatio(
        currentAssets: curAssets,
        shortTermLiabilities: liabilities,
      );
      expect(cur.valueOrNull, closeTo(2.0, 0.0001));

      // §12: Быстрая ликвидность: (50 000 - 20 000) / 25 000 = 30 000 / 25 000 = 1.2
      final quick = quickLiquidityRatio(
        currentAssets: curAssets,
        inventory: inv,
        shortTermLiabilities: liabilities,
      );
      expect(quick.valueOrNull, closeTo(1.2, 0.0001));

      // §12: Абсолютная ликвидность: (15 000 + 5 000) / 25 000 = 20 000 / 25 000 = 0.8
      final abs = absoluteLiquidityRatio(
        cashAndEquivalents: cash,
        shortTermFinancialInvestments: stInvestments,
        shortTermLiabilities: liabilities,
      );
      expect(abs.valueOrNull, closeTo(0.8, 0.0001));
    });

    test('F211 & F212: Autonomy ratio and Debt-to-Equity', () {
      final equity = Money.parse('60000.00');
      final assets = Money.parse('100000.00');
      final debt = Money.parse('40000.00');

      // F211: Коэффициент автономии: 60 000 / 100 000 = 0.60
      final autonomy = autonomyRatio(equity: equity, totalAssets: assets);
      expect(autonomy.valueOrNull, closeTo(0.60, 0.0001));

      // F212: Долговая нагрузка: 40 000 / 60 000 = 2/3 ≈ 0.6667
      final dte = debtToEquityRatio(totalDebt: debt, equity: equity);
      expect(dte.valueOrNull, closeTo(2.0 / 3.0, 0.0001));
    });

    test('F213: Runway days evaluates duration until cash depletion', () {
      final cash = Money.parse('30000.00');
      final dailyOutflow = Money.parse('1000.00');

      // 30 000 / 1 000 = 30 дней запаса
      final runway = runwayDays(
        availableCash: cash,
        averageDailyNetCashOutflow: dailyOutflow,
      );
      expect(runway.isDefined, isTrue);
      expect(runway.valueOrThrow, closeTo(30.0, 0.0001));

      // Отток <= 0 -> undefined (деньги не убывают)
      expect(
        runwayDays(
          availableCash: cash,
          averageDailyNetCashOutflow: Money.zero,
        ).isUndefined,
        isTrue,
      );
    });

    test('E01: RB solvency ratios (K2, K3), maneuverability, EFR, and ICR', () {
      // Контрольные цифры на конец 1-го года из E04_E05_book_content.md:
      // ДА = 53 600, ОА = 52 000, Активы = 105 600, СК = 70 000, ДО = 21 600, КО = 14 000
      final nonCurrent = Money.parse('53600.00');
      final currentAssets = Money.parse('52000.00');
      final totalAssets = Money.parse('105600.00');
      final equity = Money.parse('70000.00');
      final longTermLiab = Money.parse('21600.00');
      final currentLiab = Money.parse('14000.00');

      // 1. K2 = (СК - ДА) / ОА = (70000 - 53600) / 52000 = 16400 / 52000 = 0.31538...
      final k2 = ownWorkingCapitalRatio(
        equity: equity,
        nonCurrentAssets: nonCurrent,
        currentAssets: currentAssets,
      );
      expect(k2.isDefined, isTrue);
      expect(k2.valueOrThrow, closeTo(0.31538, 0.0001));
      expect(
        ownWorkingCapitalRatio(
          equity: equity,
          nonCurrentAssets: nonCurrent,
          currentAssets: Money.zero,
        ).isUndefined,
        isTrue,
      );

      // 2. K3 = (ДО + КО) / Активы = (21600 + 14000) / 105600 = 35600 / 105600 = 0.33712...
      final k3 = liabilitiesToAssetsRatio(
        longTermLiabilities: longTermLiab,
        currentLiabilities: currentLiab,
        totalAssets: totalAssets,
      );
      expect(k3.isDefined, isTrue);
      expect(k3.valueOrThrow, closeTo(0.33712, 0.0001));
      expect(
        liabilitiesToAssetsRatio(
          longTermLiabilities: longTermLiab,
          currentLiabilities: currentLiab,
          totalAssets: Money.zero,
        ).isUndefined,
        isTrue,
      );

      // 3. Коэффициент манёвренности СК = (СК - ДА) / СК = 16400 / 70000 = 0.23428...
      final man = equityManeuverabilityRatio(
        equity: equity,
        nonCurrentAssets: nonCurrent,
      );
      expect(man.isDefined, isTrue);
      expect(man.valueOrThrow, closeTo(0.23428, 0.0001));
      expect(
        equityManeuverabilityRatio(
          equity: Money.zero,
          nonCurrentAssets: nonCurrent,
        ).isUndefined,
        isTrue,
      );

      // 4. ЭФР на стартовом балансе пекарни:
      // ROA_EBIT = 44 244 / 85 000 * 100 = 52.05176%
      // r = 14%, t = 0.20, ЗК = 30 000, СК = 55 000
      // ЭФР = 0.80 * (52.05176 - 14.0) * (30000 / 55000) = +16.6044 п.п.
      final roaEbit = 44244.0 / 85000.0 * 100.0;
      final efr = financialLeverageEffect(
        economicReturnOnAssetsAnnualPercent: roaEbit,
        averageDebtInterestRateAnnualPercent: 14.0,
        incomeTaxRate: 0.20,
        totalDebt: Money.parse('30000.00'),
        equity: Money.parse('55000.00'),
      );
      expect(efr.isDefined, isTrue);
      expect(efr.valueOrThrow, closeTo(16.604, 0.01));
      expect(
        financialLeverageEffect(
          economicReturnOnAssetsAnnualPercent: roaEbit,
          averageDebtInterestRateAnnualPercent: 14.0,
          incomeTaxRate: 0.20,
          totalDebt: Money.parse('30000.00'),
          equity: Money.zero,
        ).isUndefined,
        isTrue,
      );

      // 5. ICR = EBIT / Проценты = 3 687 / 350 = 10.534...
      final icr = interestCoverageRatio(
        operatingProfit: Money.parse('3687.00'),
        interestExpense: Money.parse('350.00'),
      );
      expect(icr.isDefined, isTrue);
      expect(icr.valueOrThrow, closeTo(10.53428, 0.0001));
      expect(
        interestCoverageRatio(
          operatingProfit: Money.parse('3687.00'),
          interestExpense: Money.zero,
        ).isUndefined,
        isTrue,
      );
    });
  });
}
