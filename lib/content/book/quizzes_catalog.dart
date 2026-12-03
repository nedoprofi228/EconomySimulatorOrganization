import 'dart:math' as math;
import '../../engine/formulas/costs.dart';
import '../../engine/formulas/fixed_assets.dart';
import '../../engine/formulas/investments.dart';
import '../../engine/formulas/labor.dart';
import '../../engine/formulas/liquidity.dart';
import '../../engine/formulas/payroll.dart';
import '../../engine/formulas/pricing.dart';
import '../../engine/formulas/production.dart';
import '../../engine/formulas/working_capital.dart';
import '../../engine/money.dart';
import '../../engine/rng.dart';
import '../../features/book/models/quiz_models.dart';

// ============================================================================
// L01: Себестоимость продукции
// ============================================================================

class _L01UnitCostTask extends NumericTaskDefinition {
  const _L01UnitCostTask()
    : super(
        id: 'nt_L01_unit_cost',
        lessonId: 'L01',
        title: 'Расчёт себестоимости единицы продукции',
        template:
            'Переменные затраты на изделие — {V} Br, постоянные производственные затраты — {F} Br в день, выпуск — {Q} шт. в день. Найдите себестоимость единицы.',
        params: const [
          NumericTaskParam(
            name: 'V',
            label: 'Переменные затраты на единицу',
            unit: 'Br',
            min: 0.40,
            max: 0.90,
            step: 0.01,
            decimals: 2,
          ),
          NumericTaskParam(
            name: 'F',
            label: 'Постоянные затраты в день',
            unit: 'Br',
            min: 200,
            max: 500,
            step: 10,
            decimals: 0,
          ),
          NumericTaskParam(
            name: 'Q',
            label: 'Дневной выпуск',
            unit: 'шт.',
            min: 400,
            max: 900,
            step: 10,
            decimals: 0,
          ),
        ],
        answerFormulaId: 'F148',
      );

  @override
  NumericTaskInstance instantiate(Rng rng) {
    final v = params[0].generateValue(rng);
    final f = params[1].generateValue(rng);
    final q = params[2].generateValue(rng);
    return instantiateWithParams({'V': v, 'F': f, 'Q': q});
  }

  @override
  NumericTaskInstance instantiateWithParams(Map<String, double> values) {
    final v = values['V'] ?? 0.60;
    final f = values['F'] ?? 300.0;
    final q = (values['Q'] ?? 600.0).round();

    final result = unitCostSimplified(
      unitVariableCost: Money.fromByn(v),
      fixedProductionCosts: Money.fromByn(f),
      quantityProduced: q,
    );
    final unitCost = result.valueOrThrow.toByn();
    final fixedPerUnit = f / q;

    final question = template
        .replaceAll('{V}', v.toStringAsFixed(2))
        .replaceAll('{F}', f.toStringAsFixed(0))
        .replaceAll('{Q}', q.toString());

    return NumericTaskInstance(
      taskId: id,
      lessonId: lessonId,
      title: title,
      questionText: question,
      paramValues: {'V': v, 'F': f, 'Q': q.toDouble()},
      targets: [
        NumericTaskTarget(
          key: 'unit_cost',
          label: 'Себестоимость единицы',
          unit: 'Br',
          expectedValue: unitCost,
          tolerance: 0.01,
          decimals: 2,
        ),
      ],
      solutionSteps: [
        NumericSolutionStep(
          title: 'Постоянные затраты на единицу',
          formulaTex: r'v_{пост} = \frac{F}{Q}',
          explanation:
              'Делим общие постоянные затраты на дневной объём выпуска: '
              '${f.toStringAsFixed(0)} / $q = ${fixedPerUnit.toStringAsFixed(4)} Br.',
        ),
        NumericSolutionStep(
          title: 'Себестоимость единицы (F148)',
          formulaTex: r'C_{ед} = v + \frac{F}{Q}',
          explanation:
              'Складываем удельные переменные и постоянные затраты: '
              '${v.toStringAsFixed(2)} + ${fixedPerUnit.toStringAsFixed(4)} = '
              '${unitCost.toStringAsFixed(2)} Br.',
        ),
      ],
    );
  }
}

// ============================================================================
// L02: Точка безубыточности
// ============================================================================

class _L02BreakEvenRevTask extends NumericTaskDefinition {
  const _L02BreakEvenRevTask()
    : super(
        id: 'nt_L02_break_even_rev',
        lessonId: 'L02',
        title: 'Точка безубыточности по выручке',
        template:
            'Постоянные затраты — {F} Br в месяц, коэффициент маржинального дохода — {K}. Найдите точку безубыточности по выручке.',
        params: const [
          NumericTaskParam(
            name: 'F',
            label: 'Постоянные затраты',
            unit: 'Br',
            min: 10000,
            max: 40000,
            step: 100,
            decimals: 0,
          ),
          NumericTaskParam(
            name: 'K',
            label: 'Коэффициент маржинального дохода',
            unit: '',
            min: 0.30,
            max: 0.80,
            step: 0.01,
            decimals: 2,
          ),
        ],
        answerFormulaId: 'F156',
      );

  @override
  NumericTaskInstance instantiate(Rng rng) {
    final f = params[0].generateValue(rng);
    final k = params[1].generateValue(rng);
    return instantiateWithParams({'F': f, 'K': k});
  }

  @override
  NumericTaskInstance instantiateWithParams(Map<String, double> values) {
    final f = values['F'] ?? 20000.0;
    final k = values['K'] ?? 0.50;

    final result = breakEvenRevenueFromRatio(
      fixedCosts: Money.fromByn(f),
      contributionMarginRatio: k,
    );
    final rev = result.valueOrThrow.toByn();

    final question = template
        .replaceAll('{F}', f.toStringAsFixed(0))
        .replaceAll('{K}', k.toStringAsFixed(2));

    return NumericTaskInstance(
      taskId: id,
      lessonId: lessonId,
      title: title,
      questionText: question,
      paramValues: {'F': f, 'K': k},
      targets: [
        NumericTaskTarget(
          key: 'break_even_rev',
          label: 'Точка безубыточности по выручке',
          unit: 'Br',
          expectedValue: rev,
          tolerance: 1.0,
          decimals: 0,
        ),
      ],
      solutionSteps: [
        NumericSolutionStep(
          title: 'Формула безубыточности по выручке (F156)',
          formulaTex: r'B_0 = \frac{F}{K_{мд}}',
          explanation:
              'Делим постоянные расходы на коэффициент маржинального дохода: '
              '${f.toStringAsFixed(0)} / ${k.toStringAsFixed(2)} = '
              '${rev.toStringAsFixed(0)} Br.',
        ),
      ],
    );
  }
}

class _L02BreakEvenUnitsTask extends NumericTaskDefinition {
  const _L02BreakEvenUnitsTask()
    : super(
        id: 'nt_L02_break_even_units',
        lessonId: 'L02',
        title: 'Точка безубыточности в натуральном выражении',
        template:
            'Цена изделия без НДС — {P} Br, переменные затраты — {v} Br, постоянные затраты — {F} Br. Сколько изделий нужно продать, чтобы не было убытка?',
        params: const [
          NumericTaskParam(
            name: 'P',
            label: 'Цена изделия без НДС',
            unit: 'Br',
            min: 1.50,
            max: 4.00,
            step: 0.10,
            decimals: 2,
          ),
          NumericTaskParam(
            name: 'v',
            label: 'Переменные затраты на единицу',
            unit: 'Br',
            min: 0.40,
            max: 2.00,
            step: 0.05,
            decimals: 2,
          ),
          NumericTaskParam(
            name: 'F',
            label: 'Постоянные затраты',
            unit: 'Br',
            min: 5000,
            max: 30000,
            step: 500,
            decimals: 0,
          ),
        ],
        answerFormulaId: 'F155',
      );

  @override
  NumericTaskInstance instantiate(Rng rng) {
    final p = params[0].generateValue(rng);
    final maxV = math.max(0.40, p - 0.30);
    final vSteps = ((maxV - 0.40) / 0.05).round();
    final vStepIdx = rng.nextInt(vSteps + 1);
    final v = (40 + vStepIdx * 5) / 100.0;
    final f = params[2].generateValue(rng);
    return instantiateWithParams({'P': p, 'v': v, 'F': f});
  }

  @override
  NumericTaskInstance instantiateWithParams(Map<String, double> values) {
    final p = values['P'] ?? 2.50;
    final v = values['v'] ?? 1.00;
    final f = values['F'] ?? 10000.0;

    final result = breakEvenUnits(
      fixedCosts: Money.fromByn(f),
      unitPrice: Money.fromByn(p),
      unitVariableCost: Money.fromByn(v),
    );
    final qInt = result.valueOrThrow.discrete.toDouble();
    final margin = p - v;
    final theoretical = f / margin;

    final question = template
        .replaceAll('{P}', p.toStringAsFixed(2))
        .replaceAll('{v}', v.toStringAsFixed(2))
        .replaceAll('{F}', f.toStringAsFixed(0));

    return NumericTaskInstance(
      taskId: id,
      lessonId: lessonId,
      title: title,
      questionText: question,
      paramValues: {'P': p, 'v': v, 'F': f},
      targets: [
        NumericTaskTarget(
          key: 'break_even_units',
          label: 'Точка безубыточности',
          unit: 'шт.',
          expectedValue: qInt,
          tolerance: 0.0,
          decimals: 0,
        ),
      ],
      solutionSteps: [
        NumericSolutionStep(
          title: 'Маржинальный доход на единицу',
          formulaTex: r'M_{ед} = P - v',
          explanation:
              'Находим маржу с каждого изделия: '
              '${p.toStringAsFixed(2)} - ${v.toStringAsFixed(2)} = '
              '${margin.toStringAsFixed(2)} Br.',
        ),
        NumericSolutionStep(
          title: 'Округление вверх до целого изделия (F155)',
          formulaTex: r'Q_0 = \lceil \frac{F}{P - v} \rceil',
          explanation:
              'Теоретический расчёт: ${f.toStringAsFixed(0)} / ${margin.toStringAsFixed(2)} = '
              '${theoretical.toStringAsFixed(2)} шт. '
              'Поскольку штуки неделимы, округляем вверх: ${qInt.toStringAsFixed(0)} шт.',
        ),
      ],
    );
  }
}

// ============================================================================
// L03: Ценообразование и эластичность
// ============================================================================

class _L03ArcElasticityTask extends NumericTaskDefinition {
  const _L03ArcElasticityTask()
    : super(
        id: 'nt_L03_arc_elasticity',
        lessonId: 'L03',
        title: 'Дуговая эластичность спроса',
        template:
            'Цена выросла с {P1} до {P2} Br, продажи упали с {Q1} до {Q2} шт. Найдите дуговую эластичность спроса.',
        params: const [
          NumericTaskParam(
            name: 'P1',
            label: 'Начальная цена',
            unit: 'Br',
            min: 1.00,
            max: 4.00,
            step: 0.10,
            decimals: 2,
          ),
          NumericTaskParam(
            name: 'P2',
            label: 'Новая цена',
            unit: 'Br',
            min: 1.10,
            max: 4.50,
            step: 0.10,
            decimals: 2,
          ),
          NumericTaskParam(
            name: 'Q1',
            label: 'Начальный объём продаж',
            unit: 'шт.',
            min: 100,
            max: 400,
            step: 10,
            decimals: 0,
          ),
          NumericTaskParam(
            name: 'Q2',
            label: 'Новый объём продаж',
            unit: 'шт.',
            min: 70,
            max: 390,
            step: 1,
            decimals: 0,
          ),
        ],
        answerFormulaId: 'F197',
      );

  @override
  NumericTaskInstance instantiate(Rng rng) {
    final p1 = params[0].generateValue(rng);
    final pDeltaSteps = rng.nextInt(5) + 1; // 1..5 steps of 0.10 => 0.10..0.50
    final p2 = ((p1 + pDeltaSteps * 0.10) * 100).round() / 100.0;
    final q1 = params[2].generateValue(rng).round();
    final dropRatio = 0.70 + rng.nextInt(26) * 0.01; // 0.70 .. 0.95
    final q2 = math.max(10, (q1 * dropRatio).round());

    return instantiateWithParams({
      'P1': p1,
      'P2': p2,
      'Q1': q1.toDouble(),
      'Q2': q2.toDouble(),
    });
  }

  @override
  NumericTaskInstance instantiateWithParams(Map<String, double> values) {
    final p1 = values['P1'] ?? 2.00;
    final p2 = values['P2'] ?? 2.20;
    final q1 = (values['Q1'] ?? 200.0).round();
    final q2 = (values['Q2'] ?? 180.0).round();

    final result = arcElasticity(
      p1: Money.fromByn(p1),
      q1: q1,
      p2: Money.fromByn(p2),
      q2: q2,
    );
    final elasticity = result.valueOrThrow;

    final question = template
        .replaceAll('{P1}', p1.toStringAsFixed(2))
        .replaceAll('{P2}', p2.toStringAsFixed(2))
        .replaceAll('{Q1}', q1.toString())
        .replaceAll('{Q2}', q2.toString());

    return NumericTaskInstance(
      taskId: id,
      lessonId: lessonId,
      title: title,
      questionText: question,
      paramValues: {
        'P1': p1,
        'P2': p2,
        'Q1': q1.toDouble(),
        'Q2': q2.toDouble(),
      },
      targets: [
        NumericTaskTarget(
          key: 'arc_elasticity',
          label: 'Дуговая эластичность',
          unit: '',
          expectedValue: elasticity,
          tolerance: 0.01,
          decimals: 2,
        ),
      ],
      solutionSteps: [
        NumericSolutionStep(
          title: 'Относительное изменение объёма',
          formulaTex:
              r'\frac{\Delta Q}{Q_{ср}} = \frac{Q_2 - Q_1}{(Q_1 + Q_2)/2}',
          explanation:
              '($q2 - $q1) / (($q1 + $q2)/2) = '
              '${(q2 - q1) / ((q1 + q2) / 2.0)}',
        ),
        NumericSolutionStep(
          title: 'Относительное изменение цены',
          formulaTex:
              r'\frac{\Delta P}{P_{ср}} = \frac{P_2 - P_1}{(P_1 + P_2)/2}',
          explanation:
              '(${p2.toStringAsFixed(2)} - ${p1.toStringAsFixed(2)}) / ((${p1.toStringAsFixed(2)} + ${p2.toStringAsFixed(2)})/2) = '
              '${(p2 - p1) / ((p1 + p2) / 2.0)}',
        ),
        NumericSolutionStep(
          title: 'Формула дуговой эластичности (F197)',
          formulaTex:
              r'E = \frac{\Delta Q / Q_{ср}}{\Delta P / P_{ср}} = ' +
              elasticity.toStringAsFixed(2),
          explanation:
              'Отношение темпа изменения спроса к темпу изменения цены: '
              '${elasticity.toStringAsFixed(2)}.',
        ),
      ],
    );
  }
}

class _L03CostPriceTask extends NumericTaskDefinition {
  const _L03CostPriceTask()
    : super(
        id: 'nt_L03_cost_price',
        lessonId: 'L03',
        title: 'Расчёт цены с наценкой и НДС',
        template:
            'Себестоимость изделия — {C} Br, желаемая рентабельность — {R}%, НДС — {T}%. Найдите цену продажи с НДС.',
        params: const [
          NumericTaskParam(
            name: 'C',
            label: 'Себестоимость изделия',
            unit: 'Br',
            min: 0.50,
            max: 3.00,
            step: 0.01,
            decimals: 2,
          ),
          NumericTaskParam(
            name: 'R',
            label: 'Рентабельность к себестоимости',
            unit: '%',
            min: 5,
            max: 40,
            step: 5,
            decimals: 0,
          ),
          NumericTaskParam(
            name: 'T',
            label: 'Ставка НДС',
            unit: '%',
            min: 10,
            max: 20,
            step: 10,
            decimals: 0,
          ),
        ],
        answerFormulaId: 'F149',
      );

  @override
  NumericTaskInstance instantiate(Rng rng) {
    final c = params[0].generateValue(rng);
    final r = params[1].generateValue(rng);
    final t = rng.nextInt(2) == 0 ? 10.0 : 20.0;
    return instantiateWithParams({'C': c, 'R': r, 'T': t});
  }

  @override
  NumericTaskInstance instantiateWithParams(Map<String, double> values) {
    final c = values['C'] ?? 1.50;
    final r = values['R'] ?? 20.0;
    final t = (values['T'] ?? 20.0).round();

    final netPrice = costPlusPrice(
      unitCost: Money.fromByn(c),
      markupRate: r / 100.0,
    );
    final vatRateBp = t == 10 ? 1000 : 2000;
    final grossPriceMoney = netPrice + netPrice.percentBp(vatRateBp);
    final grossPrice = grossPriceMoney.toByn();

    final question = template
        .replaceAll('{C}', c.toStringAsFixed(2))
        .replaceAll('{R}', r.toStringAsFixed(0))
        .replaceAll('{T}', t.toString());

    return NumericTaskInstance(
      taskId: id,
      lessonId: lessonId,
      title: title,
      questionText: question,
      paramValues: {'C': c, 'R': r, 'T': t.toDouble()},
      targets: [
        NumericTaskTarget(
          key: 'price_gross',
          label: 'Цена продажи с НДС',
          unit: 'Br',
          expectedValue: grossPrice,
          tolerance: 0.01,
          decimals: 2,
        ),
      ],
      solutionSteps: [
        NumericSolutionStep(
          title: 'Цена без НДС с наценкой',
          formulaTex: r'P_{без НДС} = C \times (1 + \frac{R}{100})',
          explanation:
              '${c.toStringAsFixed(2)} × (1 + ${r.toStringAsFixed(0)}%) = '
              '${netPrice.toByn().toStringAsFixed(2)} Br.',
        ),
        NumericSolutionStep(
          title: 'Розничная цена с НДС',
          formulaTex: r'P_{с НДС} = P_{без НДС} \times (1 + \frac{НДС}{100})',
          explanation:
              '${netPrice.toByn().toStringAsFixed(2)} × (1 + $t%) = '
              '${grossPrice.toStringAsFixed(2)} Br.',
        ),
      ],
    );
  }
}

// ============================================================================
// L04: Основные средства и амортизация
// ============================================================================

class _L04SydTask extends NumericTaskDefinition {
  const _L04SydTask()
    : super(
        id: 'nt_L04_syd',
        lessonId: 'L04',
        title: 'Амортизация способом суммы чисел лет (СЧЛ)',
        template:
            'Стоимость оборудования — {Ф} Br, срок — {T} лет, ликвидационная стоимость 0. Найдите амортизацию за {t}-й год способом суммы чисел лет.',
        params: const [
          NumericTaskParam(
            name: 'Ф',
            label: 'Стоимость оборудования',
            unit: 'Br',
            min: 5000,
            max: 100000,
            step: 1000,
            decimals: 0,
          ),
          NumericTaskParam(
            name: 'T',
            label: 'Срок полезного использования',
            unit: 'лет',
            min: 3,
            max: 10,
            step: 1,
            decimals: 0,
          ),
          NumericTaskParam(
            name: 't',
            label: 'Номер года расчёта',
            unit: '',
            min: 1,
            max: 10,
            step: 1,
            decimals: 0,
          ),
        ],
        answerFormulaId: 'F072',
      );

  @override
  NumericTaskInstance instantiate(Rng rng) {
    final f = params[0].generateValue(rng);
    final totalYears = params[1].generateValue(rng).round();
    final year = rng.nextInt(totalYears) + 1;
    return instantiateWithParams({
      'Ф': f,
      'T': totalYears.toDouble(),
      't': year.toDouble(),
    });
  }

  @override
  NumericTaskInstance instantiateWithParams(Map<String, double> values) {
    final f = values['Ф'] ?? 20000.0;
    final totalYears = (values['T'] ?? 5.0).round();
    final year = (values['t'] ?? 1.0).round();

    final scheduleResult = sumOfYearsDigitsSchedule(
      initialCost: Money.fromByn(f),
      salvageValue: Money.zero,
      usefulLifeYears: totalYears,
    );
    final dep = scheduleResult.valueOrThrow[year - 1].depreciation.toByn();
    final sumOfDigits = totalYears * (totalYears + 1) ~/ 2;
    final remainingYears = totalYears - year + 1;

    final question = template
        .replaceAll('{Ф}', f.toStringAsFixed(0))
        .replaceAll('{T}', totalYears.toString())
        .replaceAll('{t}', year.toString());

    return NumericTaskInstance(
      taskId: id,
      lessonId: lessonId,
      title: title,
      questionText: question,
      paramValues: {'Ф': f, 'T': totalYears.toDouble(), 't': year.toDouble()},
      targets: [
        NumericTaskTarget(
          key: 'depreciation_syd',
          label: 'Амортизация за $year-й год',
          unit: 'Br',
          expectedValue: dep,
          tolerance: 0.01,
          decimals: 2,
        ),
      ],
      solutionSteps: [
        NumericSolutionStep(
          title: 'Сумма чисел лет',
          formulaTex: r'S = \frac{T(T+1)}{2}',
          explanation: '$totalYears × ($totalYears + 1) / 2 = $sumOfDigits.',
        ),
        NumericSolutionStep(
          title: 'Формула амортизации СЧЛ (F072)',
          formulaTex: r'A_t = (Ф - Ф_{ликв}) \times \frac{T - t + 1}{S}',
          explanation:
              '${f.toStringAsFixed(0)} × ($remainingYears / $sumOfDigits) = '
              '${dep.toStringAsFixed(2)} Br.',
        ),
      ],
    );
  }
}

class _L04FoTask extends NumericTaskDefinition {
  const _L04FoTask()
    : super(
        id: 'nt_L04_fo',
        lessonId: 'L04',
        title: 'Фондоотдача и фондоёмкость основных средств',
        template:
            'Выручка за год — {В} Br, среднегодовая стоимость основных средств — {Ф} Br. Найдите фондоотдачу (Фо).',
        params: const [
          NumericTaskParam(
            name: 'В',
            label: 'Выручка за год',
            unit: 'Br',
            min: 100000,
            max: 800000,
            step: 1000,
            decimals: 0,
          ),
          NumericTaskParam(
            name: 'Ф',
            label: 'Среднегодовая стоимость ОС',
            unit: 'Br',
            min: 30000,
            max: 200000,
            step: 1000,
            decimals: 0,
          ),
        ],
        answerFormulaId: 'F077',
      );

  @override
  NumericTaskInstance instantiate(Rng rng) {
    final b = params[0].generateValue(rng);
    final f = params[1].generateValue(rng);
    return instantiateWithParams({'В': b, 'Ф': f});
  }

  @override
  NumericTaskInstance instantiateWithParams(Map<String, double> values) {
    final b = values['В'] ?? 400000.0;
    final f = values['Ф'] ?? 80000.0;

    final fo = capitalProductivity(
      outputOrRevenue: Money.fromByn(b),
      averageFixedAssets: Money.fromByn(f),
    ).valueOrThrow;
    final fe = capitalIntensity(
      outputOrRevenue: Money.fromByn(b),
      averageFixedAssets: Money.fromByn(f),
    ).valueOrThrow;

    final question = template
        .replaceAll('{В}', b.toStringAsFixed(0))
        .replaceAll('{Ф}', f.toStringAsFixed(0));

    return NumericTaskInstance(
      taskId: id,
      lessonId: lessonId,
      title: title,
      questionText: question,
      paramValues: {'В': b, 'Ф': f},
      targets: [
        NumericTaskTarget(
          key: 'capital_productivity',
          label: 'Фондоотдача (Фо)',
          unit: '',
          expectedValue: fo,
          tolerance: 0.01,
          decimals: 2,
        ),
      ],
      solutionSteps: [
        NumericSolutionStep(
          title: 'Фондоотдача (F077)',
          formulaTex: r'Ф_о = \frac{В}{Ф_{ср}}',
          explanation:
              '${b.toStringAsFixed(0)} / ${f.toStringAsFixed(0)} = '
              '${fo.toStringAsFixed(2)}.',
        ),
        NumericSolutionStep(
          title: 'Справочно: фондоёмкость (F078)',
          formulaTex: r'Ф_е = \frac{1}{Ф_о} = \frac{Ф_{ср}}{В}',
          explanation:
              '${f.toStringAsFixed(0)} / ${b.toStringAsFixed(0)} = '
              '${fe.toStringAsFixed(3)}.',
        ),
      ],
    );
  }
}

// ============================================================================
// L05: Оборотные средства
// ============================================================================

class _L05NormTask extends NumericTaskDefinition {
  const _L05NormTask()
    : super(
        id: 'nt_L05_norm',
        lessonId: 'L05',
        title: 'Норматив производственного запаса',
        template:
            'Расход материала — {q} кг в день по цене {p} Br/кг. Текущий запас — {a} дн., страховой — {b} дн., подготовительный — {c} дн. Найдите норматив производственного запаса.',
        params: const [
          NumericTaskParam(
            name: 'q',
            label: 'Расход в день',
            unit: 'кг',
            min: 20,
            max: 300,
            step: 5,
            decimals: 0,
          ),
          NumericTaskParam(
            name: 'p',
            label: 'Цена за кг',
            unit: 'Br',
            min: 0.50,
            max: 20.00,
            step: 0.05,
            decimals: 2,
          ),
          NumericTaskParam(
            name: 'a',
            label: 'Текущий запас',
            unit: 'дн.',
            min: 3,
            max: 20,
            step: 1,
            decimals: 0,
          ),
          NumericTaskParam(
            name: 'b',
            label: 'Страховой запас',
            unit: 'дн.',
            min: 1,
            max: 7,
            step: 1,
            decimals: 0,
          ),
          NumericTaskParam(
            name: 'c',
            label: 'Подготовительный запас',
            unit: 'дн.',
            min: 0,
            max: 2,
            step: 1,
            decimals: 0,
          ),
        ],
        answerFormulaId: 'F137',
      );

  @override
  NumericTaskInstance instantiate(Rng rng) {
    final q = params[0].generateValue(rng);
    final p = params[1].generateValue(rng);
    final a = params[2].generateValue(rng);
    final b = params[3].generateValue(rng);
    final c = params[4].generateValue(rng);
    return instantiateWithParams({'q': q, 'p': p, 'a': a, 'b': b, 'c': c});
  }

