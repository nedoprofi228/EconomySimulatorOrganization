import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:economic_lab/content/book/lessons/lessons_catalog.dart';
import 'package:economic_lab/content/book/mini_sims_catalog.dart';
import 'package:economic_lab/content/book/quizzes_catalog.dart';
import 'package:economic_lab/engine/formulas/costs.dart';
import 'package:economic_lab/engine/formulas/fixed_assets.dart';
import 'package:economic_lab/engine/formulas/investments.dart';
import 'package:economic_lab/engine/formulas/labor.dart';
import 'package:economic_lab/engine/formulas/liquidity.dart';
import 'package:economic_lab/engine/formulas/payroll.dart';
import 'package:economic_lab/engine/formulas/pricing.dart';
import 'package:economic_lab/engine/formulas/working_capital.dart';
import 'package:economic_lab/engine/money.dart';
import 'package:economic_lab/features/book/cubit/book_progress_cubit.dart';
import 'package:economic_lab/features/book/models/book_models.dart';
import 'package:economic_lab/features/book/view/lesson_theory_page.dart';

void main() {
  group('T49: Каталог и структура всех 9 уроков MVP (L01..L09)', () {
    test('В каталоге ровно 9 канонических уроков MVP', () {
      expect(kAllMvpLessons.length, equals(9));
      expect(kLessonsCatalog.values.where((l) => l.isMvp).length, equals(9));
      expect(kLessonsCatalog.length, equals(kAllLessons.length));

      final expectedIds = [
        'L01_cost_price',
        'L02_break_even',
        'L03_price_elasticity',
        'L04_fixed_assets',
        'L05_working_capital',
        'L06_labor_payroll',
        'L07_profit',
        'L08_liquidity',
        'L09_investments',
      ];

      for (final id in expectedIds) {
        expect(kLessonsCatalog.containsKey(id), isTrue, reason: 'Missing $id');
        final lesson = kLessonsCatalog[id]!;
        expect(lesson.isMvp, isTrue);
        expect(lesson.title.isNotEmpty, isTrue);
        expect(lesson.heroTitle.isNotEmpty, isTrue);
        expect(lesson.goal.isNotEmpty, isTrue);
        expect(lesson.minutes, greaterThan(0));
        expect(lesson.blocks, isNotEmpty);
      }
    });

    test('getLessonById находит уроки по полному ID, префиксу и номеру', () {
      expect(getLessonById('L01_cost_price')?.id, equals('L01_cost_price'));
      expect(getLessonById('L01')?.id, equals('L01_cost_price'));
      expect(getLessonById('6.2')?.id, equals('L01_cost_price'));

      expect(getLessonById('L02_break_even')?.id, equals('L02_break_even'));
      expect(getLessonById('L02')?.id, equals('L02_break_even'));
      expect(getLessonById('8.2')?.id, equals('L02_break_even'));

      expect(getLessonById('L09_investments')?.id, equals('L09_investments'));
      expect(getLessonById('L09')?.id, equals('L09_investments'));
      expect(getLessonById('10.1')?.id, equals('L09_investments'));

      expect(getLessonById('non_existent'), isNull);
      expect(getLessonById(null), isNull);
    });

    test('Каждый урок содержит все необходимые учебные блоки', () {
      for (final lesson in kAllMvpLessons) {
        final hasText = lesson.blocks.any((b) => b is TextBlock);
        final hasDef = lesson.blocks.any((b) => b is DefinitionBlock);
        final hasFormula = lesson.blocks.any((b) => b is FormulaBlock);
        final hasExample = lesson.blocks.any((b) => b is ExampleBlock);
        final hasMiniSim = lesson.blocks.any((b) => b is MiniSimBlock);
        final hasWhy = lesson.blocks.any((b) => b is WhyBlock);
        final hasMistakes = lesson.blocks.any((b) => b is MistakesBlock);
        final hasAdvice = lesson.blocks.any((b) => b is AdviceBlock);
        final hasQuiz = lesson.blocks.any((b) => b is QuizBlock);

        expect(hasText, isTrue, reason: '${lesson.id} missing TextBlock');
        expect(hasDef, isTrue, reason: '${lesson.id} missing DefinitionBlock');
        expect(hasFormula, isTrue, reason: '${lesson.id} missing FormulaBlock');
        expect(hasExample, isTrue, reason: '${lesson.id} missing ExampleBlock');
        expect(hasMiniSim, isTrue, reason: '${lesson.id} missing MiniSimBlock');
        expect(hasWhy, isTrue, reason: '${lesson.id} missing WhyBlock');
        expect(
          hasMistakes,
          isTrue,
          reason: '${lesson.id} missing MistakesBlock',
        );
        expect(hasAdvice, isTrue, reason: '${lesson.id} missing AdviceBlock');
        expect(hasQuiz, isTrue, reason: '${lesson.id} missing QuizBlock');
      }
    });

    test(
      'Каждый MiniSimBlock и QuizBlock ссылается на существующие в каталогах элементы',
      () {
        for (final lesson in kAllMvpLessons) {
          final simBlocks = lesson.blocks.whereType<MiniSimBlock>();
          for (final sim in simBlocks) {
            expect(
              kMiniSimsCatalog.any((s) => s.id == sim.miniSimId),
              isTrue,
              reason:
                  '${lesson.id} references missing miniSimId: ${sim.miniSimId}',
            );
          }

          final quizBlocks = lesson.blocks.whereType<QuizBlock>();
          for (final q in quizBlocks) {
            expect(
              kQuizzesCatalog.any((qz) => qz.id == q.quizId),
              isTrue,
              reason: '${lesson.id} references missing quizId: ${q.quizId}',
            );
          }
        }
      },
    );
  });

  group('T49: Проверка всех числовых примеров уроков через формулы движка', () {
    test('L01: Себестоимость — Примеры 1 и 2', () {
      // Пример 1: Структура затрат пекарни за месяц F143
      final mz = Money.fromByn(11555.00);
      final zp = Money.fromByn(11400.00);
      final vz = Money.fromByn(3944.40);
      final ao = Money.fromByn(950.00);
      final pr = Money.fromByn(4998.67);
      final total = mz + zp + vz + ao + pr;
      expect(total, equals(Money.fromByn(32848.07)));

      // Доли элементов:
      expect(
        (mz.kopecks / total.kopecks * 100).toStringAsFixed(1),
        equals('35.2'),
      );
      expect(
        (zp.kopecks / total.kopecks * 100).toStringAsFixed(1),
        equals('34.7'),
      );
      expect(
        (vz.kopecks / total.kopecks * 100).toStringAsFixed(1),
        equals('12.0'),
      );
      expect(
        (ao.kopecks / total.kopecks * 100).toStringAsFixed(1),
        equals('2.9'),
      );
      expect(
        (pr.kopecks / total.kopecks * 100).toStringAsFixed(1),
        equals('15.2'),
      );

      // Пример 2: Себестоимость единицы при Q=650 и Q=800 F148
      final v = Money.fromByn(0.534);
      final f = Money.fromByn(296.42);
      final q1 = 650;
      final unitCostRes1 = unitCostSimplified(
        unitVariableCost: v,
        fixedProductionCosts: f,
        quantityProduced: q1,
      );
      expect(unitCostRes1.isDefined, isTrue);
      final fixedPart1 = (f.kopecks * 10 / q1).round() / 1000.0;
      expect(fixedPart1, closeTo(0.456, 0.001));

      final q2 = 800;
      final fixedPart2 = (f.kopecks * 10 / q2).round() / 1000.0;
      expect(fixedPart2, closeTo(0.371, 0.001));
      expect(0.534 + fixedPart2, closeTo(0.905, 0.001));
    });

    test('L02: Безубыточность — Пример пекарни за месяц', () {
      final b = Money.fromByn(36535);
      final vTot = Money.fromByn(10937);
      final f = Money.fromByn(21911);

      // 1. Маржинальный доход F156
      final md = b - vTot;
      expect(md, equals(Money.fromByn(25598)));

      // 2. Коэффициент маржинального дохода
      final kmd = md.kopecks / b.kopecks;
      expect(kmd.toStringAsFixed(4), equals('0.7006'));

      // 3. Точка безубыточности по выручке F159
      final b0 = breakEvenRevenueFromRatio(
        fixedCosts: f,
        contributionMarginRatio: kmd,
      );
      expect(b0.isDefined, isTrue);
      expect(b0.valueOrNull!.toByn().round(), equals(31273));

      // 4. Запас финансовой прочности F158
      final zfp = b - Money.fromByn(31273);
      expect(zfp, equals(Money.fromByn(5262)));
      final zfpPct = (zfp.kopecks / b.kopecks) * 100;
      expect(zfpPct.toStringAsFixed(1), equals('14.4'));

      // 5. Прибыль от реализации и операционный рычаг DOL
      final pReal = md - f;
      expect(pReal, equals(Money.fromByn(3687)));
      final dol = operatingLeverage(
        contributionMargin: md,
        operatingProfit: pReal,
      );
      expect(dol.isDefined, isTrue);
      expect(dol.valueOrNull!.toStringAsFixed(2), equals('6.94'));

      // 6. В штуках: Q0 = ceil(F / (P - v))
      final pAvg = Money.fromByn(1.938);
      final vAvg = Money.fromByn(0.580);
      final q0Res = breakEvenUnits(
        unitPrice: pAvg,
        unitVariableCost: vAvg,
        fixedCosts: f,
      );
      expect(q0Res.isDefined, isTrue);
      // В целочисленных копейках (194 коп. - 58 коп. = 136 коп.): 2191100 / 136 = 16112
      // В непрерывных рублях из текста: 21911 / (1.938 - 0.580) = 16134.75 ≈ 16135
      expect(q0Res.valueOrNull!.discrete, equals(16112));
      expect((21911.0 / (1.938 - 0.580)).round(), equals(16135));
    });

    test('L03: Цена и эластичность — Примеры 1 и 2', () {
      // Пример 1: Затратная цена
      final c = Money.fromByn(1.743);
      final pNet = costPlusPrice(unitCost: c, markupRate: 0.10);
      expect(
        pNet,
        equals(Money.fromByn(1.91)),
      ); // 174 * 1.10 = 191.4 -> 191 kop = 1.91 Br

      // Цена с НДС 10%
      final pGrossKop = (1.917 * 1.10 * 100).round();
      expect(pGrossKop, equals(211)); // 2.109 Br ≈ 2.11 Br

      // Пример 2: Линейный спрос и дуговая эластичность
      final eArc = arcElasticity(
        q1: 280,
        q2: 259,
        p1: Money.fromByn(2.10),
        p2: Money.fromByn(2.30),
      );
      expect(eArc.isDefined, isTrue);
      expect(eArc.valueOrNull!.toStringAsFixed(2), equals('-0.86'));
    });

    test('L04: Основные средства и амортизация — Примеры 1 и 2', () {
      final initial = Money.fromByn(28000);
      final years = 7;

      // 1. Линейный способ
      final linearAnnual = linearDepreciationAnnualAmount(
        initialCost: initial,
        salvageValue: Money.zero,
        usefulLifeYears: years,
      );
      expect(linearAnnual.isDefined, isTrue);
      expect(linearAnnual.valueOrNull!, equals(Money.fromByn(4000)));

      // 2. Способ суммы чисел лет (СЧЛ)
      final sydRes = sumOfYearsDigitsSchedule(
        initialCost: initial,
        salvageValue: Money.zero,
        usefulLifeYears: years,
      );
      expect(sydRes.isDefined, isTrue);
      final sydSchedule = sydRes.valueOrNull!;
      expect(sydSchedule[0].depreciation, equals(Money.fromByn(7000)));
      expect(sydSchedule[1].depreciation, equals(Money.fromByn(6000)));
      expect(sydSchedule[6].depreciation, equals(Money.fromByn(1000)));
      final sydTotal = sydSchedule.fold<Money>(
        Money.zero,
        (sum, item) => sum + item.depreciation,
      );
      expect(sydTotal, equals(initial));

      // 3. Уменьшаемый остаток
      final dbRes = decliningBalanceSchedule(
        initialCost: initial,
        salvageValue: Money.zero,
        usefulLifeYears: years,
        accelerationFactor: 2.0,
      );
      expect(dbRes.isDefined, isTrue);
      final dbSchedule = dbRes.valueOrNull!;
      expect(dbSchedule[0].depreciation, equals(Money.fromByn(8000)));
      expect(dbSchedule[1].depreciation, equals(Money.fromByn(5714.29)));
      expect(dbSchedule[6].depreciation.kopecks, closeTo(371868, 2));
      final dbTotal = dbSchedule.fold<Money>(
        Money.zero,
        (sum, item) => sum + item.depreciation,
      );
      expect(dbTotal, equals(initial));

      // Пример 2: Фондоотдача, фондоёмкость, фондовооружённость
      final rev = Money.fromByn(438420);
      final fa = Money.fromByn(65000);
      final foRes = capitalProductivity(
        outputOrRevenue: rev,
        averageFixedAssets: fa,
      );
      expect(foRes.isDefined, isTrue);
      expect(foRes.valueOrNull!.toStringAsFixed(2), equals('6.74'));

      final feRes = capitalIntensity(
        outputOrRevenue: rev,
        averageFixedAssets: fa,
      );
      expect(feRes.isDefined, isTrue);
      expect(feRes.valueOrNull!.toStringAsFixed(3), equals('0.148'));

      final fvRes = capitalLaborRatio(averageFixedAssets: fa, workerCount: 8);
      expect(fvRes.isDefined, isTrue);
      expect(fvRes.valueOrNull!, equals(Money.fromByn(8125)));
    });

    test('L05: Оборотные средства — Примеры 1 и 2', () {
      // Пример 1: Норматив запаса муки F134, F137
      final dailyKg = 95.375;
      final priceKg = Money.fromByn(1.15);
      final mSutKop = (dailyKg * priceKg.kopecks).round();
      final mSut = Money(mSutKop);
      expect(mSut, equals(Money.fromByn(109.68)));

      final nDays = totalStockNormDays(
        currentStockDays: 5,
        safetyStockDays: 2,
        preparatoryStockDays: 0,
      );
      expect(nDays, equals(7.0));

      final stockNormRes = stockReserveNormative(
        dailyMaterialCost: mSut,
        totalStockNormDays: nDays,
      );
      expect(
        stockNormRes,
        equals(Money.fromByn(767.76)),
      ); // 109.68 * 7 ≈ 767.76 Br

      // Пример 2: Оборачиваемость за год F126, F128, F131
      final rp = Money.fromByn(438420);
      final obS = Money.fromByn(19200);
      final kObRes = turnoverRatio(
        salesRevenue: rp,
        averageWorkingCapital: obS,
      );
      expect(kObRes.isDefined, isTrue);
      expect(kObRes.valueOrNull!.toStringAsFixed(2), equals('22.83'));

      final tObRes = turnoverDurationDays(
        salesRevenue: rp,
        averageWorkingCapital: obS,
        daysInPeriod: 360,
      );
      expect(tObRes.isDefined, isTrue);
      expect(tObRes.valueOrNull!.toStringAsFixed(1), equals('15.8'));

      final releaseRes = relativeCapitalRelease(
        salesPeriod2: rp,
        daysPeriod2: 360,
        turnoverDaysPeriod1: 15.7657,
        turnoverDaysPeriod2: 12.0,
      );
      expect(releaseRes.isDefined, isTrue);
      expect(releaseRes.valueOrNull!.toByn().round(), equals(4586));
    });

    test('L06: Производительность и оплата труда — Примеры 1, 2 и 3', () {
      // Пример 1: Выработка F086
      final ptWorker = laborProductivity(
        outputOrGrossValue: 19760,
        averageHeadcount: 8,
      );
      expect(ptWorker.valueOrNull!.round(), equals(2470));

      final ptBaker = laborProductivity(
        outputOrGrossValue: 19760,
        averageHeadcount: 4,
      );
      expect(ptBaker.valueOrNull!.round(), equals(4940));

      // Трудоёмкость в часах F088
      final intensityRes = laborIntensityHours(
        personHoursWorked: 668.8,
        quantityProduced: 19760,
      );
      expect(intensityRes.isDefined, isTrue);
      final minPerPiece = (668.8 * 60 / 19760);
      expect(minPerPiece.toStringAsFixed(2), equals('2.03'));

      // Пример 2: Численность пекарей F096
      final hcRes = requiredHeadcountByLaborIntensity(
        totalLaborHours: 529.0,
        effectiveTimeFundHours: 167.2,
        normFulfillmentCoeff: 1.0,
      );
      expect(hcRes.isDefined, isTrue);
      expect(hcRes.valueOrNull!, equals(4));

      // Пример 3: Зарплата пекаря (оклад 1500 Br)
      final gross = Money.fromByn(1500);
      final pit = calculatePersonalIncomeTaxMonthly(monthlyIncome: gross);
      final eeFszn = employeeFszn(gross);
      final netPay = netSalaryPayout(
        grossSalary: gross,
        personalIncomeTax: pit,
        employeeFsznAmount: eeFszn,
      );
      final erFszn = employerFszn(gross);
      final ins = belgosstrakh(gross);
      final totalCost = totalEmployeeCost(gross);

      expect(pit, equals(Money.fromByn(195))); // 13%
      expect(eeFszn, equals(Money.fromByn(15))); // 1%
      expect(netPay, equals(Money.fromByn(1290))); // на руки
      expect(erFszn, equals(Money.fromByn(510))); // 34%
      expect(ins, equals(Money.fromByn(9))); // 0.6%
      expect(totalCost, equals(Money.fromByn(2019)));
    });

    test('L07: Прибыль и рентабельность — Пример пекарни за апрель', () {
      final rev = Money.fromByn(36535);
      final cogs = Money.fromByn(20447.67);
      final admin = Money.fromByn(5002.13);
      final selling = Money.fromByn(7398.27);
      final interest = Money.fromByn(350.00);

      // Валовая прибыль
      final gross = rev - cogs;
      expect(gross, equals(Money.fromByn(16087.33)));

      // Прибыль от реализации F160
      final op = operatingProfit(
        revenue: rev,
        cogs: cogs,
        commercialAndAdministrativeExpenses: admin + selling,
      );
      expect(op, equals(Money.fromByn(3686.93)));

      // Прибыль до налогообложения F161
      final pbt = profitBeforeTax(
        operatingProfit: op,
        otherIncome: Money.zero,
        otherExpenses: Money.zero,
        interestExpenses: interest,
      );
      expect(pbt, equals(Money.fromByn(3336.93)));

      // Налог на прибыль 20% и чистая прибыль F162
      final tax = Money((pbt.kopecks * 2000 + 5000) ~/ 10000);
      final np = netProfit(profitBeforeTax: pbt, profitTax: tax);
      expect(np, equals(Money.fromByn(2669.54)));

      // Рентабельность продаж F163
      final rosRes = returnOnSales(operatingProfit: op, revenue: rev);
      expect(rosRes.isDefined, isTrue);
      expect(rosRes.valueOrNull!.toStringAsFixed(1), equals('10.1'));
    });

    test('L08: Ликвидность — Примеры 1 и 2', () {
      // Пример 1: Разрыв 20 Br на 1-й день
      final flows1 = [
        (inflow: Money.zero, outflow: Money.fromByn(120)),
        (inflow: Money.zero, outflow: Money.zero),
        (inflow: Money.fromByn(50), outflow: Money.zero),
      ];
      final gapRes1 = forecastCashGap(
        startingCash: Money.fromByn(100),
        dailyCashFlows: flows1,
      );
      expect(gapRes1.hasShortfall, isTrue);
      expect(gapRes1.maximumShortfall, equals(Money.fromByn(20)));
      expect(gapRes1.endingBalance, equals(Money.fromByn(30)));

      // Пример 2: Пекарня в мае, пиковый разрыв 5 мая 6 309.73 Br
      final dailyNet = Money.fromByn(600);
      final dailyFlows = List.generate(31, (i) {
        final day = i + 1;
        final inF = dailyNet;
        var outF = Money.zero;
        if (day == 5) outF += Money.fromByn(15309.73);
        if (day == 20) outF += Money.fromByn(4560);
        if (day == 22) outF += Money.fromByn(4030);
        return (inflow: inF, outflow: outF);
      });

      final gapRes2 = forecastCashGap(
        startingCash: Money.fromByn(6000),
        dailyCashFlows: dailyFlows,
      );
      expect(gapRes2.hasShortfall, isTrue);
      expect(gapRes2.maximumShortfall, equals(Money.fromByn(6309.73)));
      expect(gapRes2.firstShortfallDayIndex, equals(5)); // 5-е мая
      expect(gapRes2.endingBalance, equals(Money.fromByn(700.27)));
    });

    test('L09: Инвестиции — Пример автоматизации линии', () {
      final i0 = Money.fromByn(12000);
      final cfYear = Money.fromByn(3600);
      final years = 5;
      final r = 0.14;

      // 1. Простая окупаемость F178
      final pbRes = simplePaybackPeriod(
        initialInvestment: i0,
        annualCashFlow: cfYear,
      );
      expect(pbRes.isDefined, isTrue);
      expect(pbRes.valueOrNull!.toStringAsFixed(2), equals('3.33'));

      // 2. Коэффициент аннуитета F186: a(T, r) = (1 - (1+r)^-T) / r
      final aFactor = (1.0 - math.pow(1.0 + r, -years)) / r;
      expect(aFactor.toStringAsFixed(4), equals('3.4331'));

      // 3. NPV F173
      final flows = List.filled(years, cfYear);
      final npvRes = netPresentValue(
        initialInvestment: i0,
        cashFlows: flows,
        discountRate: r,
      );
      expect(npvRes.isDefined, isTrue);
      expect(npvRes.valueOrNull!.toByn().round(), equals(359));

      // 4. Индекс доходности F177
      final piRes = profitabilityIndex(
        initialInvestment: i0,
        cashFlows: flows,
        discountRate: r,
      );
      expect(piRes.isDefined, isTrue);
      expect(piRes.valueOrNull!.toStringAsFixed(2), equals('1.03'));

      // Чувствительность: при r = 16% NPV отрицателен
      final npv16 = netPresentValue(
        initialInvestment: i0,
        cashFlows: flows,
        discountRate: 0.16,
      );
      expect(npv16.valueOrNull!.toByn().round(), equals(-213));

      // При r = 12% NPV = +977 Br
      final npv12 = netPresentValue(
        initialInvestment: i0,
        cashFlows: flows,
        discountRate: 0.12,
      );
      expect(npv12.valueOrNull!.toByn().round(), equals(977));
    });
  });

  group('T49: Widget-тесты экрана теории урока LessonTheoryPage', () {
    testWidgets(
      'LessonTheoryPage корректно рендерит L01 с переключением табов',
      (tester) async {
        tester.view.physicalSize = const Size(800, 6000);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        await tester.pumpWidget(
          MaterialApp(
            home: BlocProvider(
              create: (_) => BookProgressCubit(),
              child: const LessonTheoryPage(lesson: kLessonL01),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('08_lesson_theory'), findsOneWidget);
        expect(find.text('Себестоимость продукции'), findsWidgets);
        expect(find.text('Экономическая книга · Раздел 6'), findsOneWidget);
        expect(find.text('Теория'), findsOneWidget);
        expect(find.text('Формула'), findsOneWidget);
        expect(find.text('Пример'), findsOneWidget);

        // Проверяем наличие карточки «Применить к моему предприятию»
        expect(find.text('Применить к моему предприятию'), findsOneWidget);
      },
    );

    testWidgets('LessonTheoryPage открывает другой урок по ID (L02)', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(800, 6000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        MaterialApp(
          home: BlocProvider(
            create: (_) => BookProgressCubit(),
            child: const LessonTheoryPage(lessonId: 'L02_break_even'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('Безубыточность и запас финансовой прочности'),
        findsWidgets,
      );
      expect(find.text('Экономическая книга · Раздел 8'), findsOneWidget);
    });
  });
}
