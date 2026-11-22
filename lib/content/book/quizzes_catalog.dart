import 'dart:math' as math;
import '../../engine/formulas/costs.dart';
import '../../engine/formulas/fixed_assets.dart';
import '../../engine/formulas/investments.dart';
import '../../engine/formulas/labor.dart';
import '../../engine/formulas/liquidity.dart';
import '../../engine/formulas/payroll.dart';
import '../../engine/formulas/pricing.dart';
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
// Полный канонический каталог тестов L01..L09
// ============================================================================

final List<QuizDefinition> kQuizzesCatalog = [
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