  @override
  NumericTaskInstance instantiateWithParams(Map<String, double> values) {
    final q = values['q'] ?? 100.0;
    final p = values['p'] ?? 1.15;
    final a = values['a'] ?? 5.0;
    final b = values['b'] ?? 2.0;
    final c = values['c'] ?? 0.0;

    final dailyCost = Money.fromByn(q * p);
    final normDays = a + b + c;
    final normMoney = stockReserveNormative(
      dailyMaterialCost: dailyCost,
      totalStockNormDays: normDays,
    ).toByn();

    final question = template
        .replaceAll('{q}', q.toStringAsFixed(0))
        .replaceAll('{p}', p.toStringAsFixed(2))
        .replaceAll('{a}', a.toStringAsFixed(0))
        .replaceAll('{b}', b.toStringAsFixed(0))
        .replaceAll('{c}', c.toStringAsFixed(0));

    return NumericTaskInstance(
      taskId: id,
      lessonId: lessonId,
      title: title,
      questionText: question,
      paramValues: {'q': q, 'p': p, 'a': a, 'b': b, 'c': c},
      targets: [
        NumericTaskTarget(
          key: 'stock_norm',
          label: 'Норматив запаса (Нпз)',
          unit: 'Br',
          expectedValue: normMoney,
          tolerance: 0.01,
          decimals: 2,
        ),
      ],
      solutionSteps: [
        NumericSolutionStep(
          title: 'Среднесуточный расход в деньгах (F134)',
          formulaTex: r'M_{сут} = q \times p',
          explanation:
              '${q.toStringAsFixed(0)} × ${p.toStringAsFixed(2)} = '
              '${dailyCost.toByn().toStringAsFixed(2)} Br/день.',
        ),
        NumericSolutionStep(
          title: 'Общая норма запаса в днях (F135)',
          formulaTex: r'N = a + b + c',
          explanation:
              '${a.toStringAsFixed(0)} + ${b.toStringAsFixed(0)} + ${c.toStringAsFixed(0)} = '
              '${normDays.toStringAsFixed(0)} дней.',
        ),
        NumericSolutionStep(
          title: 'Норматив запаса (F137)',
          formulaTex: r'Н_{пз} = M_{сут} \times N',
          explanation:
              '${dailyCost.toByn().toStringAsFixed(2)} × ${normDays.toStringAsFixed(0)} = '
              '${normMoney.toStringAsFixed(2)} Br.',
        ),
      ],
    );
  }
}

class _L05TurnoverTask extends NumericTaskDefinition {
  const _L05TurnoverTask()
    : super(
        id: 'nt_L05_turnover',
        lessonId: 'L05',
        title: 'Оборачиваемость оборотных средств',
        template:
            'Выручка за год — {РП} Br, средний остаток оборотных средств — {О} Br. Найдите коэффициент оборачиваемости (Коб) при 360 днях в году.',
        params: const [
          NumericTaskParam(
            name: 'РП',
            label: 'Выручка за год',
            unit: 'Br',
            min: 200000,
            max: 1000000,
            step: 1000,
            decimals: 0,
          ),
          NumericTaskParam(
            name: 'О',
            label: 'Средний остаток оборотных средств',
            unit: 'Br',
            min: 10000,
            max: 80000,
            step: 100,
            decimals: 0,
          ),
        ],
        answerFormulaId: 'F126',
      );

  @override
  NumericTaskInstance instantiate(Rng rng) {
    final rp = params[0].generateValue(rng);
    final o = params[1].generateValue(rng);
    return instantiateWithParams({'РП': rp, 'О': o});
  }

  @override
  NumericTaskInstance instantiateWithParams(Map<String, double> values) {
    final rp = values['РП'] ?? 400000.0;
    final o = values['О'] ?? 20000.0;

    final kob = turnoverRatio(
      salesRevenue: Money.fromByn(rp),
      averageWorkingCapital: Money.fromByn(o),
    ).valueOrThrow;
    final tob = turnoverDurationDays(
      salesRevenue: Money.fromByn(rp),
      averageWorkingCapital: Money.fromByn(o),
      daysInPeriod: 360,
    ).valueOrThrow;

    final question = template
        .replaceAll('{РП}', rp.toStringAsFixed(0))
        .replaceAll('{О}', o.toStringAsFixed(0));

    return NumericTaskInstance(
      taskId: id,
      lessonId: lessonId,
      title: title,
      questionText: question,
      paramValues: {'РП': rp, 'О': o},
      targets: [
        NumericTaskTarget(
          key: 'turnover_ratio',
          label: 'Коэффициент оборачиваемости (Коб)',
          unit: 'оборотов',
          expectedValue: kob,
          tolerance: 0.01,
          decimals: 2,
        ),
      ],
      solutionSteps: [
        NumericSolutionStep(
          title: 'Коэффициент оборачиваемости (F126)',
          formulaTex: r'К_{об} = \frac{РП}{ОбС_{ср}}',
          explanation:
              '${rp.toStringAsFixed(0)} / ${o.toStringAsFixed(0)} = '
              '${kob.toStringAsFixed(2)} оборотов.',
        ),
        NumericSolutionStep(
          title: 'Длительность одного оборота (F128)',
          formulaTex: r'Т_{об} = \frac{360}{К_{об}}',
          explanation:
              '360 / ${kob.toStringAsFixed(2)} = '
              '${tob.toStringAsFixed(1)} дня.',
        ),
      ],
    );
  }
}

// ============================================================================
// L06: Труд, производительность и оплата
// ============================================================================

class _L06NetPayTask extends NumericTaskDefinition {
  const _L06NetPayTask()
    : super(
        id: 'nt_L06_net_pay',
        lessonId: 'L06',
        title: 'Расчёт зарплаты на руки и взносов нанимателя',
        template:
            'Начислено {Н} Br. Подоходный налог 13%, взнос работника в ФСЗН 1%. Сколько работник получит на руки?',
        params: const [
          NumericTaskParam(
            name: 'Н',
            label: 'Начисленная зарплата',
            unit: 'Br',
            min: 900,
            max: 4000,
            step: 10,
            decimals: 0,
          ),
        ],
        answerFormulaId: 'F106',
      );

  @override
  NumericTaskInstance instantiate(Rng rng) {
    final h = params[0].generateValue(rng);
    return instantiateWithParams({'Н': h});
  }

  @override
  NumericTaskInstance instantiateWithParams(Map<String, double> values) {
    final h = values['Н'] ?? 1500.0;
    final gross = Money.fromByn(h);

    final pit = calculatePersonalIncomeTaxMonthly(monthlyIncome: gross);
    final fsznEmployee = employeeFszn(gross);
    final netPay = netSalaryPayout(
      grossSalary: gross,
      personalIncomeTax: pit,
      employeeFsznAmount: fsznEmployee,
    ).toByn();
    final employerTaxes = totalEmployerSocialCharges(gross).toByn();

    final question = template.replaceAll('{Н}', h.toStringAsFixed(0));

    return NumericTaskInstance(
      taskId: id,
      lessonId: lessonId,
      title: title,
      questionText: question,
      paramValues: {'Н': h},
      targets: [
        NumericTaskTarget(
          key: 'net_pay',
          label: 'Зарплата на руки',
          unit: 'Br',
          expectedValue: netPay,
          tolerance: 0.01,
          decimals: 2,
        ),
      ],
      solutionSteps: [
        NumericSolutionStep(
          title: 'Удержания из зарплаты работника',
          formulaTex: r'Удержания = Подоходный (13\%) + ФСЗН (1\%)',
          explanation:
              'Подоходный налог 13%: ${h.toStringAsFixed(0)} × 13% = ${pit.toByn().toStringAsFixed(2)} Br. '
              'ФСЗН работника 1%: ${h.toStringAsFixed(0)} × 1% = ${fsznEmployee.toByn().toStringAsFixed(2)} Br.',
        ),
        NumericSolutionStep(
          title: 'Сумма к выплате на руки (F106)',
          formulaTex: r'ЗП_{на руки} = Начислено - Подоходный - ФСЗН_{1\%}',
          explanation:
              '${h.toStringAsFixed(0)} - ${pit.toByn().toStringAsFixed(2)} - ${fsznEmployee.toByn().toStringAsFixed(2)} = '
              '${netPay.toStringAsFixed(2)} Br.',
        ),
        NumericSolutionStep(
          title: 'Справочно: затраты нанимателя сверху (34,6%)',
          formulaTex: r'Взносы_{наниматель} = Начислено \times (34\% + 0,6\%)',
          explanation:
              'ФСЗН нанимателя 34% + Белгосстрах 0,6% = '
              '${employerTaxes.toStringAsFixed(2)} Br.',
        ),
      ],
    );
  }
}

class _L06HeadcountTask extends NumericTaskDefinition {
  const _L06HeadcountTask()
    : super(
        id: 'nt_L06_headcount',
        lessonId: 'L06',
        title: 'Расчёт необходимой численности рабочих',
        template:
            'Программа — {Q} изделий в месяц, норма времени — {t} мин на изделие, фонд времени одного рабочего — {Ф} ч, нормы выполняются на 100%. Сколько нужно рабочих?',
        params: const [
          NumericTaskParam(
            name: 'Q',
            label: 'Программа выпуска',
            unit: 'шт.',
            min: 10000,
            max: 40000,
            step: 500,
            decimals: 0,
          ),
          NumericTaskParam(
            name: 't',
            label: 'Норма времени на изделие',
            unit: 'мин',
            min: 0.8,
            max: 3.0,
            step: 0.1,
            decimals: 1,
          ),
          NumericTaskParam(
            name: 'Ф',
            label: 'Фонд времени одного рабочего',
            unit: 'ч',
            min: 150,
            max: 176,
            step: 1,
            decimals: 0,
          ),
        ],
        answerFormulaId: 'F096',
      );

  @override
  NumericTaskInstance instantiate(Rng rng) {
    final q = params[0].generateValue(rng);
    final t = params[1].generateValue(rng);
    final f = params[2].generateValue(rng);
    return instantiateWithParams({'Q': q, 't': t, 'Ф': f});
  }

  @override
  NumericTaskInstance instantiateWithParams(Map<String, double> values) {
    final q = (values['Q'] ?? 20000.0).round();
    final t = values['t'] ?? 1.5;
    final f = (values['Ф'] ?? 165.0).round();

    final totalHours = q * (t / 60.0);
    final result = requiredHeadcountByLaborIntensity(
      totalLaborHours: totalHours,
      effectiveTimeFundHours: f.toDouble(),
    );
    final count = result.valueOrThrow.toDouble();
    final exactWorkers = totalHours / f;

    final question = template
        .replaceAll('{Q}', q.toString())
        .replaceAll('{t}', t.toStringAsFixed(1))
        .replaceAll('{Ф}', f.toString());

    return NumericTaskInstance(
      taskId: id,
      lessonId: lessonId,
      title: title,
      questionText: question,
      paramValues: {'Q': q.toDouble(), 't': t, 'Ф': f.toDouble()},
      targets: [
        NumericTaskTarget(
          key: 'headcount',
          label: 'Численность рабочих',
          unit: 'чел.',
          expectedValue: count,
          tolerance: 0.0,
          decimals: 0,
        ),
      ],
      solutionSteps: [
        NumericSolutionStep(
          title: 'Общая трудоёмкость программы',
          formulaTex: r'T_{общ} = Q \times \frac{t}{60}',
          explanation:
              '$q × ($t / 60) = ${totalHours.toStringAsFixed(2)} нормо-часов.',
        ),
        NumericSolutionStep(
          title: 'Расчёт численности с округлением вверх (F096)',
          formulaTex: r'Ч = \lceil \frac{T_{общ}}{Ф} \rceil',
          explanation:
              '${totalHours.toStringAsFixed(2)} / $f = ${exactWorkers.toStringAsFixed(3)} чел. '
              'Округляем вверх до целого человека: ${count.toStringAsFixed(0)} чел.',
        ),
      ],
    );
  }
}

// ============================================================================
// L07: Прибыль и рентабельность
// ============================================================================

class _L07ProfitTask extends NumericTaskDefinition {
  const _L07ProfitTask()
    : super(
        id: 'nt_L07_profit',
        lessonId: 'L07',
        title: 'Расчёт чистой прибыли организации',
        template:
            'Выручка без НДС — {В} Br, себестоимость реализованной продукции — {С} Br, управленческие расходы — {У} Br, расходы на реализацию — {Р} Br, проценты — {I} Br, налог на прибыль 20%. Найдите чистую прибыль.',
        params: const [
          NumericTaskParam(
            name: 'В',
            label: 'Выручка без НДС',
            unit: 'Br',
            min: 20000,
            max: 60000,
            step: 100,
            decimals: 0,
          ),
          NumericTaskParam(
            name: 'С',
            label: 'Себестоимость',
            unit: 'Br',
            min: 10000,
            max: 35000,
            step: 100,
            decimals: 0,
          ),
          NumericTaskParam(
            name: 'У',
            label: 'Управленческие расходы',
            unit: 'Br',
            min: 2000,
            max: 8000,
            step: 100,
            decimals: 0,
          ),
          NumericTaskParam(
            name: 'Р',
            label: 'Расходы на реализацию',
            unit: 'Br',
            min: 2000,
            max: 8000,
            step: 100,
            decimals: 0,
          ),
          NumericTaskParam(
            name: 'I',
            label: 'Проценты по кредиту',
            unit: 'Br',
            min: 0,
            max: 1000,
            step: 10,
            decimals: 0,
          ),
        ],
        answerFormulaId: 'F162',
      );

  @override
  NumericTaskInstance instantiate(Rng rng) {
    final b = params[0].generateValue(rng);
    final cRatio = 0.45 + rng.nextInt(21) * 0.01; // 0.45 .. 0.65
    final c = ((b * cRatio) / 100).round() * 100.0;
    final u = params[2].generateValue(rng);
    final r = params[3].generateValue(rng);
    final i = params[4].generateValue(rng);
    return instantiateWithParams({'В': b, 'С': c, 'У': u, 'Р': r, 'I': i});
  }

  @override
  NumericTaskInstance instantiateWithParams(Map<String, double> values) {
    final b = values['В'] ?? 40000.0;
    final c = values['С'] ?? 22000.0;
    final u = values['У'] ?? 4000.0;
    final r = values['Р'] ?? 3000.0;
    final i = values['I'] ?? 500.0;

    final salesProfit = b - c - u - r;
    final pretaxProfit = salesProfit - i;
    final tax = pretaxProfit > 0
        ? (pretaxProfit * 0.20 * 100).round() / 100.0
        : 0.0;
    final netProfit = pretaxProfit - tax;

    final question = template
        .replaceAll('{В}', b.toStringAsFixed(0))
        .replaceAll('{С}', c.toStringAsFixed(0))
        .replaceAll('{У}', u.toStringAsFixed(0))
        .replaceAll('{Р}', r.toStringAsFixed(0))
        .replaceAll('{I}', i.toStringAsFixed(0));

    return NumericTaskInstance(
      taskId: id,
      lessonId: lessonId,
      title: title,
      questionText: question,
      paramValues: {'В': b, 'С': c, 'У': u, 'Р': r, 'I': i},
      targets: [
        NumericTaskTarget(
          key: 'net_profit',
          label: 'Чистая прибыль',
          unit: 'Br',
          expectedValue: netProfit,
          tolerance: 0.01,
          decimals: 2,
        ),
      ],
      solutionSteps: [
        NumericSolutionStep(
          title: 'Прибыль от реализации (F160)',
          formulaTex: r'П_р = В - С - У - Р',
          explanation:
              '${b.toStringAsFixed(0)} - ${c.toStringAsFixed(0)} - ${u.toStringAsFixed(0)} - ${r.toStringAsFixed(0)} = '
              '${salesProfit.toStringAsFixed(2)} Br.',
        ),
        NumericSolutionStep(
          title: 'Прибыль до налогообложения (F161)',
          formulaTex: r'П_{дн} = П_р - I',
          explanation:
              '${salesProfit.toStringAsFixed(2)} - ${i.toStringAsFixed(0)} = '
              '${pretaxProfit.toStringAsFixed(2)} Br.',
        ),
        NumericSolutionStep(
          title: 'Чистая прибыль (F162)',
          formulaTex: pretaxProfit > 0
              ? r'П_ч = П_{дн} \times (1 - 0.20)'
              : r'П_ч = П_{дн} \text{ (убыток, налог 0)}',
          explanation: pretaxProfit > 0
              ? 'Налог 20%: ${tax.toStringAsFixed(2)} Br. '
                    'Чистая прибыль: ${netProfit.toStringAsFixed(2)} Br.'
              : 'При отрицательной прибыли налог не начисляется: ${netProfit.toStringAsFixed(2)} Br.',
        ),
      ],
    );
  }
}

// ============================================================================
// L08: Деньги и ликвидность
// ============================================================================

class _L08CashGapTask extends NumericTaskDefinition {
  const _L08CashGapTask()
    : super(
        id: 'nt_L08_cash_gap',
        lessonId: 'L08',
        title: 'Расчёт кассового разрыва',
        template:
            'На счёте {D} Br. Ежедневно поступает {r} Br. {k}-го числа нужно заплатить {S} Br. Каким будет максимальный кассовый разрыв за первые 10 дней?',
        params: const [
          NumericTaskParam(
            name: 'D',
            label: 'Начальный остаток денег',
            unit: 'Br',
            min: 1000,
            max: 8000,
            step: 100,
            decimals: 0,
          ),
          NumericTaskParam(
            name: 'r',
            label: 'Ежедневные поступления',
            unit: 'Br',
            min: 200,
            max: 900,
            step: 50,
            decimals: 0,
          ),
          NumericTaskParam(
            name: 'k',
            label: 'День крупного платежа',
            unit: '',
            min: 2,
            max: 6,
            step: 1,
            decimals: 0,
          ),
          NumericTaskParam(
            name: 'S',
            label: 'Сумма крупного платежа',
            unit: 'Br',
            min: 5000,
            max: 15000,
            step: 100,
            decimals: 0,
          ),
        ],
        answerFormulaId: 'F214',
      );

  @override
  NumericTaskInstance instantiate(Rng rng) {
    final d = params[0].generateValue(rng);
    final r = params[1].generateValue(rng);
    final k = params[2].generateValue(rng);
    final s = params[3].generateValue(rng);
    return instantiateWithParams({'D': d, 'r': r, 'k': k, 'S': s});
  }

  @override
  NumericTaskInstance instantiateWithParams(Map<String, double> values) {
    final d = values['D'] ?? 3000.0;
    final r = values['r'] ?? 500.0;
    final k = (values['k'] ?? 3.0).round();
    final s = values['S'] ?? 8000.0;

    final flows = List.generate(10, (idx) {
      final day = idx + 1;
      final out = day == k ? Money.fromByn(s) : Money.zero;
      return (inflow: Money.fromByn(r), outflow: out);
    });

    final forecast = forecastCashGap(
      startingCash: Money.fromByn(d),
      dailyCashFlows: flows,
    );
    final maxGap = forecast.maximumShortfall.toByn();
    final lowest = forecast.lowestBalance.toByn();

    final prePay = d + (k - 1) * r;
    final atPay = prePay + r - s;

    final question = template
        .replaceAll('{D}', d.toStringAsFixed(0))
        .replaceAll('{r}', r.toStringAsFixed(0))
        .replaceAll('{k}', k.toString())
        .replaceAll('{S}', s.toStringAsFixed(0));

    return NumericTaskInstance(
      taskId: id,
      lessonId: lessonId,
      title: title,
      questionText: question,
      paramValues: {'D': d, 'r': r, 'k': k.toDouble(), 'S': s},
      targets: [
        NumericTaskTarget(
          key: 'cash_gap',
          label: 'Максимальный кассовый разрыв',
          unit: 'Br',
          expectedValue: maxGap,
          tolerance: 0.01,
          decimals: 2,
        ),
      ],
      solutionSteps: [
        NumericSolutionStep(
          title: 'Остаток денег перед платежом',
          formulaTex: r'D_{k-1} = D_0 + (k - 1) \times r',
          explanation:
              'К началу дня $k поступило ${k - 1} × ${r.toStringAsFixed(0)} Br: '
              '${prePay.toStringAsFixed(2)} Br.',
        ),
        NumericSolutionStep(
          title: 'Остаток после платежа в день $k',
          formulaTex: r'D_k = D_{k-1} + r - S',
          explanation:
              '${prePay.toStringAsFixed(2)} + ${r.toStringAsFixed(0)} - ${s.toStringAsFixed(0)} = '
              '${atPay.toStringAsFixed(2)} Br.',
        ),
        NumericSolutionStep(
          title: 'Максимальный кассовый разрыв (F214)',
          formulaTex: r'Gap = \max(0, -D_{min})',
          explanation: lowest < 0
              ? 'Минимальный остаток составил ${lowest.toStringAsFixed(2)} Br. '
                    'Кассовый разрыв равен ${maxGap.toStringAsFixed(2)} Br.'
              : 'Остаток не опускался ниже нуля (минимум ${lowest.toStringAsFixed(2)} Br). '
                    'Кассового разрыва нет: 0 Br.',
        ),
      ],
    );
  }
}

// ============================================================================
// L09: Инвестиции и оценка проектов
// ============================================================================

class _L09NpvTask extends NumericTaskDefinition {
  const _L09NpvTask()
    : super(
        id: 'nt_L09_npv',
        lessonId: 'L09',
        title: 'Расчёт чистого дисконтированного дохода (NPV)',
        template:
            'Вложения {I} Br, ежегодный поток {CF} Br в течение {T} лет, ставка {r}%. Найдите NPV.',
        params: const [
          NumericTaskParam(
            name: 'I',
            label: 'Инвестиции',
            unit: 'Br',
            min: 5000,
            max: 50000,
            step: 500,
            decimals: 0,
          ),
          NumericTaskParam(
            name: 'CF',
            label: 'Ежегодный денежный поток',
            unit: 'Br',
            min: 1000,
            max: 20000,
            step: 100,
            decimals: 0,
          ),
          NumericTaskParam(
            name: 'T',
            label: 'Срок проекта',
            unit: 'лет',
            min: 3,
            max: 8,
            step: 1,
            decimals: 0,
          ),
          NumericTaskParam(
            name: 'r',
            label: 'Ставка дисконтирования',
            unit: '%',
            min: 8,
            max: 20,
            step: 1,
            decimals: 0,
          ),
        ],
        answerFormulaId: 'F173',
      );

  @override
  NumericTaskInstance instantiate(Rng rng) {
    final i = params[0].generateValue(rng);
    final cfRatio = 0.15 + rng.nextInt(26) * 0.01; // 0.15 .. 0.40
    final cf = ((i * cfRatio) / 10).round() * 10.0;
    final t = params[2].generateValue(rng).round();
    final r = params[3].generateValue(rng);
    return instantiateWithParams({'I': i, 'CF': cf, 'T': t.toDouble(), 'r': r});
  }

  @override
  NumericTaskInstance instantiateWithParams(Map<String, double> values) {
    final i = values['I'] ?? 20000.0;
    final cf = values['CF'] ?? 6000.0;
    final t = (values['T'] ?? 5.0).round();
    final r = values['r'] ?? 12.0;

    final cashFlows = List.filled(t, Money.fromByn(cf));
    final result = netPresentValue(
      initialInvestment: Money.fromByn(i),
      cashFlows: cashFlows,
      discountRate: r / 100.0,
    );
    final npv = result.valueOrThrow.toByn();

    final rFrac = r / 100.0;
    final annuityFactor = (1.0 - math.pow(1.0 + rFrac, -t)) / rFrac;
    final pv = cf * annuityFactor;

    final question = template
        .replaceAll('{I}', i.toStringAsFixed(0))
        .replaceAll('{CF}', cf.toStringAsFixed(0))
        .replaceAll('{T}', t.toString())
        .replaceAll('{r}', r.toStringAsFixed(0));

    return NumericTaskInstance(
      taskId: id,
      lessonId: lessonId,
      title: title,
      questionText: question,
      paramValues: {'I': i, 'CF': cf, 'T': t.toDouble(), 'r': r},
      targets: [
        NumericTaskTarget(
          key: 'npv',
          label: 'Чистый дисконтированный доход (NPV)',
          unit: 'Br',
          expectedValue: npv,
          tolerance: 1.0,
          decimals: 0,
        ),
      ],
      solutionSteps: [
        NumericSolutionStep(
          title: 'Коэффициент приведения аннуитета',
          formulaTex: r'K_{диск} = \frac{1 - (1 + r)^{-T}}{r}',
          explanation:
              'При r = ${r.toStringAsFixed(0)}% и T = $t лет: '
              'коэффициент равен ${annuityFactor.toStringAsFixed(4)}.',
        ),
        NumericSolutionStep(
          title: 'Дисконтированный поток поступлений',
          formulaTex: r'PV = CF \times K_{диск}',
          explanation:
              '${cf.toStringAsFixed(0)} × ${annuityFactor.toStringAsFixed(4)} = '
              '${pv.toStringAsFixed(2)} Br.',
        ),
        NumericSolutionStep(
          title: 'Чистый дисконтированный доход (F173)',
          formulaTex: r'NPV = PV - I_0',
          explanation:
              '${pv.toStringAsFixed(2)} - ${i.toStringAsFixed(0)} = '
              '${npv.toStringAsFixed(0)} Br.',
        ),
      ],
    );
  }
}

class _L09PaybackTask extends NumericTaskDefinition {
  const _L09PaybackTask()
    : super(
        id: 'nt_L09_payback',
        lessonId: 'L09',
        title: 'Простой срок окупаемости',
        template:
            'Вложения {I} Br, ежегодный поток {CF} Br. Найдите простой срок окупаемости.',
        params: const [
          NumericTaskParam(
            name: 'I',
            label: 'Вложения',
            unit: 'Br',
            min: 5000,
            max: 50000,
            step: 500,
            decimals: 0,
          ),
          NumericTaskParam(
            name: 'CF',
            label: 'Ежегодный поток',
            unit: 'Br',
            min: 1000,
            max: 15000,
            step: 100,
            decimals: 0,
          ),
        ],
        answerFormulaId: 'F178',
      );

  @override
  NumericTaskInstance instantiate(Rng rng) {
    final i = params[0].generateValue(rng);
    final cf = params[1].generateValue(rng);
    return instantiateWithParams({'I': i, 'CF': cf});
  }

  @override
  NumericTaskInstance instantiateWithParams(Map<String, double> values) {
    final i = values['I'] ?? 20000.0;
    final cf = values['CF'] ?? 5000.0;

    final result = simplePaybackPeriod(
      initialInvestment: Money.fromByn(i),
      annualCashFlow: Money.fromByn(cf),
    );
    final payback = result.valueOrThrow;

    final question = template
        .replaceAll('{I}', i.toStringAsFixed(0))
        .replaceAll('{CF}', cf.toStringAsFixed(0));

    return NumericTaskInstance(
      taskId: id,
      lessonId: lessonId,
      title: title,
      questionText: question,
      paramValues: {'I': i, 'CF': cf},
      targets: [
        NumericTaskTarget(
          key: 'payback',
          label: 'Простой срок окупаемости',
          unit: 'лет',
          expectedValue: payback,
          tolerance: 0.01,
          decimals: 2,
        ),
      ],
      solutionSteps: [
        NumericSolutionStep(
          title: 'Формула простого срока окупаемости (F178)',
          formulaTex: r'T_{ок} = \frac{I_0}{CF}',
          explanation:
              '${i.toStringAsFixed(0)} / ${cf.toStringAsFixed(0)} = '
              '${payback.toStringAsFixed(2)} года.',
        ),
      ],
    );
  }
}

// ============================================================================
// B02: Числовые задачи Раздела 5 Производство
// ============================================================================

class _Nt51SpoilageTask extends NumericTaskDefinition {
  const _Nt51SpoilageTask()
    : super(
        id: 'nt_5_1_spoilage',
        lessonId: '5.1',
        title: 'Потери от порчи нереализованной продукции',
        template:
            'Пекарня испекла {Q_plan} батонов, а спрос за день составил {Q_demand} шт. Прямые затраты на один батон — {V} Br. Найдите сумму потерь от списания порчи (в Br).',
        params: const [
          NumericTaskParam(
            name: 'Q_plan',
            label: 'План выпуска',
            unit: 'шт.',
            min: 260,
            max: 340,
            step: 5,
            decimals: 0,
          ),
          NumericTaskParam(
            name: 'Q_demand',
            label: 'Фактический спрос',
            unit: 'шт.',
            min: 200,
            max: 240,
            step: 5,
            decimals: 0,
          ),
          NumericTaskParam(
            name: 'V',
            label: 'Прямые переменные затраты',
            unit: 'Br',
            min: 0.50,
            max: 0.70,
            step: 0.01,
            decimals: 2,
          ),
        ],
        answerFormulaId: 'F_spoilage',
      );

  @override
  NumericTaskInstance instantiate(Rng rng) {
    final qPlan = params[0].generateValue(rng);
    final qDemand = params[1].generateValue(rng);
    final v = params[2].generateValue(rng);
    return instantiateWithParams({
      'Q_plan': qPlan,
      'Q_demand': qDemand,
      'V': v,
    });
  }

  @override
  NumericTaskInstance instantiateWithParams(Map<String, double> values) {
    final qPlan = (values['Q_plan'] ?? 295.0).round();
    final qDemand = (values['Q_demand'] ?? 240.0).round();
    final v = values['V'] ?? 0.59;

    final spoilageUnits = (qPlan - qDemand) > 0 ? (qPlan - qDemand) : 0;
    final spoilageLoss = (spoilageUnits * v * 100).round() / 100.0;

    final question = template
        .replaceAll('{Q_plan}', qPlan.toString())
        .replaceAll('{Q_demand}', qDemand.toString())
        .replaceAll('{V}', v.toStringAsFixed(2));

    return NumericTaskInstance(
      taskId: id,
      lessonId: lessonId,
      title: title,
      questionText: question,
      paramValues: {
        'Q_plan': qPlan.toDouble(),
        'Q_demand': qDemand.toDouble(),
        'V': v,
      },
      targets: [
        NumericTaskTarget(
          key: 'spoilage_loss',
          label: 'Потери от порчи',
          unit: 'Br',
          expectedValue: spoilageLoss,
          tolerance: 0.01,
          decimals: 2,
        ),
      ],
      solutionSteps: [
        NumericSolutionStep(
          title: 'Количество непроданных изделий',
          formulaTex: r'Q_{порча} = Q_{план} - Q_{спрос}',
          explanation:
              'Вычитаем спрос из плана выпуска: '
              '$qPlan - $qDemand = $spoilageUnits шт.',
        ),
        NumericSolutionStep(
          title: 'Потери от списания по себестоимости v',
          formulaTex: r'L_{порчи} = Q_{порча} \cdot v',
          explanation:
              'Умножаем списанные изделия на прямые переменные затраты v: '
              '$spoilageUnits * ${v.toStringAsFixed(2)} = ${spoilageLoss.toStringAsFixed(2)} Br.',
        ),
      ],
    );
  }
}

class _Nt52BottleneckTask extends NumericTaskDefinition {
  const _Nt52BottleneckTask()
    : super(
        id: 'nt_5_2_bottleneck',
        lessonId: '5.2',
        title: 'Вклад на единицу узкого ресурса',
        template:
            'Розничная цена изделия без НДС — {P} Br, переменные затраты — {V} Br. На выпечку 1 шт. расходуется {T} мин времени пекаря. Найдите маржинальный доход на 1 минуту труда пекаря (в Br/мин).',
        params: const [
          NumericTaskParam(
            name: 'P',
            label: 'Цена без НДС',
            unit: 'Br',
            min: 1.80,
            max: 3.20,
            step: 0.10,
            decimals: 2,
          ),
          NumericTaskParam(
            name: 'V',
            label: 'Переменные затраты',
            unit: 'Br',
            min: 0.50,
            max: 0.80,
            step: 0.01,
            decimals: 2,
          ),
          NumericTaskParam(
            name: 'T',
            label: 'Норма времени пекаря',
            unit: 'мин',
            min: 1.0,
            max: 3.0,
            step: 0.1,
            decimals: 1,
          ),
        ],
        answerFormulaId: 'F_margin_bottleneck',
      );

  @override
  NumericTaskInstance instantiate(Rng rng) {
    final p = params[0].generateValue(rng);
    final v = params[1].generateValue(rng);
    final t = params[2].generateValue(rng);
    return instantiateWithParams({'P': p, 'V': v, 'T': t});
  }

  @override
  NumericTaskInstance instantiateWithParams(Map<String, double> values) {
    final p = values['P'] ?? 1.91;
    final v = values['V'] ?? 0.59;
    final t = values['T'] ?? 1.2;

    final marginByn = p - v;
    final marginPerMin = marginPerBottleneckUnit(
      unitPriceNet: Money.fromByn(p),
      unitVariableCost: Money.fromByn(v),
      resourcePerUnit: t,
    ).valueOrThrow.toByn();

    final question = template
        .replaceAll('{P}', p.toStringAsFixed(2))
        .replaceAll('{V}', v.toStringAsFixed(2))
        .replaceAll('{T}', t.toStringAsFixed(1));

    return NumericTaskInstance(
      taskId: id,
      lessonId: lessonId,
      title: title,
      questionText: question,
      paramValues: {'P': p, 'V': v, 'T': t},
      targets: [
        NumericTaskTarget(
          key: 'margin_per_min',
          label: 'Маржа на минуту труда',
          unit: 'Br/мин',
          expectedValue: marginPerMin,
          tolerance: 0.01,
          decimals: 2,
        ),
      ],
      solutionSteps: [
        NumericSolutionStep(
          title: 'Маржинальный доход на штуку',
          formulaTex: r'МД_{ед} = P - v',
          explanation:
              'Вычитаем переменные затраты из цены без НДС: '
              '${p.toStringAsFixed(2)} - ${v.toStringAsFixed(2)} = ${marginByn.toStringAsFixed(2)} Br.',
        ),
        NumericSolutionStep(
          title: 'Маржинальный доход на единицу узкого ресурса',
          formulaTex: r'МД_{узк} = \frac{P - v}{t_{узк}}',
          explanation:
              'Делим маржу на штуку на время пекаря: '
              '${marginByn.toStringAsFixed(2)} / ${t.toStringAsFixed(1)} = ${marginPerMin.toStringAsFixed(2)} Br/мин.',
        ),
      ],
    );
  }
}

class _Nt53MaterialIntensityTask extends NumericTaskDefinition {
  const _Nt53MaterialIntensityTask()
    : super(
        id: 'nt_5_3_material_intensity',
        lessonId: '5.3',
        title: 'Материалоотдача продукции',
        template:
            'Месячная выручка пекарни без НДС составила {REV} Br, а материальные затраты — {MAT} Br. Найдите материалоотдачу (выручку на 1 Br сырья).',
        params: const [
          NumericTaskParam(
            name: 'REV',
            label: 'Выручка без НДС',
            unit: 'Br',
            min: 30000,
            max: 50000,
            step: 500,
            decimals: 0,
          ),
          NumericTaskParam(
            name: 'MAT',
            label: 'Материальные затраты',
            unit: 'Br',
            min: 8000,
            max: 15000,
            step: 100,
            decimals: 0,
          ),
        ],
        answerFormulaId: 'F_material_productivity',
      );

  @override
  NumericTaskInstance instantiate(Rng rng) {
    final rev = params[0].generateValue(rng);
    final mat = params[1].generateValue(rng);
    return instantiateWithParams({'REV': rev, 'MAT': mat});
  }

  @override
  NumericTaskInstance instantiateWithParams(Map<String, double> values) {
    final rev = values['REV'] ?? 36535.0;
    final mat = values['MAT'] ?? 10455.0;

    final mo = materialProductivity(
      revenue: Money.fromByn(rev),
      materialCosts: Money.fromByn(mat),
    ).valueOrThrow;
    final roundedMo = (mo * 100).round() / 100.0;

    final question = template
        .replaceAll('{REV}', rev.toStringAsFixed(0))
        .replaceAll('{MAT}', mat.toStringAsFixed(0));

    return NumericTaskInstance(
      taskId: id,
      lessonId: lessonId,
      title: title,
      questionText: question,
      paramValues: {'REV': rev, 'MAT': mat},
      targets: [
        NumericTaskTarget(
          key: 'material_productivity',
          label: 'Материалоотдача',
          unit: 'Br/Br',
          expectedValue: roundedMo,
          tolerance: 0.01,
          decimals: 2,
        ),
      ],
      solutionSteps: [
        NumericSolutionStep(
          title: 'Материалоотдача (МО)',
          formulaTex: r'МО = \frac{В}{МЗ}',
          explanation:
              'Делим выручку без НДС на сумму материальных затрат: '
              '${rev.toStringAsFixed(0)} / ${mat.toStringAsFixed(0)} = ${roundedMo.toStringAsFixed(2)} Br выручки на 1 Br сырья.',
        ),
      ],
    );
  }
}

// ============================================================================
// B03: Раздел 3 Оборотные средства и закупки
// ============================================================================

class _Nt31CccTask extends NumericTaskDefinition {
  const _Nt31CccTask()
    : super(
        id: 'nt_3_1_ccc',
        lessonId: '3.1',
        title: 'Финансовый цикл (CCC)',
        template:
            'Оборот запасов DIO составляет {DIO} дн., период дебиторки DSO — {DSO} дн., отсрочка кредиторки DPO — {DPO} дн. Найдите продолжительность финансового цикла (CCC) в днях.',
        params: const [
          NumericTaskParam(
            name: 'DIO',
            label: 'Оборот запасов',
            unit: 'дн.',
            min: 3,
            max: 20,
            step: 1,
            decimals: 0,
          ),
          NumericTaskParam(
            name: 'DSO',
            label: 'Сбор дебиторки',
            unit: 'дн.',
            min: 1,
            max: 10,
            step: 1,
            decimals: 0,
          ),
          NumericTaskParam(
            name: 'DPO',
            label: 'Отсрочка поставщиков',
            unit: 'дн.',
            min: 5,
            max: 30,
            step: 1,
            decimals: 0,
          ),
        ],
        answerFormulaId: 'F_cash_conversion_cycle',
      );

  @override
  NumericTaskInstance instantiate(Rng rng) {
    final dio = params[0].generateValue(rng);
    final dso = params[1].generateValue(rng);
    final dpo = params[2].generateValue(rng);
    return instantiateWithParams({'DIO': dio, 'DSO': dso, 'DPO': dpo});
  }

  @override
  NumericTaskInstance instantiateWithParams(Map<String, double> values) {
    final dio = (values['DIO'] ?? 5.0).roundToDouble();
    final dso = (values['DSO'] ?? 1.0).roundToDouble();
    final dpo = (values['DPO'] ?? 10.0).roundToDouble();

    final ccc = cashConversionCycleDays(
      dioDays: dio,
      dsoDays: dso,
      dpoDays: dpo,
    ).valueOrThrow;

    final question = template
        .replaceAll('{DIO}', dio.toStringAsFixed(0))
        .replaceAll('{DSO}', dso.toStringAsFixed(0))
        .replaceAll('{DPO}', dpo.toStringAsFixed(0));

    return NumericTaskInstance(
      taskId: id,
      lessonId: lessonId,
      title: title,
      questionText: question,
      paramValues: {'DIO': dio, 'DSO': dso, 'DPO': dpo},
      targets: [
        NumericTaskTarget(
          key: 'ccc',
          label: 'Финансовый цикл (CCC)',
          unit: 'дней',
          expectedValue: ccc,
          tolerance: 0.1,
          decimals: 0,
        ),
      ],
      solutionSteps: [
        NumericSolutionStep(
          title: 'Формула финансового цикла',
          formulaTex: r'CCC = DIO + DSO - DPO',
          explanation:
              'Складываем срок оборота запасов и дебиторки и вычитаем отсрочку поставщиков: '
              '${dio.toStringAsFixed(0)} + ${dso.toStringAsFixed(0)} - ${dpo.toStringAsFixed(0)} = ${ccc.toStringAsFixed(0)} дн.',
        ),
      ],
    );
  }
}

class _Nt33RopTask extends NumericTaskDefinition {
  const _Nt33RopTask()
    : super(
        id: 'nt_3_3_rop',
        lessonId: '3.3',
        title: 'Точка заказа (ROP)',
        template:
            'Среднедневной расход муки составляет {D} кг/день. Срок поставки L — {L} дн., норма страхового запаса — {S} дн. Рассчитайте точку заказа (ROP) в кг.',
        params: const [
          NumericTaskParam(
            name: 'D',
            label: 'Дневной расход',
            unit: 'кг/день',
            min: 50,
            max: 150,
            step: 5,
            decimals: 0,
          ),
          NumericTaskParam(
            name: 'L',
            label: 'Срок поставки',
            unit: 'дней',
            min: 1,
            max: 5,
            step: 1,
            decimals: 0,
          ),
          NumericTaskParam(
            name: 'S',
            label: 'Страховой запас',
            unit: 'дней',
            min: 1,
            max: 3,
            step: 1,
            decimals: 0,
          ),
        ],
        answerFormulaId: 'F_reorder_point',
      );

  @override
  NumericTaskInstance instantiate(Rng rng) {
    final d = params[0].generateValue(rng);
    final l = params[1].generateValue(rng);
    final s = params[2].generateValue(rng);
    return instantiateWithParams({'D': d, 'L': l, 'S': s});
  }

  @override
  NumericTaskInstance instantiateWithParams(Map<String, double> values) {
    final d = values['D'] ?? 95.0;
    final l = values['L'] ?? 2.0;
    final s = values['S'] ?? 2.0;

    final rop = reorderPoint(
      dailyConsumption: d,
      leadTimeDays: l,
      safetyStockDays: s,
    ).valueOrThrow;

    final question = template
        .replaceAll('{D}', d.toStringAsFixed(0))
        .replaceAll('{L}', l.toStringAsFixed(0))
        .replaceAll('{S}', s.toStringAsFixed(0));

    return NumericTaskInstance(
      taskId: id,
      lessonId: lessonId,
      title: title,
      questionText: question,
      paramValues: {'D': d, 'L': l, 'S': s},
      targets: [
        NumericTaskTarget(
          key: 'rop',
          label: 'Точка заказа (ROP)',
          unit: 'кг',
          expectedValue: rop,
          tolerance: 0.1,
          decimals: 0,
        ),
      ],
      solutionSteps: [
        NumericSolutionStep(
          title: 'Точка заказа (ROP)',
          formulaTex: r'ROP = (L + S_{страх}) \cdot d',
          explanation:
              'Складываем срок доставки и страховой запас, затем умножаем на дневной расход: '
              '(${l.toStringAsFixed(0)} + ${s.toStringAsFixed(0)}) * ${d.toStringAsFixed(0)} = ${rop.toStringAsFixed(0)} кг.',
        ),
      ],
    );
  }
}

class _Nt33EoqTask extends NumericTaskDefinition {
  const _Nt33EoqTask()
    : super(
        id: 'nt_3_3_eoq',
        lessonId: '3.3',
        title: 'Оптимальная партия заказа (EOQ)',
        template:
            'Потребность за период D составляет {D} ед., затраты на заказ S — {S} Br, затраты на хранение единицы H — {H} Br. Рассчитайте оптимальный размер заказа (EOQ) по формуле Уилсона.',
        params: const [
          NumericTaskParam(
            name: 'D',
            label: 'Потребность за период',
            unit: 'ед.',
            min: 1000,
            max: 5000,
            step: 200,
            decimals: 0,
          ),
          NumericTaskParam(
            name: 'S',
            label: 'Затраты на заказ',
            unit: 'Br',
            min: 20,
            max: 80,
            step: 5,
            decimals: 0,
          ),
          NumericTaskParam(
            name: 'H',
            label: 'Затраты на хранение',
            unit: 'Br/ед.',
            min: 0.20,
            max: 2.0,
            step: 0.10,
            decimals: 2,
          ),
        ],
        answerFormulaId: 'F_economic_order_quantity',
      );

  @override
  NumericTaskInstance instantiate(Rng rng) {
    final d = params[0].generateValue(rng);
    final s = params[1].generateValue(rng);
    final h = params[2].generateValue(rng);
    return instantiateWithParams({'D': d, 'S': s, 'H': h});
  }

  @override
  NumericTaskInstance instantiateWithParams(Map<String, double> values) {
    final d = values['D'] ?? 2860.0;
    final s = values['S'] ?? 40.0;
    final h = values['H'] ?? 0.40;

    final eoq = economicOrderQuantity(
      periodDemand: d,
      orderCost: Money.fromByn(s),
      holdingCostPerUnit: Money.fromByn(h),
    ).valueOrThrow;
    final roundedEoq = eoq.roundToDouble();

    final question = template
        .replaceAll('{D}', d.toStringAsFixed(0))
        .replaceAll('{S}', s.toStringAsFixed(0))
        .replaceAll('{H}', h.toStringAsFixed(2));

    return NumericTaskInstance(
      taskId: id,
      lessonId: lessonId,
      title: title,
      questionText: question,
      paramValues: {'D': d, 'S': s, 'H': h},
      targets: [
        NumericTaskTarget(
          key: 'eoq',
          label: 'Оптимальная партия (EOQ)',
          unit: 'ед.',
          expectedValue: roundedEoq,
          tolerance: 1.0,
          decimals: 0,
        ),
      ],
      solutionSteps: [
        NumericSolutionStep(
          title: 'Формула Уилсона (EOQ)',
          formulaTex: r'EOQ = \sqrt{\frac{2 \cdot D \cdot S}{H}}',
          explanation:
              'Считаем: sqrt(2 * ${d.toStringAsFixed(0)} * ${s.toStringAsFixed(0)} / ${h.toStringAsFixed(2)}) = '
              '${eoq.toStringAsFixed(1)} ≈ ${roundedEoq.toStringAsFixed(0)} ед.',
        ),
      ],
    );
  }
}

// ============================================================================
// B04: Разделы 6-7 Затраты и ценообразование
// ============================================================================

class _Nt61DolTask extends NumericTaskDefinition {
  const _Nt61DolTask()
    : super(
        id: 'nt_6_1_dol',
        lessonId: '6.1',
        title: 'Сила операционного рычага (DOL)',
        template:
            'Маржинальный доход предприятия составляет {CM} Br, а прибыль от реализации — {OP} Br. Найдите силу операционного рычага (DOL) и округлите результат до двух знаков после запятой.',
        params: const [
          NumericTaskParam(
            name: 'CM',
            label: 'Маржинальный доход',
            unit: 'Br',
            min: 15000,
            max: 35000,
            step: 500,
            decimals: 0,
          ),
          NumericTaskParam(
            name: 'OP',
            label: 'Прибыль от реализации',
            unit: 'Br',
            min: 2000,
            max: 8000,
            step: 200,
            decimals: 0,
          ),
        ],
        answerFormulaId: 'F157',
      );

  @override
  NumericTaskInstance instantiate(Rng rng) {
    final cm = params[0].generateValue(rng);
    final op = params[1].generateValue(rng);
    return instantiateWithParams({'CM': cm, 'OP': op});
  }

  @override
  NumericTaskInstance instantiateWithParams(Map<String, double> values) {
    final cm = values['CM'] ?? 25598.0;
    final op = values['OP'] ?? 3687.0;

    final dolRes = operatingLeverage(
      contributionMargin: Money.fromByn(cm),
      operatingProfit: Money.fromByn(op),
    );
    final dol = dolRes.valueOrThrow;
    final roundedDol = (dol * 100).round() / 100.0;

    final question = template
        .replaceAll('{CM}', cm.toStringAsFixed(0))
        .replaceAll('{OP}', op.toStringAsFixed(0));

    return NumericTaskInstance(
      taskId: id,
      lessonId: lessonId,
      title: title,
      questionText: question,
      paramValues: {'CM': cm, 'OP': op},
      targets: [
        NumericTaskTarget(
          key: 'dol',
          label: 'Операционный рычаг (DOL)',
          unit: 'коэфф.',
          expectedValue: roundedDol,
          tolerance: 0.02,
          decimals: 2,
        ),
      ],
      solutionSteps: [
        NumericSolutionStep(
          title: 'Сила операционного рычага',
          formulaTex: r'DOL = \frac{\text{МД}}{\text{П}_{реал}}',
          explanation:
              'Делим маржинальный доход на прибыль от реализации: '
              '${cm.toStringAsFixed(0)} / ${op.toStringAsFixed(0)} = ${roundedDol.toStringAsFixed(2)}.',
        ),
      ],
    );
  }
}

class _Nt63CostReductionTask extends NumericTaskDefinition {
  const _Nt63CostReductionTask()
    : super(
        id: 'nt_6_3_cost_reduction',
        lessonId: '6.3',
        title: 'Снижение себестоимости за счёт сырья',
        template:
            'Индекс норм расхода сырья составил {INORM}, индекс цен сырья — {IPRICE}, а доля сырья в структуре затрат d_м — {SHARE}%. Рассчитайте изменение себестоимости в процентах (округлите до двух знаков).',
        params: const [
          NumericTaskParam(
            name: 'INORM',
            label: 'Индекс норм расхода',
            unit: 'коэфф.',
            min: 0.90,
            max: 1.00,
            step: 0.01,
            decimals: 2,
          ),
          NumericTaskParam(
            name: 'IPRICE',
            label: 'Индекс цен сырья',
            unit: 'коэфф.',
            min: 0.95,
            max: 1.10,
            step: 0.01,
            decimals: 2,
          ),
          NumericTaskParam(
            name: 'SHARE',
            label: 'Доля сырья в затратах',
            unit: '%',
            min: 20,
            max: 50,
            step: 5,
            decimals: 0,
          ),
        ],
        answerFormulaId: 'F_cost_reduction',
      );

  @override
  NumericTaskInstance instantiate(Rng rng) {
    final inorm = params[0].generateValue(rng);
    final iprice = params[1].generateValue(rng);
    final share = params[2].generateValue(rng);
    return instantiateWithParams({
      'INORM': inorm,
      'IPRICE': iprice,
      'SHARE': share,
    });
  }

  @override
  NumericTaskInstance instantiateWithParams(Map<String, double> values) {
    final inorm = values['INORM'] ?? 0.95;
    final iprice = values['IPRICE'] ?? 1.03;
    final share = values['SHARE'] ?? 32.0;

    final reduction = costReductionFromMaterialsPercent(
      normIndex: inorm,
      priceIndex: iprice,
      materialCostShare: share / 100.0,
    ).valueOrThrow;
    final roundedReduction = (reduction * 100).round() / 100.0;

    final question = template
        .replaceAll('{INORM}', inorm.toStringAsFixed(2))
        .replaceAll('{IPRICE}', iprice.toStringAsFixed(2))
        .replaceAll('{SHARE}', share.toStringAsFixed(0));

    return NumericTaskInstance(
      taskId: id,
      lessonId: lessonId,
      title: title,
      questionText: question,
      paramValues: {'INORM': inorm, 'IPRICE': iprice, 'SHARE': share},
      targets: [
        NumericTaskTarget(
          key: 'cost_reduction',
          label: 'Снижение себестоимости',
          unit: '%',
          expectedValue: roundedReduction,
          tolerance: 0.02,
          decimals: 2,
        ),
      ],
      solutionSteps: [
        NumericSolutionStep(
          title: 'Факторное изменение себестоимости',
          formulaTex:
              r'\Delta C_{м} = (1 - I_{нр} \cdot I_{ц}) \cdot d_{м} \cdot 100\%',
          explanation:
              'Считаем: (1 - ${inorm.toStringAsFixed(2)} * ${iprice.toStringAsFixed(2)}) * ${(share / 100.0).toStringAsFixed(2)} * 100% = '
              '${roundedReduction.toStringAsFixed(2)}%.',
        ),
      ],
    );
  }
}

class _Nt71VatMarkupTask extends NumericTaskDefinition {
  const _Nt71VatMarkupTask()
    : super(
        id: 'nt_7_1_vat_markup',
        lessonId: '7.1',
        title: 'Выделение НДС и наценка',
        template:
            'Розничная цена изделия на полке с НДС 10% составляет {GROSS} Br. Прямые переменные затраты v — {V} Br. Выделите НДС 10%, определите чистую цену без НДС и рассчитайте торговую наценку в % к затратам v (округлите до одного знака).',
        params: const [
          NumericTaskParam(
            name: 'GROSS',
            label: 'Цена с НДС',
            unit: 'Br',
            min: 1.50,
            max: 3.50,
            step: 0.10,
            decimals: 2,
          ),
          NumericTaskParam(
            name: 'V',
            label: 'Прямые затраты',
            unit: 'Br',
            min: 0.40,
            max: 0.90,
            step: 0.05,
            decimals: 2,
          ),
        ],
        answerFormulaId: 'F_markup',
      );

  @override
  NumericTaskInstance instantiate(Rng rng) {
    final gross = params[0].generateValue(rng);
    final v = params[1].generateValue(rng);
    return instantiateWithParams({'GROSS': gross, 'V': v});
  }

  @override
  NumericTaskInstance instantiateWithParams(Map<String, double> values) {
    final gross = values['GROSS'] ?? 2.10;
    final v = values['V'] ?? 0.59;

    final grossMoney = Money.fromByn(gross);
    final vat = grossMoney.vatFromGross(1000); // 10%
    final netMoney = grossMoney - vat;
    final markup = ((netMoney.toByn() - v) / v * 100.0 * 10).round() / 10.0;

    final question = template
        .replaceAll('{GROSS}', gross.toStringAsFixed(2))
        .replaceAll('{V}', v.toStringAsFixed(2));

    return NumericTaskInstance(
      taskId: id,
      lessonId: lessonId,
      title: title,
      questionText: question,
      paramValues: {'GROSS': gross, 'V': v},
      targets: [
        NumericTaskTarget(
          key: 'markup_pct',
          label: 'Торговая наценка',
          unit: '%',
          expectedValue: markup,
          tolerance: 0.2,
          decimals: 1,
        ),
      ],
      solutionSteps: [
        NumericSolutionStep(
          title: 'Выделение НДС 10% из розничной цены',
          formulaTex:
              r'\text{НДС} = P_{gross} \cdot \frac{10}{110},\quad P_{net} = P_{gross} - \text{НДС}',
          explanation:
              'Сумма НДС = ${gross.toStringAsFixed(2)} * 10 / 110 = ${vat.toByn().toStringAsFixed(2)} Br. '
              'Чистая цена P_net = ${netMoney.toByn().toStringAsFixed(2)} Br.',
        ),
        NumericSolutionStep(
          title: 'Торговая наценка к себестоимости',
          formulaTex: r'\text{Наценка} = \frac{P_{net} - v}{v} \cdot 100\%',
          explanation:
              '(${netMoney.toByn().toStringAsFixed(2)} - ${v.toStringAsFixed(2)}) / ${v.toStringAsFixed(2)} * 100% = '
              '${markup.toStringAsFixed(1)}%.',
        ),
      ],
    );
  }
}

// ============================================================================
// B05: Разделы 8-10 Налоги, баланс и кредиты
// ============================================================================

class _Nt83VatPayableTask extends NumericTaskDefinition {
  const _Nt83VatPayableTask()
    : super(
        id: 'nt_8_3_vat_payable',
        lessonId: '8.3',
        title: 'Расчёт НДС к уплате в бюджет',
        template:
            'Исходящий НДС за квартал составляет {OUTPUT} Br, а входящий НДС к вычету по счёту 18 — {INPUT} Br. Рассчитайте сумму НДС, подлежащую уплате в бюджет (если вычет больше начисления, введите 0).',
        params: const [
          NumericTaskParam(
            name: 'OUTPUT',
            label: 'Исходящий НДС',
            unit: 'Br',
            min: 2000,
            max: 8000,
            step: 200,
            decimals: 0,
          ),
          NumericTaskParam(
            name: 'INPUT',
            label: 'Входящий НДС к вычету',
            unit: 'Br',
            min: 1000,
            max: 7000,
            step: 200,
            decimals: 0,
          ),
        ],
        answerFormulaId: 'F_vat_payable',
      );

  @override
  NumericTaskInstance instantiate(Rng rng) {
    final out = params[0].generateValue(rng);
    final inp = params[1].generateValue(rng);
    return instantiateWithParams({'OUTPUT': out, 'INPUT': inp});
  }

  @override
  NumericTaskInstance instantiateWithParams(Map<String, double> values) {
    final out = values['OUTPUT'] ?? 4411.0;
    final inp = values['INPUT'] ?? 2183.0;

    final payable = out > inp ? (out - inp) : 0.0;
    final roundedPayable = (payable * 100).round() / 100.0;

    final question = template
        .replaceAll('{OUTPUT}', out.toStringAsFixed(0))
        .replaceAll('{INPUT}', inp.toStringAsFixed(0));

    return NumericTaskInstance(
      taskId: id,
      lessonId: lessonId,
      title: title,
      questionText: question,
      paramValues: {'OUTPUT': out, 'INPUT': inp},
      targets: [
        NumericTaskTarget(
          key: 'vat_payable',
          label: 'НДС к уплате',
          unit: 'Br',
          expectedValue: roundedPayable,
          tolerance: 0.01,
          decimals: 2,
        ),
      ],
      solutionSteps: [
        NumericSolutionStep(
          title: 'Формула расчёта НДС к уплате',
          formulaTex:
              r'\text{НДС}_{к\,упл} = \max\left(0,\; \text{НДС}_{исх} - \text{НДС}_{вх}\right)',
          explanation:
              'Вычитаем сумму налогового вычета из начисленного НДС: '
              '${out.toStringAsFixed(0)} - ${inp.toStringAsFixed(0)} = ${roundedPayable.toStringAsFixed(2)} Br.',
        ),
      ],
    );
  }
}

class _Nt92AutonomyTask extends NumericTaskDefinition {
  const _Nt92AutonomyTask()
    : super(
        id: 'nt_9_2_autonomy',
        lessonId: '9.2',
        title: 'Коэффициент автономии',
        template:
            'Собственный капитал организации составляет {EQ} Br, а совокупные активы (валюта баланса) — {ASSETS} Br. Рассчитайте коэффициент автономии K_авт (округлите до трёх знаков после запятой).',
        params: const [
          NumericTaskParam(
            name: 'EQ',
            label: 'Собственный капитал',
            unit: 'Br',
            min: 30000,
            max: 80000,
            step: 1000,
            decimals: 0,
          ),
          NumericTaskParam(
            name: 'ASSETS',
            label: 'Совокупные активы',
            unit: 'Br',
            min: 60000,
            max: 120000,
            step: 2000,
            decimals: 0,
          ),
        ],
        answerFormulaId: 'F212',
      );

  @override
  NumericTaskInstance instantiate(Rng rng) {
    final eq = params[0].generateValue(rng);
    final assets = params[1].generateValue(rng);
    return instantiateWithParams({'EQ': eq, 'ASSETS': assets});
  }

  @override
  NumericTaskInstance instantiateWithParams(Map<String, double> values) {
    final eq = values['EQ'] ?? 55000.0;
    final assets = values['ASSETS'] ?? 85000.0;

    final ratioRes = autonomyRatio(
      equity: Money.fromByn(eq),
      totalAssets: Money.fromByn(assets),
    );
    final ratio = ratioRes.valueOrThrow;
    final roundedRatio = (ratio * 1000).round() / 1000.0;

    final question = template
        .replaceAll('{EQ}', eq.toStringAsFixed(0))
        .replaceAll('{ASSETS}', assets.toStringAsFixed(0));

    return NumericTaskInstance(
      taskId: id,
      lessonId: lessonId,
      title: title,
      questionText: question,
      paramValues: {'EQ': eq, 'ASSETS': assets},
      targets: [
        NumericTaskTarget(
          key: 'autonomy_ratio',
          label: 'Коэффициент автономии',
          unit: 'коэфф.',
          expectedValue: roundedRatio,
          tolerance: 0.002,
          decimals: 3,
        ),
      ],
      solutionSteps: [
        NumericSolutionStep(
          title: 'Коэффициент автономии (финансовой независимости)',
          formulaTex: r'K_{авт} = \frac{\text{СК}}{\text{Активы}}',
          explanation:
              'Делим собственный капитал на совокупные активы: '
              '${eq.toStringAsFixed(0)} / ${assets.toStringAsFixed(0)} = ${roundedRatio.toStringAsFixed(3)}.',
        ),
      ],
    );
  }
}

class _Nt102AnnuityTask extends NumericTaskDefinition {
  const _Nt102AnnuityTask()
    : super(
        id: 'nt_10_2_annuity',
        lessonId: '10.2',
        title: 'Аннуитетный платёж по кредиту',
        template:
            'Организация оформила кредит на сумму {S} Br по ставке {RATE}% годовых на срок {MONTHS} месяцев. Рассчитайте размер ежемесячного аннуитетного платежа (округлите до двух знаков после запятой).',
        params: const [
          NumericTaskParam(
            name: 'S',
            label: 'Сумма кредита',
            unit: 'Br',
            min: 10000,
            max: 50000,
            step: 2000,
            decimals: 0,
          ),
          NumericTaskParam(
            name: 'RATE',
            label: 'Годовая ставка',
            unit: '%',
            min: 10.0,
            max: 18.0,
            step: 1.0,
            decimals: 0,
          ),
          NumericTaskParam(
            name: 'MONTHS',
            label: 'Срок в месяцах',
            unit: 'мес.',
            min: 12,
            max: 48,
            step: 12,
            decimals: 0,
          ),
        ],
        answerFormulaId: 'F186',
      );

  @override
  NumericTaskInstance instantiate(Rng rng) {
    final s = params[0].generateValue(rng);
    final rate = params[1].generateValue(rng);
    final months = params[2].generateValue(rng);
    return instantiateWithParams({'S': s, 'RATE': rate, 'MONTHS': months});
  }

  @override
  NumericTaskInstance instantiateWithParams(Map<String, double> values) {
    final s = values['S'] ?? 30000.0;
    final rate = values['RATE'] ?? 14.0;
    final months = (values['MONTHS'] ?? 36.0).round();

    final annuityMoney = monthlyAnnuityPayment(
      principal: Money.fromByn(s),
      annualInterestRate: rate / 100.0,
      termMonths: months,
    ).valueOrThrow;
    final annuityByn = annuityMoney.toByn();

    final question = template
        .replaceAll('{S}', s.toStringAsFixed(0))
        .replaceAll('{RATE}', rate.toStringAsFixed(0))
        .replaceAll('{MONTHS}', months.toString());

    return NumericTaskInstance(
      taskId: id,
      lessonId: lessonId,
      title: title,
      questionText: question,
      paramValues: {'S': s, 'RATE': rate, 'MONTHS': months.toDouble()},
      targets: [
        NumericTaskTarget(
          key: 'annuity',
          label: 'Аннуитетный платёж',
          unit: 'Br/мес',
          expectedValue: annuityByn,
          tolerance: 0.10,
          decimals: 2,
        ),
      ],
      solutionSteps: [
        NumericSolutionStep(
          title: 'Формула ежемесячного аннуитета',
          formulaTex:
              r'A = S \cdot \frac{i}{1 - (1 + i)^{-n}},\qquad i = \frac{r}{12}',
          explanation:
              'Считаем месячную ставку i = ${rate.toStringAsFixed(0)}% / 12 = ${(rate / 1200.0).toStringAsFixed(4)}. '
              'Аннуитетный платёж A = ${annuityByn.toStringAsFixed(2)} Br в месяц.',
        ),
      ],
    );
  }
}

// ----------------------------------------------------------------------------
// E04: Урок 8.4 — nt_8_4_dupont_roe и nt_8_4_productive_funds
// ----------------------------------------------------------------------------

class _Nt84DupontRoeTask extends NumericTaskDefinition {
  const _Nt84DupontRoeTask()
    : super(
        id: 'nt_8_4_dupont_roe',
        lessonId: '8.4',
        title: 'Факторное разложение ROE по модели Дюпона',
        template:
            'Годовая выручка без НДС составляет {REV} Br, чистая прибыль — {NP} Br, средние активы — {ASSETS} Br, средний собственный капитал — {EQ} Br. Рассчитайте чистую рентабельность продаж (Net ROS, %), оборачиваемость активов (раз) и рентабельность собственного капитала (ROE, %).',
        params: const [
          NumericTaskParam(
            name: 'REV',
            label: 'Годовая выручка без НДС',
            unit: 'Br',
            min: 300000,
            max: 600000,
            step: 20000,
            decimals: 0,
          ),
          NumericTaskParam(
            name: 'NP',
            label: 'Чистая прибыль',
            unit: 'Br',
            min: 20000,
            max: 60000,
            step: 2000,
            decimals: 0,
          ),
          NumericTaskParam(
            name: 'ASSETS',
            label: 'Средние активы',
            unit: 'Br',
            min: 70000,
            max: 150000,
            step: 5000,
            decimals: 0,
          ),
          NumericTaskParam(
            name: 'EQ',
            label: 'Средний собственный капитал',
            unit: 'Br',
            min: 40000,
            max: 90000,
            step: 5000,
            decimals: 0,
          ),
        ],
        answerFormulaId: 'F165',
      );

  @override
  NumericTaskInstance instantiate(Rng rng) {
    final rev = params[0].generateValue(rng);
    final np = params[1].generateValue(rng);
    final assets = params[2].generateValue(rng);
    final eq = params[3].generateValue(rng);
    return instantiateWithParams({
      'REV': rev,
      'NP': np,
      'ASSETS': assets,
      'EQ': eq,
    });
  }

  @override
  NumericTaskInstance instantiateWithParams(Map<String, double> values) {
    final rev = values['REV'] ?? 438420.0;
    final np = values['NP'] ?? 32040.0;
    final assets = values['ASSETS'] ?? 85000.0;
    final eq = values['EQ'] ?? 55000.0;

    final b = dupontRoe(
      netProfit: Money.fromByn(np),
      revenue: Money.fromByn(rev),
      averageAssets: Money.fromByn(assets),
      averageEquity: Money.fromByn(eq),
    ).valueOrThrow;

    final netRosRounded = (b.netRosPercent * 100).round() / 100.0;
    final turnoverRounded = (b.assetTurnover * 100).round() / 100.0;
    final roeRounded = (b.roePercent * 10).round() / 10.0;

    final question = template
        .replaceAll('{REV}', rev.toStringAsFixed(0))
        .replaceAll('{NP}', np.toStringAsFixed(0))
        .replaceAll('{ASSETS}', assets.toStringAsFixed(0))
        .replaceAll('{EQ}', eq.toStringAsFixed(0));

    return NumericTaskInstance(
      taskId: id,
      lessonId: lessonId,
      title: title,
      questionText: question,
      paramValues: {'REV': rev, 'NP': np, 'ASSETS': assets, 'EQ': eq},
      targets: [
        NumericTaskTarget(
          key: 'net_ros_pct',
          label: 'Чистая ROS (Пч / В)',
          unit: '%',
          expectedValue: netRosRounded,
          tolerance: 0.05,
          decimals: 2,
        ),
        NumericTaskTarget(
          key: 'asset_turnover',
          label: 'Оборачиваемость активов (В / Аср)',
          unit: 'об.',
          expectedValue: turnoverRounded,
          tolerance: 0.02,
          decimals: 2,
        ),
        NumericTaskTarget(
          key: 'roe_pct',
          label: 'Рентабельность собственного капитала (ROE)',
          unit: '%',
          expectedValue: roeRounded,
          tolerance: 0.2,
          decimals: 1,
        ),
      ],
      solutionSteps: [
        NumericSolutionStep(
          title: 'Шаг 1. Чистая рентабельность продаж (Net ROS)',
          formulaTex: r'\text{Net ROS} = \frac{\Pi_ч}{В} \cdot 100\%',
          explanation:
              '${np.toStringAsFixed(0)} / ${rev.toStringAsFixed(0)} × 100% = ${netRosRounded.toStringAsFixed(2)}%.',
        ),
        NumericSolutionStep(
          title: 'Шаг 2. Оборачиваемость активов и мультипликатор',
          formulaTex:
              r'K_{об.А} = \frac{В}{A_{ср}},\qquad M_{\text{СК}} = \frac{A_{ср}}{\text{СК}_{ср}}',
          explanation:
              'Оборачиваемость = ${rev.toStringAsFixed(0)} / ${assets.toStringAsFixed(0)} = ${turnoverRounded.toStringAsFixed(2)} об.; '
              'мультипликатор = ${assets.toStringAsFixed(0)} / ${eq.toStringAsFixed(0)} = ${b.equityMultiplier.toStringAsFixed(3)}.',
        ),
        NumericSolutionStep(
          title: 'Шаг 3. Пирамида Дюпона (ROE)',
          formulaTex:
              r'ROE = \text{Net ROS} \times K_{об.А} \times M_{\text{СК}}',
          explanation:
              '${netRosRounded.toStringAsFixed(2)}% × ${turnoverRounded.toStringAsFixed(2)} × ${b.equityMultiplier.toStringAsFixed(3)} = ${roeRounded.toStringAsFixed(1)}%.',
        ),
      ],
    );
  }
}

class _Nt84ProductiveFundsTask extends NumericTaskDefinition {
  const _Nt84ProductiveFundsTask()
    : super(
        id: 'nt_8_4_productive_funds',
        lessonId: '8.4',
        title: 'Рентабельность производственных фондов (Rпф)',
        template:
            'Годовая прибыль от реализации (EBIT) организации составляет {EBIT} Br, среднегодовая стоимость основных средств — {FA} Br, средние остатки оборотных средств — {WC} Br. Найдите общую рентабельность производственных фондов Rпф (%).',
        params: const [
          NumericTaskParam(
            name: 'EBIT',
            label: 'Прибыль от реализации (годовая)',
            unit: 'Br',
            min: 30000,
            max: 70000,
            step: 2000,
            decimals: 0,
          ),
          NumericTaskParam(
            name: 'FA',
            label: 'Среднегодовые ОС (Фср)',
            unit: 'Br',
            min: 50000,
            max: 120000,
            step: 5000,
            decimals: 0,
          ),
          NumericTaskParam(
            name: 'WC',
            label: 'Средние ОбС (ОбСср)',
            unit: 'Br',
            min: 15000,
            max: 40000,
            step: 2500,
            decimals: 0,
          ),
        ],
        answerFormulaId: 'F166',
      );

  @override
  NumericTaskInstance instantiate(Rng rng) {
    final ebit = params[0].generateValue(rng);
    final fa = params[1].generateValue(rng);
    final wc = params[2].generateValue(rng);
    return instantiateWithParams({'EBIT': ebit, 'FA': fa, 'WC': wc});
  }

  @override
  NumericTaskInstance instantiateWithParams(Map<String, double> values) {
    final ebit = values['EBIT'] ?? 44244.0;
    final fa = values['FA'] ?? 65000.0;
    final wc = values['WC'] ?? 20000.0;

    final rPf = returnOnProductionFunds(
      profit: Money.fromByn(ebit),
      averageFixedAssets: Money.fromByn(fa),
      averageWorkingCapital: Money.fromByn(wc),
    ).valueOrThrow;
    final rPfRounded = (rPf * 10).round() / 10.0;

    final question = template
        .replaceAll('{EBIT}', ebit.toStringAsFixed(0))
        .replaceAll('{FA}', fa.toStringAsFixed(0))
        .replaceAll('{WC}', wc.toStringAsFixed(0));

    return NumericTaskInstance(
      taskId: id,
      lessonId: lessonId,
      title: title,
      questionText: question,
      paramValues: {'EBIT': ebit, 'FA': fa, 'WC': wc},
      targets: [
        NumericTaskTarget(
          key: 'r_pf_pct',
          label: 'Рентабельность производственных фондов (Rпф)',
          unit: '%',
          expectedValue: rPfRounded,
          tolerance: 0.2,
          decimals: 1,
        ),
      ],
      solutionSteps: [
        NumericSolutionStep(
          title: 'Сумма производственных фондов',
          formulaTex: r'\text{ПФ}_{ср} = \Phi_{ср} + ОбС_{ср}',
          explanation:
              '${fa.toStringAsFixed(0)} + ${wc.toStringAsFixed(0)} = ${(fa + wc).toStringAsFixed(0)} Br.',
        ),
        NumericSolutionStep(
          title: 'Рентабельность производственных фондов',
          formulaTex:
              r'R_{пф} = \frac{\Pi_{реал}}{\Phi_{ср} + ОбС_{ср}} \cdot 100\%',
          explanation:
              '${ebit.toStringAsFixed(0)} / ${(fa + wc).toStringAsFixed(0)} × 100% = ${rPfRounded.toStringAsFixed(1)}%.',
        ),
      ],
    );
  }
}

// ----------------------------------------------------------------------------
// B06: Урок 1.1 — nt_1_1_swot_capacity
// ----------------------------------------------------------------------------

class _Nt11SwotTask extends NumericTaskDefinition {
  const _Nt11SwotTask()
    : super(
        id: 'nt_1_1_swot_capacity',
        lessonId: '1.1',
        title: 'Резерв мощности оборудования (SWOT)',
        template:
            'Суточная мощность печи составляет {CAP} шт., а текущий план выпуска — {PLAN} шт. Рассчитайте коэффициент резерва мощности печи в процентах (округлите до одного знака).',
        params: const [
          NumericTaskParam(
            name: 'CAP',
            label: 'Суточная мощность',
            unit: 'шт.',
            min: 600,
            max: 800,
            step: 20,
            decimals: 0,
          ),
          NumericTaskParam(
            name: 'PLAN',
            label: 'План выпуска',
            unit: 'шт.',
            min: 400,
            max: 560,
            step: 20,
            decimals: 0,
          ),
        ],
        answerFormulaId: 'F018',
      );

  @override
  NumericTaskInstance instantiate(Rng rng) {
    final cap = params[0].generateValue(rng);
    final plan = params[1].generateValue(rng);
    return instantiateWithParams({'CAP': cap, 'PLAN': plan});
  }

  @override
  NumericTaskInstance instantiateWithParams(Map<String, double> values) {
    final cap = (values['CAP'] ?? 660.0).round();
    final plan = (values['PLAN'] ?? 448.0).round();

    final reserveRatio = (cap - plan) / cap;
    final reservePct = (reserveRatio * 1000).round() / 10.0;

    final question = template
        .replaceAll('{CAP}', cap.toString())
        .replaceAll('{PLAN}', plan.toString());

    return NumericTaskInstance(
      taskId: id,
      lessonId: lessonId,
      title: title,
      questionText: question,
      paramValues: {'CAP': cap.toDouble(), 'PLAN': plan.toDouble()},
      targets: [
        NumericTaskTarget(
          key: 'reserve',
          label: 'Резерв мощности',
          unit: '%',
          expectedValue: reservePct,
          tolerance: 0.1,
          decimals: 1,
        ),
      ],
      solutionSteps: [
        NumericSolutionStep(
          title: 'Коэффициент резерва мощности',
          formulaTex: r'K_{рез} = \frac{M - Q_{пл}}{M} \cdot 100\%',
          explanation:
              'K_рез = ($cap - $plan) / $cap * 100% = ${reservePct.toStringAsFixed(1)}%.',
        ),
      ],
    );
  }
}

// ----------------------------------------------------------------------------
// B06: Урок 1.2 — nt_1_2_equity
// ----------------------------------------------------------------------------

class _Nt12EquityTask extends NumericTaskDefinition {
  const _Nt12EquityTask()
    : super(
        id: 'nt_1_2_equity',
        lessonId: '1.2',
        title: 'Доля уставного фонда в собственном капитале',
        template:
            'Уставный капитал ООО составляет {CHARTER} Br, а нераспределённая прибыль — {RETAINED} Br. Рассчитайте долю уставного фонда в собственном капитале организации в процентах (округлите до одного знака).',
        params: const [
          NumericTaskParam(
            name: 'CHARTER',
            label: 'Уставный капитал',
            unit: 'Br',
            min: 30000,
            max: 70000,
            step: 5000,
            decimals: 0,
          ),
          NumericTaskParam(
            name: 'RETAINED',
            label: 'Нераспределённая прибыль',
            unit: 'Br',
            min: 5000,
            max: 35000,
            step: 5000,
            decimals: 0,
          ),
        ],
        answerFormulaId: 'F201',
      );

  @override
  NumericTaskInstance instantiate(Rng rng) {
    final charter = params[0].generateValue(rng);
    final retained = params[1].generateValue(rng);
    return instantiateWithParams({'CHARTER': charter, 'RETAINED': retained});
  }

  @override
  NumericTaskInstance instantiateWithParams(Map<String, double> values) {
    final charter = values['CHARTER'] ?? 55000.0;
    final retained = values['RETAINED'] ?? 15000.0;

    final totalEquity = charter + retained;
    final sharePct = ((charter / totalEquity) * 1000).round() / 10.0;

    final question = template
        .replaceAll('{CHARTER}', charter.toStringAsFixed(0))
        .replaceAll('{RETAINED}', retained.toStringAsFixed(0));

    return NumericTaskInstance(
      taskId: id,
      lessonId: lessonId,
      title: title,
      questionText: question,
      paramValues: {'CHARTER': charter, 'RETAINED': retained},
      targets: [
        NumericTaskTarget(
          key: 'charter_share',
          label: 'Доля уставного капитала',
          unit: '%',
          expectedValue: sharePct,
          tolerance: 0.1,
          decimals: 1,
        ),
      ],
      solutionSteps: [
        NumericSolutionStep(
          title: 'Доля уставного фонда в собственном капитале',
          formulaTex:
              r'd_{УФ} = \frac{УФ}{СК} \cdot 100\% = \frac{УФ}{УФ + НП} \cdot 100\%',
          explanation:
              'd_УФ = ${charter.toStringAsFixed(0)} / (${charter.toStringAsFixed(0)} + ${retained.toStringAsFixed(0)}) * 100% = ${sharePct.toStringAsFixed(1)}%.',
        ),
      ],
    );
  }
}

// ----------------------------------------------------------------------------
// B06: Урок 1.3 — nt_1_3_department_cost
// ----------------------------------------------------------------------------

class _Nt13DepartmentCostTask extends NumericTaskDefinition {
  const _Nt13DepartmentCostTask()
    : super(
        id: 'nt_1_3_department_cost',
        lessonId: '1.3',
        title: 'Структура производственных затрат',
        template:
            'Прямые затраты цеха выпечки (счёт 20) составили {C_MAIN} Br, расходы торгового зала (счёт 44) — {C_SELL} Br, общехозяйственные затраты (счёт 26) — {C_ADM} Br. Найдите долю цеха выпечки в совокупных текущих расходах в процентах (округлите до одного знака).',
        params: const [
          NumericTaskParam(
            name: 'C_MAIN',
            label: 'Затраты цеха',
            unit: 'Br',
            min: 15000,
            max: 30000,
            step: 1000,
            decimals: 0,
          ),
          NumericTaskParam(
            name: 'C_SELL',
            label: 'Расходы на реализацию',
            unit: 'Br',
            min: 4000,
            max: 10000,
            step: 500,
            decimals: 0,
          ),
          NumericTaskParam(
            name: 'C_ADM',
            label: 'Общехозяйственные затраты',
            unit: 'Br',
            min: 5000,
            max: 12000,
            step: 500,
            decimals: 0,
          ),
        ],
        answerFormulaId: 'F147',
      );

  @override
  NumericTaskInstance instantiate(Rng rng) {
    final cMain = params[0].generateValue(rng);
    final cSell = params[1].generateValue(rng);
    final cAdm = params[2].generateValue(rng);
    return instantiateWithParams({
      'C_MAIN': cMain,
      'C_SELL': cSell,
      'C_ADM': cAdm,
    });
  }

  @override
  NumericTaskInstance instantiateWithParams(Map<String, double> values) {
    final cMain = values['C_MAIN'] ?? 20000.0;
    final cSell = values['C_SELL'] ?? 6000.0;
    final cAdm = values['C_ADM'] ?? 8000.0;

    final totalCost = cMain + cSell + cAdm;
    final sharePct = ((cMain / totalCost) * 1000).round() / 10.0;

    final question = template
        .replaceAll('{C_MAIN}', cMain.toStringAsFixed(0))
        .replaceAll('{C_SELL}', cSell.toStringAsFixed(0))
        .replaceAll('{C_ADM}', cAdm.toStringAsFixed(0));

    return NumericTaskInstance(
      taskId: id,
      lessonId: lessonId,
      title: title,
      questionText: question,
      paramValues: {'C_MAIN': cMain, 'C_SELL': cSell, 'C_ADM': cAdm},
      targets: [
        NumericTaskTarget(
          key: 'main_share',
          label: 'Доля цеха выпечки',
          unit: '%',
          expectedValue: sharePct,
          tolerance: 0.1,
          decimals: 1,
        ),
      ],
      solutionSteps: [
        NumericSolutionStep(
          title: 'Доля расходов основного цеха',
          formulaTex:
              r'd_{осн} = \frac{C_{цех}}{C_{цех} + C_{сбыт} + C_{упр}} \cdot 100\%',
          explanation:
              'd_осн = ${cMain.toStringAsFixed(0)} / (${cMain.toStringAsFixed(0)} + ${cSell.toStringAsFixed(0)} + ${cAdm.toStringAsFixed(0)}) * 100% = ${sharePct.toStringAsFixed(1)}%.',
        ),
      ],
    );
  }
}

// ----------------------------------------------------------------------------
// B06: Урок 2.1 — nt_2_1_renewal
// ----------------------------------------------------------------------------

class _Nt21RenewalTask extends NumericTaskDefinition {
  const _Nt21RenewalTask()
    : super(
        id: 'nt_2_1_renewal',
        lessonId: '2.1',
        title: 'Коэффициент обновления основных средств',
        template:
            'Стоимость основных средств организации на конец года составила {F_END} Br. В течение года введено новое оборудование на сумму {F_NEW} Br. Рассчитайте коэффициент обновления основных средств K_обн в процентах (округлите до одного знака).',
        params: const [
          NumericTaskParam(
            name: 'F_END',
            label: 'Стоимость ОС на конец года',
            unit: 'Br',
            min: 60000,
            max: 120000,
            step: 5000,
            decimals: 0,
          ),
          NumericTaskParam(
            name: 'F_NEW',
            label: 'Введено новых ОС',
            unit: 'Br',
            min: 15000,
            max: 45000,
            step: 5000,
            decimals: 0,
          ),
        ],
        answerFormulaId: 'F060',
      );

  @override
  NumericTaskInstance instantiate(Rng rng) {
    var fEnd = params[0].generateValue(rng);
    var fNew = params[1].generateValue(rng);
    if (fNew > fEnd) {
      final tmp = fNew;
      fNew = fEnd;
      fEnd = tmp;
    }
    return instantiateWithParams({'F_END': fEnd, 'F_NEW': fNew});
  }

  @override
  NumericTaskInstance instantiateWithParams(Map<String, double> values) {
    final fEnd = values['F_END'] ?? 93000.0;
    final fNew = values['F_NEW'] ?? 28000.0;

    final renewalRes = renewalRatio(
      newAssetsCost: Money.fromByn(fNew),
      closingAssetsCost: Money.fromByn(fEnd),
    ).valueOrThrow;
    final renewalPct = (renewalRes * 1000).round() / 10.0;

    final question = template
        .replaceAll('{F_END}', fEnd.toStringAsFixed(0))
        .replaceAll('{F_NEW}', fNew.toStringAsFixed(0));

    return NumericTaskInstance(
      taskId: id,
      lessonId: lessonId,
      title: title,
      questionText: question,
      paramValues: {'F_END': fEnd, 'F_NEW': fNew},
      targets: [
        NumericTaskTarget(
          key: 'k_obn',
          label: 'Коэффициент обновления K_обн',
          unit: '%',
          expectedValue: renewalPct,
          tolerance: 0.1,
          decimals: 1,
        ),
      ],
      solutionSteps: [
        NumericSolutionStep(
          title: 'Коэффициент обновления основных средств',
          formulaTex: r'K_{обн} = \frac{\Phi_{введ}}{\Phi_{кон}} \cdot 100\%',
          explanation:
              'K_обн = ${fNew.toStringAsFixed(0)} / ${fEnd.toStringAsFixed(0)} * 100% = ${renewalPct.toStringAsFixed(1)}%.',
        ),
      ],
    );
  }
}

// ----------------------------------------------------------------------------
// B06: Урок 2.3 — nt_2_3_utilization
// ----------------------------------------------------------------------------

class _Nt23UtilizationTask extends NumericTaskDefinition {
  const _Nt23UtilizationTask()
    : super(
        id: 'nt_2_3_utilization',
        lessonId: '2.3',
        title: 'Интегральное использование оборудования',
        template:
            'Печь отработала {TF} ч из {TREG} ч по режиму, фактическая производительность — {PF} шт./ч при норме {PPL} шт./ч. Рассчитайте интегральный коэффициент использования оборудования K_инт в процентах (округлите до одного знака).',
        params: const [
          NumericTaskParam(
            name: 'TF',
            label: 'Фактическое время',
            unit: 'ч',
            min: 160,
            max: 260,
            step: 10,
            decimals: 0,
          ),
          NumericTaskParam(
            name: 'TREG',
            label: 'Режимный фонд времени',
            unit: 'ч',
            min: 240,
            max: 320,
            step: 10,
            decimals: 0,
          ),
          NumericTaskParam(
            name: 'PF',
            label: 'Фактическая производительность',
            unit: 'шт./ч',
            min: 30,
            max: 55,
            step: 5,
            decimals: 0,
          ),
          NumericTaskParam(
            name: 'PPL',
            label: 'Плановая производительность',
            unit: 'шт./ч',
            min: 50,
            max: 70,
            step: 5,
            decimals: 0,
          ),
        ],
        answerFormulaId: 'F025',
      );

  @override
  NumericTaskInstance instantiate(Rng rng) {
    var tf = params[0].generateValue(rng);
    var treg = params[1].generateValue(rng);
    if (tf > treg) {
      final tmp = tf;
      tf = treg;
      treg = tmp;
    }
    var pf = params[2].generateValue(rng);
    var ppl = params[3].generateValue(rng);
    if (pf > ppl) {
      final tmp = pf;
      pf = ppl;
      ppl = tmp;
    }
    return instantiateWithParams({
      'TF': tf,
      'TREG': treg,
      'PF': pf,
      'PPL': ppl,
    });
  }

  @override
  NumericTaskInstance instantiateWithParams(Map<String, double> values) {
    final tf = values['TF'] ?? 180.0;
    final treg = values['TREG'] ?? 240.0;
    final pf = values['PF'] ?? 40.0;
    final ppl = values['PPL'] ?? 60.0;

    final ke = extensiveEquipmentUtilization(
      actualOperatingHours: tf,
      regimeFundHours: treg,
    ).valueOrThrow;
    final ki = intensiveEquipmentUtilization(
      actualProductivity: pf,
      plannedProductivity: ppl,
    ).valueOrThrow;
    final kint = integralEquipmentUtilization(
      extensiveCoeff: ke,
      intensiveCoeff: ki,
    ).valueOrThrow;
    final kintPct = (kint * 1000).round() / 10.0;

    final question = template
        .replaceAll('{TF}', tf.toStringAsFixed(0))
        .replaceAll('{TREG}', treg.toStringAsFixed(0))
        .replaceAll('{PF}', pf.toStringAsFixed(0))
        .replaceAll('{PPL}', ppl.toStringAsFixed(0));

    return NumericTaskInstance(
      taskId: id,
      lessonId: lessonId,
      title: title,
      questionText: question,
      paramValues: {'TF': tf, 'TREG': treg, 'PF': pf, 'PPL': ppl},
      targets: [
        NumericTaskTarget(
          key: 'k_int',
          label: 'Интегральный коэффициент K_инт',
          unit: '%',
          expectedValue: kintPct,
          tolerance: 0.1,
          decimals: 1,
        ),
      ],
      solutionSteps: [
        NumericSolutionStep(
          title: 'Коэффициенты экстенсивности, интенсивности и интегральный',
          formulaTex:
              r'K_э = \frac{T_ф}{T_{реж}},\quad K_и = \frac{\Pi_ф}{\Pi_{пл}},\quad K_{инт} = K_э \cdot K_и \cdot 100\%',
          explanation:
              'K_э = ${tf.toStringAsFixed(0)} / ${treg.toStringAsFixed(0)} = ${ke.toStringAsFixed(3)}; '
              'K_и = ${pf.toStringAsFixed(0)} / ${ppl.toStringAsFixed(0)} = ${ki.toStringAsFixed(3)}. '
              'K_инт = ${ke.toStringAsFixed(3)} * ${ki.toStringAsFixed(3)} * 100% = ${kintPct.toStringAsFixed(1)}%.',
        ),
      ],
    );
  }
}

// ----------------------------------------------------------------------------
// B06: Урок 4.1 — nt_4_1_turnover
// ----------------------------------------------------------------------------

class _Nt41TurnoverTask extends NumericTaskDefinition {
  const _Nt41TurnoverTask()
    : super(
        id: 'nt_4_1_turnover',
        lessonId: '4.1',
        title: 'Коэффициент текучести кадров',
        template:
            'Среднесписочная численность персонала составляет {NAVG} чел. За год уволилось по собственному желанию {NVOL} чел., за нарушения трудовой дисциплины уволено {NDISC} чел. Рассчитайте коэффициент текучести кадров K_тек в процентах (округлите до одного знака).',
        params: const [
          NumericTaskParam(
            name: 'NAVG',
            label: 'Среднесписочная численность',
            unit: 'чел.',
            min: 8,
            max: 20,
            step: 2,
            decimals: 0,
          ),
          NumericTaskParam(
            name: 'NVOL',
            label: 'Уволено по собственному желанию',
            unit: 'чел.',
            min: 1,
            max: 4,
            step: 1,
            decimals: 0,
          ),
          NumericTaskParam(
            name: 'NDISC',
            label: 'Уволено за нарушения',
            unit: 'чел.',
            min: 0,
            max: 2,
            step: 1,
            decimals: 0,
          ),
        ],
        answerFormulaId: 'F104',
      );

  @override
  NumericTaskInstance instantiate(Rng rng) {
    final navg = params[0].generateValue(rng);
    final nvol = params[1].generateValue(rng);
    final ndisc = params[2].generateValue(rng);
    return instantiateWithParams({'NAVG': navg, 'NVOL': nvol, 'NDISC': ndisc});
  }

  @override
  NumericTaskInstance instantiateWithParams(Map<String, double> values) {
    final navg = (values['NAVG'] ?? 10.0).round();
    final nvol = (values['NVOL'] ?? 2.0).round();
    final ndisc = (values['NDISC'] ?? 0.0).round();

    final churnRes = churnRate(
      voluntaryDismissed: nvol,
      disciplinaryDismissed: ndisc,
      averageHeadcount: navg,
    ).valueOrThrow;
    final churnPct = (churnRes * 10).round() / 10.0;

    final question = template
        .replaceAll('{NAVG}', navg.toString())
        .replaceAll('{NVOL}', nvol.toString())
        .replaceAll('{NDISC}', ndisc.toString());

    return NumericTaskInstance(
      taskId: id,
      lessonId: lessonId,
      title: title,
      questionText: question,
      paramValues: {
        'NAVG': navg.toDouble(),
        'NVOL': nvol.toDouble(),
        'NDISC': ndisc.toDouble(),
      },
      targets: [
        NumericTaskTarget(
          key: 'churn',
          label: 'Текучесть кадров',
          unit: '%',
          expectedValue: churnPct,
          tolerance: 0.1,
          decimals: 1,
        ),
      ],
      solutionSteps: [
        NumericSolutionStep(
          title: 'Коэффициент текучести кадров',
          formulaTex:
              r'K_{тек} = \frac{Ч_{собств} + Ч_{наруш}}{\overline{Ч}} \cdot 100\%',
          explanation:
              'K_тек = ($nvol + $ndisc) / $navg * 100% = ${churnPct.toStringAsFixed(1)}%.',
        ),
      ],
    );
  }
}

// ----------------------------------------------------------------------------
// B07: Урок 11.1 — nt_11_1_downtime
// ----------------------------------------------------------------------------

class _Nt111DowntimeCostTask extends NumericTaskDefinition {
  const _Nt111DowntimeCostTask()
    : super(
        id: 'nt_11_1_downtime',
        lessonId: '11.1',
        title: 'Совокупный ущерб от простоя цеха',
        template:
            'В результате аварии оборудования цех простаивал {DAYS} дн. Суточный маржинальный доход предприятия составляет {MARGIN} Br/день, а стоимость срочного аварийного ремонта — {REPAIR} Br. Рассчитайте совокупный экономический ущерб от аварии в Br.',
        params: const [
          NumericTaskParam(
            name: 'DAYS',
            label: 'Дни простоя',
            unit: 'дней',
            min: 1,
            max: 4,
            step: 1,
            decimals: 0,
          ),
          NumericTaskParam(
            name: 'MARGIN',
            label: 'Дневной маржинальный доход',
            unit: 'Br/день',
            min: 600,
            max: 1000,
            step: 50,
            decimals: 0,
          ),
          NumericTaskParam(
            name: 'REPAIR',
            label: 'Стоимость ремонта',
            unit: 'Br',
            min: 1000,
            max: 2500,
            step: 100,
            decimals: 0,
          ),
        ],
        answerFormulaId: 'F150',
      );

  @override
  NumericTaskInstance instantiate(Rng rng) {
    final days = params[0].generateValue(rng);
    final margin = params[1].generateValue(rng);
    final repair = params[2].generateValue(rng);
    return instantiateWithParams({
      'DAYS': days,
      'MARGIN': margin,
      'REPAIR': repair,
    });
  }

  @override
  NumericTaskInstance instantiateWithParams(Map<String, double> values) {
    final days = (values['DAYS'] ?? 2.0).round();
    final margin = values['MARGIN'] ?? 842.0;
    final repair = values['REPAIR'] ?? 1800.0;

    final totalLoss = days * margin + repair;

    final question = template
        .replaceAll('{DAYS}', days.toString())
        .replaceAll('{MARGIN}', margin.toStringAsFixed(0))
        .replaceAll('{REPAIR}', repair.toStringAsFixed(0));

    return NumericTaskInstance(
      taskId: id,
      lessonId: lessonId,
      title: title,
      questionText: question,
      paramValues: {
        'DAYS': days.toDouble(),
        'MARGIN': margin,
        'REPAIR': repair,
      },
      targets: [
        NumericTaskTarget(
          key: 'total_loss',
          label: 'Совокупный ущерб от простоя',
          unit: 'Br',
          expectedValue: totalLoss,
          tolerance: 0.1,
          decimals: 2,
        ),
      ],
      solutionSteps: [
        NumericSolutionStep(
          title: 'Формула совокупного ущерба от простоя',
          formulaTex:
              r'L_{прост} = t_{прост} \cdot \text{МД}_{день} + З_{авар}',
          explanation:
              'L_прост = $days * ${margin.toStringAsFixed(0)} + ${repair.toStringAsFixed(0)} = ${totalLoss.toStringAsFixed(2)} Br.',
        ),
      ],
    );
  }
}

// ----------------------------------------------------------------------------
// B07: Урок 11.2 — nt_11_2_runway
// ----------------------------------------------------------------------------

class _Nt112RunwayTask extends NumericTaskDefinition {
  const _Nt112RunwayTask()
    : super(
        id: 'nt_11_2_runway',
        lessonId: '11.2',
        title: 'Запас денежного хода (Runway)',
        template:
            'Остаток денег на расчётном счёте составляет {CASH} Br, доступный лимит овердрафта — {OVERDRAFT} Br. В условиях спада среднедневной чистый отток денежных средств равен {OUTFLOW} Br/день. Рассчитайте запас денежного хода предприятия в днях (округлите до одного знака).',
        params: const [
          NumericTaskParam(
            name: 'CASH',
            label: 'Деньги на счёте',
            unit: 'Br',
            min: 2000,
            max: 8000,
            step: 500,
            decimals: 0,
          ),
          NumericTaskParam(
            name: 'OVERDRAFT',
            label: 'Доступный овердрафт',
            unit: 'Br',
            min: 1000,
            max: 5000,
            step: 500,
            decimals: 0,
          ),
          NumericTaskParam(
            name: 'OUTFLOW',
            label: 'Среднедневной чистый отток',
            unit: 'Br/день',
            min: 200,
            max: 600,
            step: 20,
            decimals: 0,
          ),
        ],
        answerFormulaId: 'F213',
      );

  @override
  NumericTaskInstance instantiate(Rng rng) {
    final cash = params[0].generateValue(rng);
    final overdraft = params[1].generateValue(rng);
    final outflow = params[2].generateValue(rng);
    return instantiateWithParams({
      'CASH': cash,
      'OVERDRAFT': overdraft,
      'OUTFLOW': outflow,
    });
  }

  @override
  NumericTaskInstance instantiateWithParams(Map<String, double> values) {
    final cash = values['CASH'] ?? 3000.0;
    final overdraft = values['OVERDRAFT'] ?? 2000.0;
    final outflow = values['OUTFLOW'] ?? 250.0;

    final runwayRes = runwayDays(
      availableCash: Money.fromByn(cash + overdraft),
      averageDailyNetCashOutflow: Money.fromByn(outflow),
    ).valueOrThrow;
    final runwayRounded = (runwayRes * 10).round() / 10.0;

    final question = template
        .replaceAll('{CASH}', cash.toStringAsFixed(0))
        .replaceAll('{OVERDRAFT}', overdraft.toStringAsFixed(0))
        .replaceAll('{OUTFLOW}', outflow.toStringAsFixed(0));

    return NumericTaskInstance(
      taskId: id,
      lessonId: lessonId,
      title: title,
      questionText: question,
      paramValues: {'CASH': cash, 'OVERDRAFT': overdraft, 'OUTFLOW': outflow},
      targets: [
        NumericTaskTarget(
          key: 'runway_days',
          label: 'Запас денежного хода',
          unit: 'дней',
          expectedValue: runwayRounded,
          tolerance: 0.1,
          decimals: 1,
        ),
      ],
      solutionSteps: [
        NumericSolutionStep(
          title: 'Формула денежного запаса прочности',
          formulaTex:
              r'\text{Runway} = \frac{\text{Деньги} + \text{Овердрафт}}{\text{Среднедневной отток}}',
          explanation:
              'Runway = (${cash.toStringAsFixed(0)} + ${overdraft.toStringAsFixed(0)}) / ${outflow.toStringAsFixed(0)} = ${runwayRounded.toStringAsFixed(1)} дн.',
        ),
      ],
    );
  }
}

// ----------------------------------------------------------------------------
// B07: Урок 12.1 — nt_12_1_index
// ----------------------------------------------------------------------------

class _Nt121IndexTask extends NumericTaskDefinition {
  const _Nt121IndexTask()
    : super(
        id: 'nt_12_1_index',
        lessonId: '12.1',
        title: 'Темп прироста выручки',
        template:
            'Выручка пекарни в базовом месяце составила {Y0} Br, а в отчётном месяце — {Y1} Br. Рассчитайте темп прироста выручки T_пр в процентах (округлите до одного знака).',
        params: const [
          NumericTaskParam(
            name: 'Y0',
            label: 'Выручка базовая',
            unit: 'Br',
            min: 30000,
            max: 40000,
            step: 500,
            decimals: 0,
          ),
          NumericTaskParam(
            name: 'Y1',
            label: 'Выручка отчётная',
            unit: 'Br',
            min: 32000,
            max: 46000,
            step: 500,
            decimals: 0,
          ),
        ],
        answerFormulaId: 'F218',
      );

  @override
  NumericTaskInstance instantiate(Rng rng) {
    final y0 = params[0].generateValue(rng);
    final y1 = params[1].generateValue(rng);
    return instantiateWithParams({'Y0': y0, 'Y1': y1});
  }

  @override
  NumericTaskInstance instantiateWithParams(Map<String, double> values) {
    final y0 = values['Y0'] ?? 35000.0;
    final y1 = values['Y1'] ?? 37100.0;

    final rateRes = increaseRate(
      current: Money.fromByn(y1),
      base: Money.fromByn(y0),
    ).valueOrThrow;
    final rateRounded = (rateRes * 10).round() / 10.0;

    final question = template
        .replaceAll('{Y0}', y0.toStringAsFixed(0))
        .replaceAll('{Y1}', y1.toStringAsFixed(0));

    return NumericTaskInstance(
      taskId: id,
      lessonId: lessonId,
      title: title,
      questionText: question,
      paramValues: {'Y0': y0, 'Y1': y1},
      targets: [
        NumericTaskTarget(
          key: 'increase_rate',
          label: 'Темп прироста выручки',
          unit: '%',
          expectedValue: rateRounded,
          tolerance: 0.1,
          decimals: 1,
        ),
      ],
      solutionSteps: [
        NumericSolutionStep(
          title: 'Формула темпа прироста',
          formulaTex: r'T_{пр} = \frac{Y_1 - Y_0}{Y_0} \cdot 100\%',
          explanation:
              'T_пр = (${y1.toStringAsFixed(0)} - ${y0.toStringAsFixed(0)}) / ${y0.toStringAsFixed(0)} * 100% = ${rateRounded.toStringAsFixed(1)}%.',
        ),
      ],
    );
  }
}

// ----------------------------------------------------------------------------
// B07: Урок 12.2 — nt_12_2_factor_profit
// ----------------------------------------------------------------------------

class _Nt122FactorProfitTask extends NumericTaskDefinition {
  const _Nt122FactorProfitTask()
    : super(
        id: 'nt_12_2_factor_profit',
        lessonId: '12.2',
        title: 'Влияние цены на выручку (цепные подстановки)',
        template:
            'В базовом периоде продано {Q0} изделий по цене {P0} Br. В отчётном периоде продано {Q1} изделий по цене {P1} Br. Рассчитайте изменение выручки исключительно за счёт изменения цены (ΔВ_P) методом цепных подстановок в Br.',
        params: const [
          NumericTaskParam(
            name: 'Q0',
            label: 'Объём базовый',
            unit: 'шт.',
            min: 200,
            max: 400,
            step: 10,
            decimals: 0,
          ),
          NumericTaskParam(
            name: 'Q1',
            label: 'Объём отчётный',
            unit: 'шт.',
            min: 180,
            max: 380,
            step: 10,
            decimals: 0,
          ),
          NumericTaskParam(
            name: 'P0',
            label: 'Цена базовая',
            unit: 'Br',
            min: 1.80,
            max: 2.20,
            step: 0.10,
            decimals: 2,
          ),
          NumericTaskParam(
            name: 'P1',
            label: 'Цена отчётная',
            unit: 'Br',
            min: 2.00,
            max: 2.60,
            step: 0.10,
            decimals: 2,
          ),
        ],
        answerFormulaId: 'F195',
      );

  @override
  NumericTaskInstance instantiate(Rng rng) {
    final q0 = params[0].generateValue(rng);
    final q1 = params[1].generateValue(rng);
    final p0 = params[2].generateValue(rng);
    final p1 = params[3].generateValue(rng);
    return instantiateWithParams({'Q0': q0, 'Q1': q1, 'P0': p0, 'P1': p1});
  }

  @override
  NumericTaskInstance instantiateWithParams(Map<String, double> values) {
    final q0 = (values['Q0'] ?? 280.0).round();
    final q1 = (values['Q1'] ?? 270.0).round();
    final p0 = values['P0'] ?? 1.90;
    final p1 = values['P1'] ?? 2.00;

    final priceEffect = q1 * (p1 - p0);
    final priceEffectRounded = (priceEffect * 100).round() / 100.0;

    final question = template
        .replaceAll('{Q0}', q0.toString())
        .replaceAll('{Q1}', q1.toString())
        .replaceAll('{P0}', p0.toStringAsFixed(2))
        .replaceAll('{P1}', p1.toStringAsFixed(2));

    return NumericTaskInstance(
      taskId: id,
      lessonId: lessonId,
      title: title,
      questionText: question,
      paramValues: {
        'Q0': q0.toDouble(),
        'Q1': q1.toDouble(),
        'P0': p0,
        'P1': p1,
      },
      targets: [
        NumericTaskTarget(
          key: 'price_effect',
          label: 'Влияние фактора цены ΔВ_P',
          unit: 'Br',
          expectedValue: priceEffectRounded,
          tolerance: 0.05,
          decimals: 2,
        ),
      ],
      solutionSteps: [
        NumericSolutionStep(
          title: 'Влияние цены методом цепных подстановок',
          formulaTex: r'\Delta В_P = Q_1 \cdot (P_1 - P_0)',
          explanation:
              'ΔВ_P = $q1 * (${p1.toStringAsFixed(2)} - ${p0.toStringAsFixed(2)}) = ${priceEffectRounded.toStringAsFixed(2)} Br.',
        ),
      ],
    );
  }
}

// ----------------------------------------------------------------------------
// B07: Урок 12.3 — nt_12_3_sensitivity
// ----------------------------------------------------------------------------

class _Nt123SensitivityTask extends NumericTaskDefinition {
  const _Nt123SensitivityTask()
    : super(
        id: 'nt_12_3_sensitivity',
        lessonId: '12.3',
        title: 'Коэффициент чувствительности прибыли',
        template:
            'При базовой прибыли предприятия {P0} Br снижение цены на {DELTA_PRICE}% привело к падению прибыли на {DELTA_PROFIT} Br. Рассчитайте коэффициент чувствительности прибыли к цене S_P (округлите до одного знака).',
        params: const [
          NumericTaskParam(
            name: 'P0',
            label: 'Базовая прибыль',
            unit: 'Br',
            min: 3000,
            max: 5000,
            step: 200,
            decimals: 0,
          ),
          NumericTaskParam(
            name: 'DELTA_PRICE',
            label: 'Снижение цены',
            unit: '%',
            min: 5,
            max: 15,
            step: 1,
            decimals: 0,
          ),
          NumericTaskParam(
            name: 'DELTA_PROFIT',
            label: 'Падение прибыли',
            unit: 'Br',
            min: 1500,
            max: 3500,
            step: 100,
            decimals: 0,
          ),
        ],
        answerFormulaId: 'F156',
      );

  @override
  NumericTaskInstance instantiate(Rng rng) {
    final p0 = params[0].generateValue(rng);
    final dp = params[1].generateValue(rng);
    final dprof = params[2].generateValue(rng);
    return instantiateWithParams({
      'P0': p0,
      'DELTA_PRICE': dp,
      'DELTA_PROFIT': dprof,
    });
  }

  @override
  NumericTaskInstance instantiateWithParams(Map<String, double> values) {
    final p0 = values['P0'] ?? 3687.0;
    final dp = values['DELTA_PRICE'] ?? 10.0;
    final dprof = values['DELTA_PROFIT'] ?? 3654.0;

    final profitPct = (dprof / p0) * 100.0;
    final sensitivity = profitPct / dp;
    final sensitivityRounded = (sensitivity * 10).round() / 10.0;

    final question = template
        .replaceAll('{P0}', p0.toStringAsFixed(0))
        .replaceAll('{DELTA_PRICE}', dp.toStringAsFixed(0))
        .replaceAll('{DELTA_PROFIT}', dprof.toStringAsFixed(0));

    return NumericTaskInstance(
      taskId: id,
      lessonId: lessonId,
      title: title,
      questionText: question,
      paramValues: {'P0': p0, 'DELTA_PRICE': dp, 'DELTA_PROFIT': dprof},
      targets: [
        NumericTaskTarget(
          key: 'sensitivity',
          label: 'Чувствительность S_P',
          unit: 'коэфф.',
          expectedValue: sensitivityRounded,
          tolerance: 0.1,
          decimals: 1,
        ),
      ],
      solutionSteps: [
        NumericSolutionStep(
          title: 'Коэффициент эластичности (чувствительности) прибыли',
          formulaTex: r'S_P = \frac{\Delta П / П_0}{\Delta P / P_0}',
          explanation:
              'Относительное падение прибыли = ${dprof.toStringAsFixed(0)} / ${p0.toStringAsFixed(0)} * 100% = ${profitPct.toStringAsFixed(1)}%. '
              'S_P = ${profitPct.toStringAsFixed(1)}% / ${dp.toStringAsFixed(0)}% = ${sensitivityRounded.toStringAsFixed(1)}.',
        ),
      ],
    );
  }
}

// ============================================================================
// Канонические тесты MVP (L01..L09)
// ============================================================================

final List<QuizDefinition> kAllMvpQuizzes = [
  // --------------------------------------------------------------------------
  // L01
  // --------------------------------------------------------------------------
  const QuizDefinition(
    id: 'qz_L01',
    lessonId: 'L01',
    title: 'Тест: Себестоимость продукции',
    choiceQuestions: [
      ChoiceQuestion(
        id: 'q_L01_1',
        question:
            'Как меняется себестоимость единицы при росте выпуска, если постоянные затраты неизменны?',
        options: [
          'снижается',
          'растёт',
          'не меняется',
          'сначала растёт, потом падает',
        ],
        correctIndex: 0,
        explanation:
            'Постоянные затраты распределяются на большее число изделий.',
      ),
      ChoiceQuestion(
        id: 'q_L01_2',
        question: 'Какие затраты пекарни переменные?',
        options: [
          'сырьё и упаковка',
          'аренда помещения',
          'оклад технолога',
          'амортизация печи',
        ],
        correctIndex: 0,
        explanation:
            'Сырьё и упаковка зависят от объёма выпечки, остальные статьи фиксированы.',
      ),
      ChoiceQuestion(
        id: 'q_L01_3',
        question:
            'Пекарня закупила 500 кг муки на 575 Br. На сколько выросла себестоимость продукции в день закупки?',
        options: ['на 0 Br', 'на 575 Br', 'на 632,50 Br', 'на 57,50 Br'],
        correctIndex: 0,
        explanation:
            'Закупка увеличивает запасы; в себестоимость мука попадёт при списании в производство.',
      ),
    ],
    numericTasks: [_L01UnitCostTask()],
  ),

  // --------------------------------------------------------------------------
  // L02
  // --------------------------------------------------------------------------
  const QuizDefinition(
    id: 'qz_L02',
    lessonId: 'L02',
    title: 'Тест: Точка безубыточности',
    choiceQuestions: [
      ChoiceQuestion(
        id: 'q_L02_1',
        question: 'Что покрывает маржинальный доход?',
        options: [
          'постоянные затраты и прибыль',
          'только переменные затраты',
          'налоги',
          'амортизацию и НДС',
        ],
        correctIndex: 0,
        explanation:
            'Маржинальный доход (выручка минус переменные затраты) сначала покрывает постоянные затраты, а остаток формирует прибыль.',
      ),
      ChoiceQuestion(
        id: 'q_L02_2',
        question:
            'Цена 3 Br, переменные затраты 3 Br на единицу. Точка безубыточности:',
        options: [
          'не существует',
          '0 шт.',
          'равна постоянным затратам',
          '1 шт.',
        ],
        correctIndex: 0,
        explanation:
            'Маржинальный доход на единицу равен нулю (P − v = 0), поэтому покрыть постоянные затраты невозможно.',
      ),
      ChoiceQuestion(
        id: 'q_L02_3',
        question:
            'Операционный рычаг 7. Выручка выросла на 2%. Прибыль от реализации:',
        options: [
          'вырастет примерно на 14%',
          'вырастет на 2%',
          'вырастет на 7%',
          'не изменится',
        ],
        correctIndex: 0,
        explanation:
            'Операционный рычаг показывает процент изменения прибыли при изменении выручки на 1%: 7 × 2% = 14%.',
      ),
    ],
    numericTasks: [_L02BreakEvenRevTask(), _L02BreakEvenUnitsTask()],
  ),

  // --------------------------------------------------------------------------
  // L03
  // --------------------------------------------------------------------------
  const QuizDefinition(
    id: 'qz_L03',
    lessonId: 'L03',
    title: 'Тест: Ценообразование и спрос',
    choiceQuestions: [
      ChoiceQuestion(
        id: 'q_L03_1',
        question: 'Эластичность спроса −0,5. Цена выросла на 10%. Выручка:',
        options: ['вырастет', 'упадёт', 'не изменится', 'станет нулевой'],
        correctIndex: 0,
        explanation:
            'Спрос упадёт примерно на 5%, цена выросла на 10% — эффект роста цены перевесит падение спроса.',
      ),
      ChoiceQuestion(
        id: 'q_L03_2',
        question: 'Себестоимость 2 Br, цена без НДС 2,50 Br. Наценка:',
        options: ['25%', '20%', '50%', '2,5%'],
        correctIndex: 0,
        explanation:
            'Наценка = (Цена − Себестоимость) / Себестоимость = (2,50 − 2,00) / 2,00 = 25%.',
      ),
      ChoiceQuestion(
        id: 'q_L03_3',
        question:
            'Почему оптимальная цена по маржинальному доходу выше, чем по выручке?',
        options: [
          'потерянная продажа экономит переменные затраты',
          'из-за НДС',
          'из-за амортизации',
          'так не бывает',
        ],
        correctIndex: 0,
        explanation:
            'Потерянная продажа экономит переменные затраты, снижая общие издержки.',
      ),
    ],
    numericTasks: [_L03ArcElasticityTask(), _L03CostPriceTask()],
  ),

  // --------------------------------------------------------------------------
  // L04
  // --------------------------------------------------------------------------
  const QuizDefinition(
    id: 'qz_L04',
    lessonId: 'L04',
    title: 'Тест: Основные средства и амортизация',
    choiceQuestions: [
      ChoiceQuestion(
        id: 'q_L04_1',
        question: 'Как амортизация влияет на деньги на счёте?',
        options: [
          'никак: деньги ушли при покупке',
          'уменьшает каждый месяц',
          'увеличивает',
          'уменьшает раз в год',
        ],
        correctIndex: 0,
        explanation:
            'Амортизация — это неденежный бухгалтерский расход, распределяющий капитальные затраты.',
      ),
      ChoiceQuestion(
        id: 'q_L04_2',
        question:
            'Сумма амортизации за весь срок при линейном способе и способе суммы чисел лет:',
        options: [
          'одинакова',
          'больше при линейном',
          'больше при нелинейном',
          'зависит от выручки',
        ],
        correctIndex: 0,
        explanation:
            'В обоих способах списывается ровно амортизируемая стоимость за весь срок.',
      ),
      ChoiceQuestion(
        id: 'q_L04_3',
        question: 'Фондоотдача выросла. Это значит:',
        options: [
          'на 1 Br основных средств приходится больше выпуска',
          'оборудование подорожало',
          'износ вырос',
          'фондоёмкость выросла',
        ],
        correctIndex: 0,
        explanation:
            'На 1 Br основных средств теперь приходится больший выпуск продукции.',
      ),
    ],
    numericTasks: [_L04SydTask(), _L04FoTask()],
  ),

  // --------------------------------------------------------------------------
  // L05
  // --------------------------------------------------------------------------
  const QuizDefinition(
    id: 'qz_L05',
    lessonId: 'L05',
    title: 'Тест: Оборотные средства и запасы',
    choiceQuestions: [
      ChoiceQuestion(
        id: 'q_L05_1',
        question:
            'Длительность оборота сократилась при той же выручке. Что произошло с потребностью в оборотных средствах?',
        options: [
          'уменьшилась',
          'выросла',
          'не изменилась',
          'стала равна выручке',
        ],
        correctIndex: 0,
        explanation:
            'При ускорении оборачиваемости для того же объёма продаж требуется меньший объём связанных средств.',
      ),
      ChoiceQuestion(
        id: 'q_L05_2',
        question:
            'Сколько дней в году принимается в учебных задачах на оборачиваемость?',
        options: ['360', '365', '366', '300'],
        correctIndex: 0,
        explanation:
            'В академических задачах финансовый год традиционно принимается равным 360 дням.',
      ),
      ChoiceQuestion(
        id: 'q_L05_3',
        question: 'Зачем нужен страховой запас?',
        options: [
          'на случай задержки или срыва поставки',
          'чтобы снизить себестоимость',
          'для уплаты НДС',
          'он не нужен',
        ],
        correctIndex: 0,
        explanation:
            'Страховой запас компенсирует сбои и задержки в поставках сырья.',
      ),
    ],
    numericTasks: [_L05NormTask(), _L05TurnoverTask()],
  ),

  // --------------------------------------------------------------------------
  // L06
  // --------------------------------------------------------------------------
  const QuizDefinition(
    id: 'qz_L06',
    lessonId: 'L06',
    title: 'Тест: Персонал и фонд оплаты труда',
    choiceQuestions: [
      ChoiceQuestion(
        id: 'q_L06_1',
        question: 'Кто платит взносы в ФСЗН 34%?',
        options: [
          'наниматель за свой счёт',
          'работник из зарплаты',
          'поровну',
          'бюджет',
        ],
        correctIndex: 0,
        explanation:
            'Взносы в ФСЗН 34% и Белгосстрах 0,6% уплачивает наниматель за счёт собственных средств сверх оклада.',
      ),
      ChoiceQuestion(
        id: 'q_L06_2',
        question: 'По расчёту нужно 5,2 работника. Сколько нанять?',
        options: ['6', '5', '5,2', '4'],
        correctIndex: 0,
        explanation:
            'Работники — целые неделимые единицы, расчётная численность всегда округляется вверх (ceil).',
      ),
      ChoiceQuestion(
        id: 'q_L06_3',
        question: 'Выработка выросла на 25%. Как изменилась трудоёмкость?',
        options: [
          'снизилась на 20%',
          'снизилась на 25%',
          'выросла на 25%',
          'не изменилась',
        ],
        correctIndex: 0,
        explanation:
            'Трудоёмкость обратно пропорциональна выработке: 1 / 1,25 = 0,8 (снижение на 20%).',
      ),
    ],
    numericTasks: [_L06NetPayTask(), _L06HeadcountTask()],
  ),

  // --------------------------------------------------------------------------
  // L07
  // --------------------------------------------------------------------------
  const QuizDefinition(
    id: 'qz_L07',
    lessonId: 'L07',
    title: 'Тест: Прибыль и рентабельность',
    choiceQuestions: [
      ChoiceQuestion(
        id: 'q_L07_1',
        question: 'Что из перечисленного не уменьшает прибыль от реализации?',
        options: [
          'проценты по кредиту',
          'аренда магазина',
          'зарплата продавцов',
          'себестоимость',
        ],
        correctIndex: 0,
        explanation:
            'Проценты по кредиту вычитаются после прибыли от реализации (относятся к финансовым расходам).',
      ),
      ChoiceQuestion(
        id: 'q_L07_2',
        question:
            'Пекарня погасила 675 Br основного долга. Как изменилась прибыль?',
        options: [
          'никак',
          'уменьшилась на 675 Br',
          'увеличилась на 675 Br',
          'уменьшилась на 135 Br',
        ],
        correctIndex: 0,
        explanation:
            'Погашение основного долга — это отток денежных средств (ДДС), но не расход в ОПиУ.',
      ),
      ChoiceQuestion(
        id: 'q_L07_3',
        question:
            'Прибыль до налогообложения −500 Br. Налог на прибыль при ставке 20%:',
        options: ['0 Br', '−100 Br', '100 Br', '500 Br'],
        correctIndex: 0,
        explanation: 'При налоговом убытке налог на прибыль равен нулю.',
      ),
    ],
    numericTasks: [_L07ProfitTask()],
  ),

  // --------------------------------------------------------------------------
  // L08
  // --------------------------------------------------------------------------
  const QuizDefinition(
    id: 'qz_L08',
    lessonId: 'L08',
    title: 'Тест: Ликвидность и кассовый разрыв',
    choiceQuestions: [
      ChoiceQuestion(
        id: 'q_L08_1',
        question:
            'Остаток денег на конец месяца положительный. Значит ли это, что кассового разрыва не было?',
        options: [
          'нет, разрыв мог быть в любой день месяца',
          'да, всегда',
          'да, если прибыль положительная',
          'только при отсрочке',
        ],
        correctIndex: 0,
        explanation:
            'Кассовый разрыв мог возникнуть внутри месяца перед крупной выплатой, даже если к концу месяца остаток выровнялся.',
      ),
      ChoiceQuestion(
        id: 'q_L08_2',
        question:
            'Что из перечисленного уменьшает деньги, но не уменьшает прибыль?',
        options: [
          'погашение основного долга по кредиту',
          'проценты по кредиту',
          'зарплата',
          'аренда',
        ],
        correctIndex: 0,
        explanation:
            'Погашение тела кредита снижает остаток на счёте, но не является расходом в отчёте о прибылях и убытках.',
      ),
      ChoiceQuestion(
        id: 'q_L08_3',
        question:
            'Оборотные активы 20 000 Br, запасы 2 000 Br, краткосрочные обязательства 10 000 Br. Коэффициент быстрой ликвидности:',
        options: ['1,8', '2,0', '0,2', '1,0'],
        correctIndex: 0,
        explanation: 'Кбл = (20 000 − 2 000) / 10 000 = 18 000 / 10 000 = 1,8.',
      ),
    ],
    numericTasks: [_L08CashGapTask()],
  ),

  // --------------------------------------------------------------------------
  // L09
  // --------------------------------------------------------------------------
  const QuizDefinition(
    id: 'qz_L09',
    lessonId: 'L09',
    title: 'Тест: Инвестиции и оценка проектов',
    choiceQuestions: [
      ChoiceQuestion(
        id: 'q_L09_1',
        question: 'NPV проекта отрицательный. Это значит:',
        options: [
          'проект не обеспечивает требуемую доходность',
          'проект убыточен каждый год',
          'вложения не вернутся никогда',
          'ставка равна нулю',
        ],
        correctIndex: 0,
        explanation:
            'Отрицательный NPV означает, что доходность проекта ниже альтернативной ставки дисконтирования.',
      ),
      ChoiceQuestion(
        id: 'q_L09_2',
        question: 'Ставка дисконтирования выросла. NPV проекта:',
        options: [
          'уменьшится',
          'увеличится',
          'не изменится',
          'станет равен I0',
        ],
        correctIndex: 0,
        explanation:
            'Чем выше ставка дисконтирования, тем сильнее обесцениваются будущие денежные поступления.',
      ),
      ChoiceQuestion(
        id: 'q_L09_3',
        question: 'Почему дисконтированная окупаемость дольше простой?',
        options: [
          'будущие поступления уменьшаются при приведении к сегодняшнему дню',
          'из-за НДС',
          'из-за амортизации',
          'она всегда короче',
        ],
        correctIndex: 0,
        explanation:
            'Дисконтирование уменьшает текущую стоимость будущих денежных потоков, поэтому возврат инвестиций длится дольше.',
      ),
    ],
    numericTasks: [_L09NpvTask(), _L09PaybackTask()],
  ),
];

// ============================================================================
// Тесты Stage 2 (уроки разделов 5, 6, 7, 8, 9, 10, 11)
// ============================================================================

final List<QuizDefinition> kStage2Quizzes = [
  // --------------------------------------------------------------------------
  // B02: Раздел 5 Производство
  // --------------------------------------------------------------------------

  // 10. Урок 5.1: Производственная программа и порча (quiz_5_1)
  const QuizDefinition(
    id: 'quiz_5_1',
    lessonId: '5.1',
    title: 'Тест 5.1: Производственная программа и порча',
    choiceQuestions: [
      ChoiceQuestion(
        id: 'q_5_1_1',
        question:
            'По какой стоимости в бухгалтерском учёте списывается непроданная выпечка?',
        options: [
          'по прямым переменным затратам (себестоимости v)',
          'по розничной цене продажи с НДС',
          'по цене продажи без НДС',
          'по нулевой стоимости',
        ],
        correctIndex: 0,
        explanation:
            'Непроданная выпечка списывается в конце дня в расходы по прямой себестоимости (Дт 90.Порча Кт 43).',
      ),
      ChoiceQuestion(
        id: 'q_5_1_2',
        question:
            'Для батона с маржой 1,32 Br и прямыми затратами 0,59 Br что дороже для прибыли?',
        options: [
          '10 шт. дефицита (упущенная маржа 13,20 Br)',
          '10 шт. списания в порчу (потери 5,90 Br)',
          'они обходятся одинаково',
          'дефицит не влияет на прибыль',
        ],
        correctIndex: 0,
        explanation:
            'Упущенная маржа 10 * 1,32 = 13,20 Br, а потери от списания 10 * 0,59 = 5,90 Br — дефицит дороже более чем в 2 раза!',
      ),
      ChoiceQuestion(
        id: 'q_5_1_3',
        question:
            'Какой проводкой оформляется списание непроданной выпечки в конце дня?',
        options: [
          'Дт 90.Порча (списания) Кт 43',
          'Дт 43 Кт 10',
          'Дт 99 Кт 51',
          'Дт 60 Кт 51',
        ],
        correctIndex: 0,
        explanation:
            'Списание порчи готовой продукции отражается по дебету счёта 90 и кредиту счёта 43.',
      ),
      ChoiceQuestion(
        id: 'q_5_1_4',
        question:
            'Почему при дневном спросе 620 шт. план 650 шт. даёт списание порчи около 4,6%?',
        options: [
          'непроданные 30 шт. списываются: 30 / 650 ≈ 4,6%',
          'из-за ставки НДС 10%',
          'из-за эквайринга',
          'это погрешность модели',
        ],
        correctIndex: 0,
        explanation:
            'Спрос меньше плана на 30 шт., поэтому все 30 шт. списываются: 30 / 650 ≈ 4,62% от выпуска.',
      ),
    ],
    numericTasks: [_Nt51SpoilageTask()],
  ),

  // 11. Урок 5.2: Мощность и узкие места (quiz_5_2)
  const QuizDefinition(
    id: 'quiz_5_2',
    lessonId: '5.2',
    title: 'Тест 5.2: Мощность и узкие места',
    choiceQuestions: [
      ChoiceQuestion(
        id: 'q_5_2_1',
        question: 'Что такое узкое место (bottleneck) в производстве?',
        options: [
          'ресурс с наименьшей пропускной способностью относительно спроса',
          'самое дорогое оборудование',
          'рабочее место с самой высокой зарплатой',
          'склад готовой продукции',
        ],
        correctIndex: 0,
        explanation:
            'Узкое место — это элемент системы, ограничивающий совокупный выпуск предприятия.',
      ),
      ChoiceQuestion(
        id: 'q_5_2_2',
        question:
            'Какой критерий максимизирует прибыль при выборе ассортимента в условиях нехватки ресурса?',
        options: [
          'максимальный маржинальный доход на 1 единицу узкого ресурса',
          'максимальная розничная цена изделия',
          'минимальные переменные затраты',
          'максимальный объём в штуках',
        ],
        correctIndex: 0,
        explanation:
            'При дефиците ресурса прибыль максимальна, когда в первую очередь производятся изделия с наибольшим МД на единицу узкого ресурса.',
      ),
      ChoiceQuestion(
        id: 'q_5_2_3',
        question:
            'Пекари загружены на 79%, а печь на 68%. Какое звено является узким местом?',
        options: [
          'пекари (труд)',
          'печь (оборудование)',
          'склад сырья',
          'магазин',
        ],
        correctIndex: 0,
        explanation:
            'Труд пекарей загружен на 79% и первым достигнет предела 100% при расширении выпуска.',
      ),
      ChoiceQuestion(
        id: 'q_5_2_4',
        question:
            'Круассан имеет маржу 2,52 Br и требует 3 мин пекаря, а батон имеет маржу 1,32 Br и требует 1,2 мин. Что выгоднее печь при дефиците пекарей?',
        options: [
          'батон (1,10 Br/мин против 0,84 Br/мин)',
          'круассан (маржа на штуку выше)',
          'одинаково',
          'ничего не печь',
        ],
        correctIndex: 0,
        explanation:
            '1 минута труда пекаря на батоне приносит 1,32 / 1,2 = 1,10 Br, а на круассане 2,52 / 3,0 = 0,84 Br — батон выгоднее на 31%!',
      ),
    ],
    numericTasks: [_Nt52BottleneckTask()],
  ),

  // 12. Урок 5.3: Материальные ресурсы и нормы расхода (quiz_5_3)
  const QuizDefinition(
    id: 'quiz_5_3',
    lessonId: '5.3',
    title: 'Тест 5.3: Материальные ресурсы и нормы расхода',
    choiceQuestions: [
      ChoiceQuestion(
        id: 'q_5_3_1',
        question: 'Что показывает материалоотдача (МО)?',
        options: [
          'сколько рублей выручки получено на 1 рубль материальных затрат',
          'долю сырья в выручке',
          'процент отходов',
          'срок оборачиваемости сырья',
        ],
        correctIndex: 0,
        explanation:
            'Материалоотдача МО = Выручка / Материальные затраты: отдача на 1 рубль затраченного сырья.',
      ),
      ChoiceQuestion(
        id: 'q_5_3_2',
        question: 'Как связаны материалоотдача (МО) и материалоёмкость (МЕ)?',
        options: [
          'МЕ = 1 / МО (обратно пропорциональны)',
          'МЕ = МО * 100',
          'МЕ = МО - 1',
          'они никак не связаны',
        ],
        correctIndex: 0,
        explanation:
            'Материалоёмкость МЕ = МЗ / В является величиной, обратной материалоотдаче МО = В / МЗ.',
      ),
      ChoiceQuestion(
        id: 'q_5_3_3',
        question:
            'Коэффициент использования материала K_им равен 0,92. Чему равна доля технологических отходов?',
        options: ['8% (0,08)', '92%', '10%', '0%'],
        correctIndex: 0,
        explanation: 'Доля отходов равна 1 - K_им = 1 - 0,92 = 0,08 (8%).',
      ),
      ChoiceQuestion(
        id: 'q_5_3_4',
        question:
            'Почему при скачке цены масла сильнее всего страдает маржа круассана?',
        options: [
          'в круассане доля масла составляет 68% всех прямых затрат',
          'круассан выпекается дольше',
          'на масло выше ставка НДС',
          'круассан дешевле',
        ],
        correctIndex: 0,
        explanation:
            'В круассане 25 г масла (0,45 Br из 0,66 Br себестоимости), поэтому скачок цены масла бьёт по нему сильнее всего.',
      ),
    ],
    numericTasks: [_Nt53MaterialIntensityTask()],
  ),

  // --------------------------------------------------------------------------
  // B03: Раздел 3 Оборотные средства и закупки
  // --------------------------------------------------------------------------

  // 13. Урок 3.1: Состав и кругооборот оборотных средств (quiz_3_1)
  const QuizDefinition(
    id: 'quiz_3_1',
    lessonId: '3.1',
    title: 'Тест 3.1: Состав и кругооборот оборотных средств',
    choiceQuestions: [
      ChoiceQuestion(
        id: 'q_3_1_1',
        question:
            'Что из перечисленного относится к оборотным производственным фондам (сфере производства)?',
        options: [
          'мука и сахар на складе (счёт 10)',
          'печь и тестомес (счёт 01)',
          'деньги на расчётном счёте (счёт 51)',
          'выпеченные круассаны на витрине (счёт 43)',
        ],
        correctIndex: 0,
        explanation:
            'Мука и сахар на счёте 10 — это производственные запасы сырья в сфере производства.',
      ),
      ChoiceQuestion(
        id: 'q_3_1_2',
        question:
            'К какой группе оборотных средств относятся денежные средства на расчётном счёте?',
        options: [
          'ненормируемые фонды обращения',
          'нормируемые оборотные производственные фонды',
          'основные средства предприятия',
          'нематериальные активы',
        ],
        correctIndex: 0,
        explanation:
            'Денежные средства и дебиторская задолженность относятся к ненормируемым фондам обращения.',
      ),
      ChoiceQuestion(
        id: 'q_3_1_3',
        question:
            'Что означает отрицательный финансовый цикл (CCC = -4 дня) для розничной пекарни?',
        options: [
          'пекарня получает деньги от покупателей раньше, чем наступает срок оплаты поставщикам',
          'пекарня работает в убыток',
          'у пекарни неизбежен кассовый разрыв',
          'поставщики требуют 100% предоплату за всё сырьё',
        ],
        correctIndex: 0,
        explanation:
            'Отрицательный CCC означает, что выручка от покупателей поступает раньше, чем заканчивается отсрочка поставщиков.',
      ),
      ChoiceQuestion(
        id: 'q_3_1_4',
        question:
            'Какова правильная последовательность стадий кругооборота оборотных средств?',
        options: [
          'Д → Т → П → Т′ → Д′',
          'П → Д → Т → Т′ → Д',
          'Т → Д → П → Д′ → Т′',
          'Д → П → Т → Т′ → Д′',
        ],
        correctIndex: 0,
        explanation:
            'Кругооборот ОбС: Деньги (51) → Товар/сырьё (10) → Производство (20/43) → Реализация (57/62) → Деньги с прибылью (51).',
      ),
    ],
    numericTasks: [_Nt31CccTask()],
  ),

  // 14. Урок 3.3: Управление закупками: ROP, EOQ и отсрочки (quiz_3_3)
  const QuizDefinition(
    id: 'quiz_3_3',
    lessonId: '3.3',
    title: 'Тест 3.3: Управление закупками: ROP, EOQ и отсрочки',
    choiceQuestions: [
      ChoiceQuestion(
        id: 'q_3_3_1',
        question:
            'Что произойдёт, если заказывать сырьё только тогда, когда остаток на складе упадёт до нуля?',
        options: [
          'пекарня остановится на время доставки (1–3 дня), терпя убытки по постоянным затратам',
          'поставщик доставит сырьё мгновенно без задержки',
          'себестоимость продукции автоматически снизится',
          'это оптимальная стратегия без недостатков',
        ],
        correctIndex: 0,
        explanation:
            'Срок доставки сырья составляет 1–3 дня; если не заказывать заранее, производство встанет.',
      ),
      ChoiceQuestion(
        id: 'q_3_3_2',
        question:
            'Почему при проверке точки заказа (ROP) необходимо учитывать товар в пути?',
        options: [
          'чтобы не заказать двойную партию, пока предыдущая машина ещё едет',
          'чтобы списать входной НДС на счёт 18',
          'товар в пути учитывать не требуется',
          'для начисления амортизации',
        ],
        correctIndex: 0,
        explanation:
            'Если не учитывать заказ в пути, система сформирует лишний заказ, заморозив свободные деньги.',
      ),
      ChoiceQuestion(
        id: 'q_3_3_3',
        question:
            'Какой ингредиент в симуляторе пекарни поставляется строго на условиях 100% предоплаты?',
        options: [
          'масло сливочное',
          'мука пшеничная',
          'сахар',
          'упаковка для выпечки',
        ],
        correctIndex: 0,
        explanation:
            'Поставщик масла требует 100% предоплату (деньги списываются с р/с в день заказа).',
      ),
      ChoiceQuestion(
        id: 'q_3_3_4',
        question:
            'Какую отсрочку платежа предоставляют поставщики муки, сахара и упаковки?',
        options: ['14 дней', '30 дней', '1 день', 'предоплата'],
        correctIndex: 0,
        explanation:
            'Поставщики муки, сахара и упаковки дают коммерческий кредит на 14 дней.',
      ),
      ChoiceQuestion(
        id: 'q_3_3_5',
        question:
            'Какой метод списания сырья в производство используется в симуляторе пекарни?',
        options: [
          'средневзвешенная себестоимость (Weighted Average)',
          'LIFO (последний пришёл — первый ушёл)',
          'FIFO (первый пришёл — первый ушёл)',
          'списание по максимальной цене',
        ],
        correctIndex: 0,
        explanation:
            'Списание сырья в производство ведётся по средневзвешенной стоимости остатка.',
      ),
    ],
    numericTasks: [_Nt33RopTask(), _Nt33EoqTask()],
  ),

  // --------------------------------------------------------------------------
  // B04: Разделы 6-7 Затраты и ценообразование
  // --------------------------------------------------------------------------

  // 15. Урок 6.1: Классификация затрат и директ-костинг (quiz_6_1)
  const QuizDefinition(
    id: 'quiz_6_1',
    lessonId: '6.1',
    title: 'Тест 6.1: Классификация затрат и директ-костинг',
    choiceQuestions: [
      ChoiceQuestion(
        id: 'q_6_1_1',
        question:
            'К какой группе затрат относятся мука и сахар при выпечке хлеба?',
        options: [
          'прямые переменные затраты',
          'косвенные постоянные затраты',
          'непроизводственные расходы',
          'постоянные прямые затраты',
        ],
        correctIndex: 0,
        explanation:
            'Мука и сахар напрямую включаются в себестоимость конкретного изделия по рецептуре и растут пропорционально выпуску.',
      ),
      ChoiceQuestion(
        id: 'q_6_1_2',
        question:
            'В чём ключевое отличие директ-костинга от полной себестоимости?',
        options: [
          'в директ-костинге постоянные затраты не распределяются на штуку, а списываются на финрезультат целиком',
          'в директ-костинге не учитываются затраты на сырьё',
          'директ-костинг запрещён для коммерческих предприятий',
          'они дают одинаковую себестоимость штуки',
        ],
        correctIndex: 0,
        explanation:
            'Директ-костинг списывает на изделие только переменные затраты, относя постоянные на период.',
      ),
      ChoiceQuestion(
        id: 'q_6_1_3',
        question:
            'Сила операционного рычага DOL равна 6,94. Что произойдёт с прибылью при падении выручки на 10%?',
        options: [
          'прибыль сократится на 69,4%',
          'прибыль упадёт ровно на 10%',
          'прибыль вырастет на 6,94%',
          'прибыль никак не изменится',
        ],
        correctIndex: 0,
        explanation: 'Изменение прибыли = ΔВ% * DOL = -10% * 6,94 = -69,4%.',
      ),
      ChoiceQuestion(
        id: 'q_6_1_4',
        question:
            'Выгодно ли пекарне принять дополнительный спецзаказ по цене ниже полной себестоимости при наличии свободной мощности?',
        options: [
          'да, если цена выше прямых переменных затрат v — заказ принесёт дополнительный маржинальный доход',
          'нет, любая продажа ниже полной себестоимости всегда несёт убыток',
          'только если заказ оплатят наличными деньгами в кассу',
          'выгода зависит исключительно от курса валют',
        ],
        correctIndex: 0,
        explanation:
            'При свободной мощности постоянные расходы уже покрыты базовым выпуском. Если P > v, заказ увеличивает прибыль.',
      ),
    ],
    numericTasks: [_Nt61DolTask()],
  ),

  // 16. Урок 6.3: Калькуляция и факторы снижения себестоимости (quiz_6_3)
  const QuizDefinition(
    id: 'quiz_6_3',
    lessonId: '6.3',
    title: 'Тест 6.3: Калькуляция и факторы снижения себестоимости',
    choiceQuestions: [
      ChoiceQuestion(
        id: 'q_6_3_1',
        question: 'Что такое калькуляция себестоимости?',
        options: [
          'расчёт затрат на производство единицы конкретного изделия по статьям расходов',
          'план продаж на следующий календарный год',
          'бухгалтерский баланс предприятия',
          'налоговая декларация по налогу на прибыль',
        ],
        correctIndex: 0,
        explanation:
            'Калькуляция — это постатейный расчёт затрат на единицу конкретного вида продукции.',
      ),
      ChoiceQuestion(
        id: 'q_6_3_2',
        question:
            'Затраты на 1 рубль товарной продукции З_1р равны 0,899 Br. Что это означает?',
        options: [
          'на каждый рубль выручки предприятие тратит 89,9 коп., получая 10,1 коп. прибыли',
          'производство является убыточным',
          'торговая наценка на хлеб составляет 89,9%',
          'сумма налога на добавленную стоимость равна 10,1 коп.',
        ],
        correctIndex: 0,
        explanation:
            'З_1р = С_полн / В = 0,899 Br: из каждого рубля выручки 89,9 коп. уходит на покрытие затрат, а 10,1 коп. остаётся в прибыль.',
      ),
      ChoiceQuestion(
        id: 'q_6_3_3',
        question:
            'Что произойдёт с себестоимостью, если зарплата пекарей вырастет на 10%, а выработка на одного работника не изменится?',
        options: [
          'себестоимость вырастет пропорционально удельному весу оплаты труда в затратах',
          'себестоимость автоматически снизится',
          'себестоимость не изменится, так как оклады фиксированы',
          'себестоимость вырастет ровно на 10%',
        ],
        correctIndex: 0,
        explanation:
            'Без роста производительности труда рост зарплаты удорожает себестоимость: ΔC = (1 - 1,10 / 1,00) * d_зп * 100% = -10% * d_зп.',
      ),
      ChoiceQuestion(
        id: 'q_6_3_4',
        question:
            'Какая статья расходов в пекарне имеет наибольший удельный вес в структуре себестоимости?',
        options: [
          'оплата труда со страховыми взносами (~47%) и сырьё (~32%)',
          'канцелярские принадлежности и связь',
          'амортизация хлебных лопаток и форм',
          'банковские комиссии за ведение счёта',
        ],
        correctIndex: 0,
        explanation:
            'Труд (46,7%) и сырьё (32%) суммарно составляют почти 80% всех расходов пекарни.',
      ),
    ],
    numericTasks: [_Nt63CostReductionTask()],
  ),

  // 17. Урок 7.1: Методы ценообразования, НДС и маржа (quiz_7_1)
  const QuizDefinition(
    id: 'quiz_7_1',
    lessonId: '7.1',
    title: 'Тест 7.1: Методы ценообразования, НДС и маржа',
    choiceQuestions: [
      ChoiceQuestion(
        id: 'q_7_1_1',
        question: 'В чём ключевое отличие торговой наценки от маржинальности?',
        options: [
          'наценка считается к себестоимости, а маржинальность — к цене продажи без НДС',
          'наценка всегда строго меньше 100%',
          'наценка и маржинальность — это синонимы',
          'маржинальность рассчитывается с учётом НДС на полке',
        ],
        correctIndex: 0,
        explanation:
            'Наценка = (P - v) / v * 100%, а маржа = (P - v) / P * 100%. Наценка может быть любой, маржа всегда < 100%.',
      ),
      ChoiceQuestion(
        id: 'q_7_1_2',
        question:
            'Какая ставка НДС применяется к хлебобулочным изделиям в Республике Беларусь в 2026 году?',
        options: [
          'льготная ставка 10% (Приложение 26 к НК РБ)',
          'базовая ставка 20%',
          'ставка 0%',
          'ставка 25%',
        ],
        correctIndex: 0,
        explanation:
            'Хлеб и хлебобулочные изделия облагаются по льготной ставке НДС 10%.',
      ),
      ChoiceQuestion(
        id: 'q_7_1_3',
        question:
            'Как правильно выделить сумму НДС 10% из розничной цены на ценнике 2,20 Br?',
        options: [
          '2,20 * 10 / 110 = 0,20 Br',
          '2,20 * 0,10 = 0,22 Br',
          '2,20 / 10 = 0,22 Br',
          '2,20 * 1,10 = 2,42 Br',
        ],
        correctIndex: 0,
        explanation:
            'Выделение НДС из цены с налогом ведётся по расчётной ставке r / (100 + r): 2,20 * 10 / 110 = 0,20 Br.',
      ),
      ChoiceQuestion(
        id: 'q_7_1_4',
        question:
            'Почему для батона (эластичность спроса E = -0,8) ценовая война со снижением цен на 15% невыгодна?',
        options: [
          'спрос неэластичен: рост продаж на 12% не компенсирует падение цены, и совокупная прибыль упадёт',
          'законодательство РБ запрещает снижать цены на хлеб',
          'покупатели перестанут доверять качеству дешёвого батона',
          'мощность печи не выдержит дополнительного выпуска',
        ],
        correctIndex: 0,
        explanation:
            'При |E| < 1 снижение цены уменьшает выручку и маржинальный доход: пекарня продаст чуть больше, но заработает меньше.',
      ),
    ],
    numericTasks: [_Nt71VatMarkupTask()],
  ),

  // --------------------------------------------------------------------------
  // B05: Разделы 8-10 Налоги, баланс и кредиты
  // --------------------------------------------------------------------------

  // 18. Урок 8.3: Налоги организации в РБ 2026 (quiz_8_3)
  const QuizDefinition(
    id: 'quiz_8_3',
    lessonId: '8.3',
    title: 'Тест 8.3: Налоги организации в РБ (2026)',
    choiceQuestions: [
      ChoiceQuestion(
        id: 'q_8_3_1',
        question:
            'Какая ставка НДС действует на хлебобулочные изделия в Республике Беларусь?',
        options: [
          'льготная ставка 10% (Приложение 26 к НК РБ)',
          'базовая ставка 20%',
          'ставка 0%',
          'ставка 25%',
        ],
        correctIndex: 0,
        explanation:
            'Хлеб и хлебобулочные изделия облагаются по льготной ставке НДС 10%.',
      ),
      ChoiceQuestion(
        id: 'q_8_3_2',
        question:
            'На каком бухгалтерском счёте накапливается входящий НДС к налоговому вычету?',
        options: [
          'счёт 18 «Налог на добавленную стоимость по приобретённым товарам»',
          'счёт 68 «Расчёты по налогам и сборам»',
          'счёт 90 «Доходы и расходы по текущей деятельности»',
          'счёт 10 «Материалы»',
        ],
        correctIndex: 0,
        explanation:
            'Входящий НДС от поставщиков учитывается на счёте 18 до момента принятия к вычету.',
      ),
      ChoiceQuestion(
        id: 'q_8_3_3',
        question:
            'Какого числа наступает единый срок уплаты НДС и налога на прибыль за истёкший квартал?',
        options: [
          '22-го числа месяца, следующего за кварталом',
          '1-го числа месяца, следующего за кварталом',
          '15-го числа каждого месяца',
          'в последний день календарного года',
        ],
        correctIndex: 0,
        explanation:
            'Единый налоговый срок уплаты НДС и налога на прибыль в РБ — 22-е число месяца после квартала.',
      ),
      ChoiceQuestion(
        id: 'q_8_3_4',
        question:
            'Каков размер пени за каждый день просрочки уплаты налогов в бюджет РБ?',
        options: [
          '1/360 ставки рефинансирования Национального банка РБ',
          '1% от суммы недоимки в день',
          'фиксированные 10 Br в день',
          'пеня начисляется только со второго месяца',
        ],
        correctIndex: 0,
        explanation:
            'Пеня рассчитывается как 1/360 ставки рефинансирования НБ РБ за каждый календарный день просрочки.',
      ),
    ],
    numericTasks: [_Nt83VatPayableTask()],
  ),

  // 19. Урок 9.2: Устойчивость, баланс, ДДС и двойная запись (quiz_9_2)
  const QuizDefinition(
    id: 'quiz_9_2',
    lessonId: '9.2',
    title: 'Тест 9.2: Устойчивость, баланс, ДДС и двойная запись',
    choiceQuestions: [
      ChoiceQuestion(
        id: 'q_9_2_1',
        question: 'Какое равенство выражает основное балансовое уравнение?',
        options: [
          'Активы = Собственный капитал + Обязательства',
          'Выручка = Прибыль + Затраты',
          'Активы = Денежные средства + Дебиторка',
          'Обязательства = Собственный капитал - Прибыль',
        ],
        correctIndex: 0,
        explanation:
            'Основное балансовое уравнение: Активы = Собственный капитал + Обязательства (Активы = Пассивы).',
      ),
      ChoiceQuestion(
        id: 'q_9_2_2',
        question:
            'Почему начисленная амортизация прибавляется к чистой прибыли при расчёте денежного потока?',
        options: [
          'амортизация является неденежным расходом: она уменьшает прибыль в ОПиУ, но деньги не уходят из бизнеса',
          'амортизация — это реальный приток денег от покупателей',
          'это субсидия от банка на покупку оборудования',
          'для целей налоговой оптимизации',
        ],
        correctIndex: 0,
        explanation:
            'Амортизация уменьшает бухгалтерскую прибыль, но не сопровождается оттоком денег, поэтому возвращается в ДДС.',
      ),
      ChoiceQuestion(
        id: 'q_9_2_3',
        question:
            'Является ли погашение тела банковского кредита расходом, уменьшающим прибыль в отчёте ОПиУ?',
        options: [
          'нет, это уменьшение заёмного обязательства (Дт 67 Кт 51), а не расход',
          'да, вся сумма аннуитета уменьшает прибыль',
          'да, но только при аннуитетной схеме',
          'расходом признаётся только половина суммы',
        ],
        correctIndex: 0,
        explanation:
            'Погашение основного долга уменьшает задолженность в балансе. Расходом являются только начисленные проценты.',
      ),
      ChoiceQuestion(
        id: 'q_9_2_4',
        question:
            'Какое значение коэффициента автономии K_авт считается безопасным для предприятия?',
        options: [
          'не менее 0,50 (не менее 50% активов сформировано собственным капиталом)',
          'строго менее 0,20',
          'строго равно 0',
          'не менее 1,50',
        ],
        correctIndex: 0,
        explanation:
            'Норматив коэффициента автономии: не менее 0,50 (финансовая независимость от кредиторов).',
      ),
    ],
    numericTasks: [_Nt92AutonomyTask()],
  ),

  // 20. Урок 10.2: Кредиты, аннуитет, овердрафт и лизинг (quiz_10_2)
  const QuizDefinition(
    id: 'quiz_10_2',
    lessonId: '10.2',
    title: 'Тест 10.2: Кредиты, аннуитет, овердрафт и лизинг',
    choiceQuestions: [
      ChoiceQuestion(
        id: 'q_10_2_1',
        question:
            'Что происходит со структурой аннуитетного платежа по мере погашения кредита?',
        options: [
          'доля процентов уменьшается, а доля погашения основного долга растёт',
          'доля процентов растёт каждый месяц',
          'структура платежа строго постоянна',
          'сумма платежа увеличивается с каждым месяцем',
        ],
        correctIndex: 0,
        explanation:
            'Аннуитетный платёж фиксирован, но остаток долга снижается, поэтому проценты падают, а погашение тела растёт.',
      ),
      ChoiceQuestion(
        id: 'q_10_2_2',
        question:
            'Для каких целей целесообразно использовать банковский овердрафт?',
        options: [
          'для закрытия краткосрочных кассовых разрывов на 2–5 дней',
          'для долгосрочной покупки печи или тестомеса',
          'для выплаты годовых дивидендов учредителям',
          'как постоянный неиссякаемый источник финансирования',
        ],
        correctIndex: 0,
        explanation:
            'Овердрафт дорог (16% годовых с ежедневным начислением) и предназначен только для коротких кассовых разрывов.',
      ),
      ChoiceQuestion(
        id: 'q_10_2_3',
        question:
            'В каком случае привлечение заёмного капитала (кредита) экономически оправдано?',
        options: [
          'когда рентабельность активов ROA превышает процентную ставку по кредиту',
          'когда процентная ставка по кредиту выше доходности бизнеса',
          'привлечение кредитов оправдано всегда',
          'заёмный капитал никогда не приносит выгоды',
        ],
        correctIndex: 0,
        explanation:
            'Правило финансового рычага: если ROA > ставки кредита, разница увеличивает рентабельность собственного капитала.',
      ),
      ChoiceQuestion(
        id: 'q_10_2_4',
        question:
            'Какова базовая ставка рефинансирования Национального банка РБ в 2026 году?',
        options: [
          '9,25% годовых',
          '18,0% годовых',
          '5,0% годовых',
          '25,0% годовых',
        ],
        correctIndex: 0,
        explanation:
            'Базовая ставка рефинансирования НБ РБ в симуляторе составляет 9,25% годовых.',
      ),
    ],
    numericTasks: [_Nt102AnnuityTask()],
  ),

  // --------------------------------------------------------------------------
  // B06: Разделы 1, 2, 4 Основы организации, ОС/ТО и персонал
  // --------------------------------------------------------------------------

  // 21. Урок 1.1: Организация, цели, внешняя среда и SWOT/PEST (quiz_1_1)
  const QuizDefinition(
    id: 'quiz_1_1',
    lessonId: '1.1',
    title: 'Тест 1.1: Организация, цели, внешняя среда и SWOT/PEST',
    choiceQuestions: [
      ChoiceQuestion(
        id: 'q_1_1_1',
        question:
            'Какова главная цель создания коммерческой организации по законодательству Республики Беларусь?',
        options: [
          'извлечение прибыли (ст. 46 ГК РБ)',
          'производство продукции ради самого процесса',
          'обеспечение максимальной занятости учредителей',
          'уплата налогов в бюджет',
        ],
        correctIndex: 0,
        explanation:
            'Основная цель любой коммерческой организации — систематическое извлечение прибыли.',
      ),
      ChoiceQuestion(
        id: 'q_1_1_2',
        question:
            'К какому элементу SWOT-анализа относится ужесточение регулирования цен или приход конкурента?',
        options: [
          'Threats (внешние угрозы)',
          'Weaknesses (внутренние слабости)',
          'Strengths (сильные стороны)',
          'Opportunities (внутренние возможности)',
        ],
        correctIndex: 0,
        explanation:
            'Внешние неблагоприятные факторы рынка относятся к угрозам (Threats). S и W — только внутренняя среда.',
      ),
      ChoiceQuestion(
        id: 'q_1_1_3',
        question:
            'Что из перечисленного относится к внутренней среде предприятия?',
        options: [
          'квалификация пекарей и техническое состояние оборудования',
          'ставка рефинансирования Национального банка РБ',
          'уровень инфляции в стране',
          'ставки налогов и сборов',
        ],
        correctIndex: 0,
        explanation:
            'Внутренняя среда — это факторы, находящиеся под прямым контролем руководства предприятия.',
      ),
    ],
    numericTasks: [_Nt11SwotTask()],
  ),

  // 22. Урок 1.2: ОПФ и регистрация в РБ 2026 (quiz_1_2)
  const QuizDefinition(
    id: 'quiz_1_2',
    lessonId: '1.2',
    title: 'Тест 1.2: Организационно-правовые формы в РБ',
    choiceQuestions: [
      ChoiceQuestion(
        id: 'q_1_2_1',
        question:
            'Чем принципиально отличается ответственность участника ООО от индивидуального предпринимателя?',
        options: [
          'участник ООО отвечает в пределах своего вклада в уставный фонд, а ИП — всем личным имуществом',
          'участник ООО отвечает личной квартирой и автомобилем',
          'индивидуальный предприниматель не несёт никакой имущественной ответственности',
          'между ООО и ИП нет никаких различий по ответственности',
        ],
        correctIndex: 0,
        explanation:
            'Участники ООО не отвечают личным имуществом по долгам общества, тогда как ИП отвечает всем личным имуществом.',
      ),
      ChoiceQuestion(
        id: 'q_1_2_2',
        question:
            'Каков минимальный размер уставного фонда для ООО в Республике Беларусь в 2026 году?',
        options: [
          'минимальный размер законом не ограничен и определяется учредителями',
          'не менее 400 базовых величин (18 000 Br)',
          'не менее 10 000 Br',
          'не менее 100 базовых величин (4 500 Br)',
        ],
        correctIndex: 0,
        explanation:
            'В Республике Беларусь минимальный размер уставного фонда для ООО законодательно не ограничен.',
      ),
      ChoiceQuestion(
        id: 'q_1_2_3',
        question:
            'На каком бухгалтерском счёте учитывается уставный капитал организации?',
        options: [
          'счёт 80 «Уставный капитал»',
          'счёт 51 «Расчётные счета»',
          'счёт 01 «Основные средства»',
          'счёт 99 «Прибыли и убытки»',
        ],
        correctIndex: 0,
        explanation:
            'Уставный капитал фиксируется в пассиве баланса на счёте 80 «Уставный капитал».',
      ),
    ],
    numericTasks: [_Nt12EquityTask()],
  ),

  // 23. Урок 1.3: Ресурсы и производственная структура (quiz_1_3)
  const QuizDefinition(
    id: 'quiz_1_3',
    lessonId: '1.3',
    title: 'Тест 1.3: Ресурсы и производственная структура',
    choiceQuestions: [
      ChoiceQuestion(
        id: 'q_1_3_1',
        question:
            'Какое подразделение пекарни относится к основному производству?',
        options: [
          'цех выпечки (участки замеса теста, расстойки и выпечки)',
          'торговый зал с кассой и витринами',
          'склад упаковочных материалов',
          'кабинет управляющего',
        ],
        correctIndex: 0,
        explanation:
            'Основное производство (счёт 20) непосредственно осуществляет выпуск готовой продукции.',
      ),
      ChoiceQuestion(
        id: 'q_1_3_2',
        question:
            'Почему в пекарне остаток незавершённого производства (НЗП на счёте 20) на конец дня равен нулю?',
        options: [
          'производственный цикл длится менее 4 часов, и к концу смены вся выпечка готова',
          'готовая продукция списывается в убыток',
          'наличие остатков НЗП запрещено законодательством РБ',
          'пекарня работает круглосуточно без закрытия смен',
        ],
        correctIndex: 0,
        explanation:
            'Технологический цикл выпечки укладывается в рамки одной смены, поэтому переходящего НЗП нет.',
      ),
      ChoiceQuestion(
        id: 'q_1_3_3',
        question:
            'На какой бухгалтерский счёт списываются затраты торгового зала (зарплата продавцов, эквайринг, пакеты)?',
        options: [
          'счёт 44 «Расходы на реализацию»',
          'счёт 20 «Основное производство»',
          'счёт 26 «Общехозяйственные затраты»',
          'счёт 01 «Основные средства»',
        ],
        correctIndex: 0,
        explanation:
            'Все расходы, связанные со сбытом и продажей в торговом зале, учитываются на счёте 44.',
      ),
    ],
    numericTasks: [_Nt13DepartmentCostTask()],
  ),

  // 24. Урок 2.1: Состав, оценка и движение основных средств (quiz_2_1)
  const QuizDefinition(
    id: 'quiz_2_1',
    lessonId: '2.1',
    title: 'Тест 2.1: Состав, оценка и движение основных средств',
    choiceQuestions: [
      ChoiceQuestion(
        id: 'q_2_1_1',
        question:
            'Какое оборудование пекарни составляет её активную часть основных средств?',
        options: [
          'печь, тестомес, расстоечный шкаф и холодильная витрина',
          'хлебные стеллажи и упаковочные столы',
          'стулья и стол в кабинете управляющего',
          'вывеска на фасаде здания',
        ],
        correctIndex: 0,
        explanation:
            'Активная часть ОС непосредственно участвует в превращении сырья в готовую продукцию.',
      ),
      ChoiceQuestion(
        id: 'q_2_1_2',
        question:
            'К какой форме воспроизводства основных средств относится реконструкция?',
        options: [
          'к полному воспроизводству (обновлению)',
          'к частичному текущему ремонту',
          'к моральному износу второй формы',
          'к ликвидации объекта',
        ],
        correctIndex: 0,
        explanation:
            'Реконструкция предприятия относится к полному воспроизводству (обновлению) основных средств.',
      ),
      ChoiceQuestion(
        id: 'q_2_1_3',
        question:
            'Как рассчитывается остаточная стоимость основных средств, отражаемая в балансе?',
        options: [
          'Первоначальная стоимость минус Накопленная амортизация',
          'Первоначальная стоимость плюс Затраты на ремонт',
          'Рыночная цена срочной ликвидации',
          'Ежемесячная амортизация, умноженная на 12',
        ],
        correctIndex: 0,
        explanation:
            'Остаточная стоимость равна первоначальной за вычетом накопленного износа (Ф_ост = Ф_перв - Σ АО).',
      ),
      ChoiceQuestion(
        id: 'q_2_1_4',
        question:
            'Что показывает коэффициент обновления основных средств K_обн?',
        options: [
          'долю вновь введённых ОС в общей стоимости ОС на конец периода',
          'долю выбывшего оборудования за период',
          'процент физического износа парка оборудования',
          'долю активной части в структуре основных средств',
        ],
        correctIndex: 0,
        explanation:
            'K_обн = Ф_введ / Ф_кон: отношение стоимости введённых ОС к стоимости ОС на конец периода.',
      ),
    ],
    numericTasks: [_Nt21RenewalTask()],
  ),

  // 25. Урок 2.3: Эффективность ОС и экономика планового ТО (quiz_2_3)
  const QuizDefinition(
    id: 'quiz_2_3',
    lessonId: '2.3',
    title: 'Тест 2.3: Эффективность ОС и экономика планового ТО',
    choiceQuestions: [
      ChoiceQuestion(
        id: 'q_2_3_1',
        question:
            'Что отражает коэффициент экстенсивного использования оборудования K_э?',
        options: [
          'использование оборудования по времени (T_факт / T_режим)',
          'степень загрузки оборудования по мощности',
          'долю бракованной продукции',
          'соотношение стоимости ремонта и покупки',
        ],
        correctIndex: 0,
        explanation:
            'Экстенсивное использование показывает долю полезного рабочего времени от режимного фонда.',
      ),
      ChoiceQuestion(
        id: 'q_2_3_2',
        question:
            'Как рассчитывается коэффициент интегрального использования оборудования K_инт?',
        options: [
          'K_инт = K_э × K_и (произведение коэффициентов экстенсивности и интенсивности)',
          'K_инт = (K_э + K_и) / 2',
          'K_инт = K_э - K_и',
          'K_инт = K_и / K_э',
        ],
        correctIndex: 0,
        explanation:
            'Интегральный коэффициент K_инт = K_э × K_и учитывает загрузку как по времени, так и по мощности.',
      ),
      ChoiceQuestion(
        id: 'q_2_3_3',
        question:
            'Почему отключение регулярного ТО за 200 Br/мес является убыточным решением?',
        options: [
          'риск аварии печи влечёт ремонт на 1 800 Br и потерю маржи 842 Br за каждый день простоя',
          'отключение ТО мгновенно блокирует расчётный счёт предприятия',
          'поставщики муки прекращают отгрузки при отсутствии договора ТО',
          'законодательство запрещает выпекать хлеб без ежедневного техосмотра',
        ],
        correctIndex: 0,
        explanation:
            'Одна авария печи наносит ущерб 3 484 Br, что превышает затраты на плановое ТО за 17 месяцев.',
      ),
      ChoiceQuestion(
        id: 'q_2_3_4',
        question:
            'Какое технологическое звено является узким местом мощности в пекарне «Успех»?',
        options: [
          'печь (максимум 660 ед./день)',
          'тестомес (2 000 кг/день)',
          'торговая витрина',
          'склад муки',
        ],
        correctIndex: 0,
        explanation:
            'Печь ограничена 660 изделиями в день и определяет максимальный суточный выпуск.',
      ),
    ],
    numericTasks: [_Nt23UtilizationTask()],
  ),

  // 26. Урок 4.1: Персонал, структура, движение кадров и текучесть (quiz_4_1)
  const QuizDefinition(
    id: 'quiz_4_1',
    lessonId: '4.1',
    title: 'Тест 4.1: Персонал, движение кадров и текучесть',
    choiceQuestions: [
      ChoiceQuestion(
        id: 'q_4_1_1',
        question:
            'Сколько пекарей фактически выходит на работу в смену (дневная явочная численность) при штате 4 пекаря и графике 2/2?',
        options: [
          '2 пекаря (по 11 часов = 1 320 минут)',
          '4 пекаря',
          '1 пекарь',
          '3 пекаря',
        ],
        correctIndex: 0,
        explanation:
            'При графике 2/2 в смене работают 2 пекаря из 4 списочных (дневной фонд 1 320 минут).',
      ),
      ChoiceQuestion(
        id: 'q_4_1_2',
        question:
            'Какие увольнения учитываются при расчёте коэффициента текучести кадров K_тек?',
        options: [
          'увольнения по собственному желанию и за нарушения трудовой дисциплины',
          'увольнения в связи с выходом на пенсию и призывом в армию',
          'сокращение штата по инициативе нанимателя',
          'все увольнения без исключения',
        ],
        correctIndex: 0,
        explanation:
            'Текучесть учитывает излишний неорганизованный оборот: увольнения по собственному желанию и за прогулы/нарушения.',
      ),
      ChoiceQuestion(
        id: 'q_4_1_3',
        question:
            'Какой коэффициент начислений нанимателя (ФСЗН 34% + Белгосстрах 0,6%) необходимо применять к окладу при оценке затрат на работника в РБ?',
        options: [
          '1,346 (полные затраты = Оклад × 1,346)',
          '1,130 (только подоходный налог)',
          '1,000 (только оклад)',
          '1,500',
        ],
        correctIndex: 0,
        explanation:
            'Наниматель платит 34% взносов в ФСЗН и 0,6% в Белгосстрах: 1 + 0,34 + 0,006 = 1,346.',
      ),
      ChoiceQuestion(
        id: 'q_4_1_4',
        question:
            'В каком случае наём 5-го пекаря с окладом 1 500 Br экономически оправдан?',
        options: [
          'когда прирост выпуска даёт более 2 019 Br/мес маржи и есть резерв мощности печи',
          'когда текущие пекари загружены лишь на 70%',
          'при любом росте выручки',
          'для снижения нагрузки без роста выпуска',
        ],
        correctIndex: 0,
        explanation:
            'Полная стоимость работника — 2 019 Br/мес; наём окупается, только если прирост маржи выше этих затрат.',
      ),
    ],
    numericTasks: [_Nt41TurnoverTask()],
  ),

  // 27. Урок 11.1: Предпринимательские риски и цена простоя (quiz_11_1)
  const QuizDefinition(
    id: 'quiz_11_1',
    lessonId: '11.1',
    title: 'Тест 11.1: Предпринимательские риски и цена простоя',
    choiceQuestions: [
      ChoiceQuestion(
        id: 'q_11_1_1',
        question:
            'К какой группе рисков предприятия относится внезапная поломка ротационной печи?',
        options: [
          'производственно-технологические риски',
          'коммерческие (рыночные) риски',
          'финансовые риски',
          'налоговые и регуляторные риски',
        ],
        correctIndex: 0,
        explanation:
            'Аварии и отказы оборудования относятся к производственно-технологическим рискам предприятия.',
      ),
      ChoiceQuestion(
        id: 'q_11_1_2',
        question:
            'Чему равен совокупный экономический ущерб предприятия от одного дня вынужденного простоя производства?',
        options: [
          'потере дневного маржинального дохода (постоянные расходы + упущенная прибыль) плюс стоимость ремонта',
          'исключительно стоимости запасных частей для ремонта',
          'нулю, если в день простоя пекарям не начислялась сдельная оплата',
          'только стоимости списанного в брак сырья',
        ],
        correctIndex: 0,
        explanation:
            'Простой цеха влечёт потерю всего маржинального дохода дня (~842 Br) плюс прямые затраты на аварийный ремонт.',
      ),
      ChoiceQuestion(
        id: 'q_11_1_3',
        question:
            'Какой метод управления рисками реализуется при поддержании неснижаемого денежного остатка на счёте (подушки ликвидности)?',
        options: [
          'принятие риска и резервирование (самострахование)',
          'передача риска третьим лицам (страхование)',
          'полное избегание риска',
          'снижение вероятности наступления неблагоприятного события',
        ],
        correctIndex: 0,
        explanation:
            'Формирование резервных денежных фондов на расчётном счёте — классический пример самострахования (резервирования).',
      ),
      ChoiceQuestion(
        id: 'q_11_1_4',
        question:
            'Как рассчитывается математическое ожидание ущерба от риска R_ожид?',
        options: [
          'R_ожид = p × L (вероятность события × сумма ущерба при его наступлении)',
          'R_ожид = L / p',
          'R_ожид = (p + L) / 2',
          'R_ожид = L - p',
        ],
        correctIndex: 0,
        explanation:
            'Математическое ожидание ущерба равно произведению вероятности неблагоприятного события на величину возможных потерь.',
      ),
    ],
    numericTasks: [_Nt111DowntimeCostTask()],
  ),

  // 28. Урок 11.2: Неплатёжеспособность и антикризисные меры (quiz_11_2)
  const QuizDefinition(
    id: 'quiz_11_2',
    lessonId: '11.2',
    title: 'Тест 11.2: Неплатёжеспособность и антикризисные меры',
    choiceQuestions: [
      ChoiceQuestion(
        id: 'q_11_2_1',
        question:
            'Какую процедуру по Закону РБ № 227-З применяют для финансового оздоровления организации при наличии потенциала восстановления?',
        options: [
          'санацию',
          'ликвидационное производство',
          'национализацию имущества',
          'принудительное банкротство без права ведения деятельности',
        ],
        correctIndex: 0,
        explanation:
            'Санация направлена на восстановление платёжеспособности должника и продолжение хозяйственной деятельности.',
      ),
      ChoiceQuestion(
        id: 'q_11_2_2',
        question:
            'При каком значении запаса денежного хода (Runway) предприятие входит в зону финансовой тревоги в симуляторе?',
        options: [
          'менее 14 дней отрицательного чистого денежного потока',
          'менее 60 дней',
          'менее 90 дней',
          'при любом положительном остатке на расчётном счёте',
        ],
        correctIndex: 0,
        explanation:
            'Если запаса ликвидности остаётся менее чем на 14 дней покрытия чистого оттока, требуется включение антикризисного плана.',
      ),
      ChoiceQuestion(
        id: 'q_11_2_3',
        question:
            'Какая антикризисная мера позволяет быстрее всего высвободить деньги при кассовом разрыве без снижения производственной мощности?',
        options: [
          'устранение перевыпуска и порчи готовой продукции + согласование отсрочки платежей с поставщиками',
          'массовое увольнение квалифицированных пекарей',
          'повышение затрат на имиджевую рекламу',
          'срочная распродажа исправной производственной печи',
        ],
        correctIndex: 0,
        explanation:
            'Ликвидация порчи и рост DPO быстро стабилизируют денежный поток без потери ключевых компетенций и мощности.',
      ),
      ChoiceQuestion(
        id: 'q_11_2_4',
        question:
            'Что происходит при затягивании просрочки налоговых платежей в бюджет по Налоговому кодексу РБ?',
        options: [
          'начисление ежедневной пени в размере 1/360 ставки рефинансирования НБ РБ и приостановление операций по счетам',
          'автоматическое аннулирование налога в конце года',
          'предоставление налогового кредита под 0% годовых',
          'начисление разового штрафа 5 Br независимо от срока',
        ],
        correctIndex: 0,
        explanation:
            'За каждый день просрочки уплаты налога начисляются пени в размере 1/360 ставки рефинансирования НБ РБ.',
      ),
    ],
    numericTasks: [_Nt112RunwayTask()],
  ),

  // 29. Урок 12.1: Динамика, темпы роста и индексы (quiz_12_1)
  const QuizDefinition(
    id: 'quiz_12_1',
    lessonId: '12.1',
    title: 'Тест 12.1: Динамика, темпы роста и индексы',
    choiceQuestions: [
      ChoiceQuestion(
        id: 'q_12_1_1',
        question:
            'Если выручка предприятия выросла за месяц на 8%, чему равны темп роста (T_р) и темп прироста (T_пр)?',
        options: [
          'T_р = 108%, T_пр = +8%',
          'T_р = 8%, T_пр = 108%',
          'T_р = 1,08%, T_пр = 0,08%',
          'T_р = 100%, T_пр = 8%',
        ],
        correctIndex: 0,
        explanation:
            'Темп роста показывает отношение текущего значения к базовому (108%), а темп прироста — относительное изменение (+8%).',
      ),
      ChoiceQuestion(
        id: 'q_12_1_2',
        question:
            'С какими периодами сравниваются показатели при расчёте цепных и базисных индексов?',
        options: [
          'цепные сравнивают каждый период с предшествующим, а базисные — всегда с одним фиксированным базовым периодом',
          'цепные — только с прошлым годом, а базисные — с прошлым месяцем',
          'цепные и базисные индексы математически тождественны',
          'базисные индексы применяются исключительно к инфляции',
        ],
        correctIndex: 0,
        explanation:
            'Цепные показатели отслеживают помесячную динамику (к предыдущему), а базисные — общий прогресс от единой базы.',
      ),
      ChoiceQuestion(
        id: 'q_12_1_3',
        question:
            'Почему падение выручки на −20% (со 100 до 80 Br) не компенсируется последующим ростом на +20%?',
        options: [
          'из-за эффекта базы: 80 × 1,2 = 96 Br (для возврата к 100 Br необходим рост на +25%)',
          'потому что темпы роста не могут превышать 100%',
          'из-за уплаты налога на прибыль',
          'из-за инфляционного обесценения',
        ],
        correctIndex: 0,
        explanation:
            'База расчёта при падении уменьшилась, поэтому для компенсации падения на 20% требуется рост на 25% (100 / 80 - 1).',
      ),
      ChoiceQuestion(
        id: 'q_12_1_4',
        question:
            'Какая формула связывает индекс выручки I_В с индексами физического объёма I_Q и цен I_P?',
        options: [
          'I_В = I_Q × I_P',
          'I_В = I_Q + I_P',
          'I_В = I_Q / I_P',
          'I_В = (I_Q + I_P) / 2',
        ],
        correctIndex: 0,
        explanation:
            'Индекс выручки равен произведению индекса физического объёма продаж и индекса цен (I_В = I_Q × I_P).',
      ),
    ],
    numericTasks: [_Nt121IndexTask()],
  ),

  // 30. Урок 12.2: Факторный анализ выручки и прибыли (quiz_12_2)
  const QuizDefinition(
    id: 'quiz_12_2',
    lessonId: '12.2',
    title: 'Тест 12.2: Факторный анализ выручки и прибыли',
    choiceQuestions: [
      ChoiceQuestion(
        id: 'q_12_2_1',
        question:
            'В какой последовательности заменяются факторы в классическом методе цепных подстановок?',
        options: [
          'сначала количественные факторы (объём Q), затем качественные (цена P, себестоимость v)',
          'сначала качественные факторы, затем количественные',
          'в произвольном порядке по выбору аналитика',
          'только по убыванию абсолютной величины факторов',
        ],
        correctIndex: 0,
        explanation:
            'Экономический стандарт цепных подстановок требует сначала подставлять количественные факторы, затем качественные.',
      ),
      ChoiceQuestion(
        id: 'q_12_2_2',
        question:
            'По какой формуле рассчитывается изолированное влияние изменения цены на выручку (ΔВ_P)?',
        options: [
          'ΔВ_P = Q₁ × (P₁ − P₀)',
          'ΔВ_P = (Q₁ − Q₀) × P₀',
          'ΔВ_P = Q₀ × (P₁ − P₀)',
          'ΔВ_P = (P₁ − P₀) / Q₁',
        ],
        correctIndex: 0,
        explanation:
            'Влияние цены рассчитывается на базе фактического объёма отчётного периода: ΔВ_P = Q₁ × (P₁ - P₀).',
      ),
      ChoiceQuestion(
        id: 'q_12_2_3',
        question:
            'Какое балансовое равенство всегда должно соблюдаться при факторном разложении показателя?',
        options: [
          'алгебраическая сумма влияний всех факторов строго равна общему отклонению результативного показателя',
          'сумма факторов должна быть строго больше нуля',
          'влияние цены всегда превышает влияние объёма выпуска',
          'все частные факторы должны иметь одинаковый знак',
        ],
        correctIndex: 0,
        explanation:
            'Метод цепных подстановок аддитивен: сумма частных отклонений точно равна полному изменению показателя.',
      ),
      ChoiceQuestion(
        id: 'q_12_2_4',
        question:
            'Почему повышение цены на батон может увеличить прибыль даже при умеренном падении спроса?',
        options: [
          'на непроданных единицах экономятся переменные затраты сырья, а выигрыш от цены перекрывает потери маржи от объёма',
          'потому что постоянные затраты цеха снижаются пропорционально спросу',
          'потому что при падении спроса обнуляется налог на прибыль',
          'потому что пекарня экономит на амортизации печи',
        ],
        correctIndex: 0,
        explanation:
            'Прирост выручки за счёт цены перекрывает маржинальные потери от спада выпуска, а экономия сырья усиливает прибыль.',
      ),
    ],
    numericTasks: [_Nt122FactorProfitTask()],
  ),

  // 31. Урок 12.3: Сценарный анализ и чувствительность (quiz_12_3)
  const QuizDefinition(
    id: 'quiz_12_3',
    lessonId: '12.3',
    title: 'Тест 12.3: Сценарный анализ и чувствительность',
    choiceQuestions: [
      ChoiceQuestion(
        id: 'q_12_3_1',
        question:
            'В чём принципиальное отличие анализа чувствительности от сценарного анализа?',
        options: [
          'анализ чувствительности варьирует строго один фактор при неизменности остальных, а сценарный меняет параметры комплексно',
          'анализ чувствительности применяется исключительно к фондовому рынку',
          'сценарный анализ не позволяет оценивать прибыль предприятия',
          'между ними нет никаких содержательных различий',
        ],
        correctIndex: 0,
        explanation:
            'Анализ чувствительности изолирует влияние каждого отдельного параметра (ceteris paribus), а сценарии моделируют их совместное действие.',
      ),
      ChoiceQuestion(
        id: 'q_12_3_2',
        question:
            'Какой фактор операционной деятельности «Пекарни „Успех“» обладает наивысшей чувствительностью влияния на прибыль?',
        options: [
          'отпускная цена готовой продукции (чувствительность ~10×)',
          'стоимость аренды производственного помещения (чувствительность ~0,8×)',
          'банковская комиссия за эквайринг',
          'затраты на спецодежду пекарей',
        ],
        correctIndex: 0,
        explanation:
            'Снижение отпускной цены всего на 10% срезает операционную прибыль пекарни почти на 100%, уводя бизнес в зону убытков.',
      ),
      ChoiceQuestion(
        id: 'q_12_3_3',
        question:
            'Что показывает эффект операционного рычага (DOL = 6,94 в базовом состоянии пекарни)?',
        options: [
          'при изменении выручки/объёма продаж на 1% прибыль от реализации изменится на 6,94%',
          'предприятие обязано использовать кредитное плечо 6,94 к собственному капиталу',
          'выручка пекарни ровно в 6,94 раза превышает постоянные затраты',
          'рентабельность продаж составляет ровно 6,94%',
        ],
        correctIndex: 0,
        explanation:
            'Коэффициент операционного рычага показывает процентное изменение операционной прибыли при изменении выручки на 1%.',
      ),
      ChoiceQuestion(
        id: 'q_12_3_4',
        question:
            'С какой главной целью рассчитывается стресс-сценарий перед принятием управленческих решений?',
        options: [
          'убедиться, что при одновременном спаде спроса и росте затрат предприятие сохранит безубыточность и ликвидность',
          'гарантировать акционерам рекордные дивиденды',
          'удовлетворить формальные требования налоговой инспекции',
          'добиться автоматического снижения арендной платы',
        ],
        correctIndex: 0,
        explanation:
            'Стресс-тест проверяет жизнеспособность финансовой модели в наихудших рыночных условиях до момента принятия обязательств.',
      ),
    ],
    numericTasks: [_Nt123SensitivityTask()],
  ),

  // 32. Урок 8.4: Система показателей рентабельности и модель Дюпона (quiz_8_4)
  const QuizDefinition(
    id: 'quiz_8_4',
    lessonId: '8.4',
    title: 'Тест 8.4: Рентабельность и модель Дюпона',
    choiceQuestions: [
      ChoiceQuestion(
        id: 'q_8_4_1',
        question:
            'Чем рентабельность продукции (Rпрод) отличается от рентабельности продаж (ROS)?',
        options: [
          'Знаменателем: в Rпрод прибыль делится на полную себестоимость, а в ROS — на выручку без НДС',
          'Числителем: в Rпрод используется чистая прибыль, а в ROS — валовая',
          'Rпрод измеряется в днях, а ROS — в процентах',
          'Ничем: оба коэффициента всегда дают одинаковое число',
        ],
        correctIndex: 0,
        explanation:
            'Rпрод = Преал / Сполн × 100% измеряет отдачу на затраты, а ROS = Преал / В × 100% — долю прибыли в выручке.',
      ),
      ChoiceQuestion(
        id: 'q_8_4_2',
        question:
            'Что стоит в знаменателе общей рентабельности производственных фондов (Rпф)?',
        options: [
          'Сумма средней стоимости основных средств и средних оборотных средств (Фср + ОбСср)',
          'Только остаточная стоимость оборудования на конец года',
          'Полная себестоимость выпущенной за месяц продукции',
          'Годовой фонд оплаты труда вместе со взносами в ФСЗН',
        ],
        correctIndex: 0,
        explanation:
            'Rпф (F166) соотносит прибыль со всеми производственными фондами предприятия: Rпф = П / (Фср + ОбСср) × 100%.',
      ),
      ChoiceQuestion(
        id: 'q_8_4_3',
        question: 'Какие три сомножителя образуют пирамиду Дюпона для ROE?',
        options: [
          'Чистая ROS × Оборачиваемость активов × Мультипликатор капитала (А / СК)',
          'Операционная ROS × Фондоотдача × Доля активных ОС',
          'Валовая маржа × Зарплатоотдача × Коэффициент автономии',
          'Точка безубыточности × Индекс цен × Ставка налога на прибыль',
        ],
        correctIndex: 0,
        explanation:
            'Трёхфакторная формула Дюпона: ROE = (Пч / В) × (В / Аср) × (Аср / СКср).',
      ),
      ChoiceQuestion(
        id: 'q_8_4_4',
        question:
            'Если Net ROS = 8%, оборачиваемость активов равна 4 об./год, а мультипликатор (А / СК) = 1,5, чему равна годовая ROE?',
        options: ['48%', '32%', '12%', '13,5%'],
        correctIndex: 0,
        explanation:
            'По формуле Дюпона перемножаем три фактора: 8% × 4 × 1,5 = 48%.',
      ),
      ChoiceQuestion(
        id: 'q_8_4_5',
        question:
            'Когда привлечение банковского кредита под 14% годовых снизит рентабельность собственного капитала (ROE)?',
        options: [
          'Когда экономическая рентабельность активов (ROA_EBIT) ниже стоимости кредита (14%)',
          'Когда экономическая рентабельность активов выше 14% годовых',
          'Всегда: любой кредит автоматически снижает ROE',
          'Только если у предприятия нет основных средств',
        ],
        correctIndex: 0,
        explanation:
            'Дифференциал финансового рычага (ROA_EBIT − r) отрицателен, если бизнес зарабатывает на активы меньше ставки по кредиту, и ЭФР становится отрицательным.',
      ),
    ],
    numericTasks: [_Nt84DupontRoeTask(), _Nt84ProductiveFundsTask()],
  ),
];

/// Полный канонический каталог тестов (MVP + Stage 2).
final List<QuizDefinition> kQuizzesCatalog = [
  ...kAllMvpQuizzes,
  ...kStage2Quizzes,
];
