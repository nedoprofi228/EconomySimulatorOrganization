import '../../core/format/money_format.dart';
import '../../engine/formulas/costs.dart';
import '../../engine/formulas/fixed_assets.dart';
import '../../engine/formulas/investments.dart';
import '../../engine/formulas/labor.dart';
import '../../engine/formulas/liquidity.dart';
import '../../engine/formulas/pricing.dart';
import '../../engine/formulas/production.dart';
import '../../engine/formulas/result.dart';
import '../../engine/formulas/working_capital.dart';
import '../../engine/money.dart';
import '../../features/book/models/mini_sim_models.dart';

/// Канонические мини-симуляции MVP (L01..L09).
final List<MiniSimDefinition> kAllMvpMiniSims = [
  // 1. L01: Себестоимость продукции (ms_cost_price)
  MiniSimDefinition(
    id: 'ms_cost_price',
    lessonId: 'L01_cost_price',
    title: 'Себестоимость продукции и эффект масштаба',
    subtitle:
        'Исследуйте распределение постоянных затрат при изменении объёма выпуска',
    inputs: const [
      MiniSimInput(
        key: 'Q',
        label: 'Q — выпуск в день',
        unit: 'шт',
        min: 100,
        max: 1200,
        step: 10,
        defaultValue: 650,
        fromEnterpriseField: 'daily_plan',
      ),
      MiniSimInput(
        key: 'v',
        label: 'V — переменные затраты на ед.',
        unit: 'Br',
        min: 0.30,
        max: 1.20,
        step: 0.01,
        defaultValue: 0.53,
        fromEnterpriseField: 'avg_direct_cost',
      ),
      MiniSimInput(
        key: 'F',
        label: 'F — постоянные затраты в день',
        unit: 'Br',
        min: 100,
        max: 600,
        step: 1,
        defaultValue: 296,
        fromEnterpriseField: 'daily_fixed_cost',
      ),
      MiniSimInput(
        key: 'capacity',
        label: 'Предел мощности',
        unit: 'шт',
        min: 500,
        max: 1000,
        step: 1,
        defaultValue: 821,
      ),
    ],
    outputs: const [
      MiniSimOutput(
        key: 'fixed_per_unit',
        label: 'Постоянная часть на ед. F/Q',
        unit: 'Br',
        formulaId: 'F148',
        format: '0.000 Br',
      ),
      MiniSimOutput(
        key: 'unit_cost',
        label: 'Себестоимость единицы С_ед',
        unit: 'Br',
        formulaId: 'F148',
        format: '0.00 Br',
      ),
      MiniSimOutput(
        key: 'total_cost',
        label: 'Затраты на весь выпуск TC',
        unit: 'Br',
        formulaId: 'F150',
        format: '0.00 Br',
      ),
    ],
    calculate: (inputs) {
      final q = (inputs['Q'] ?? 650).round();
      final v = Money.fromByn(inputs['v'] ?? 0.53);
      final f = Money.fromByn(inputs['F'] ?? 296);

      if (q <= 0) {
        return {
          'fixed_per_unit': const FormulaResult.undefined('Нет выпуска: Q = 0'),
          'unit_cost': const FormulaResult.undefined(
            'Себестоимость единицы не определяется: нет выпуска',
          ),
          'total_cost': FormulaResult.value(f),
        };
      }

      final fixedPerUnitKopecks = (f.kopecks / q).round();
      final fixedPerUnit = Money(fixedPerUnitKopecks);
      final unitCostResult = unitCostSimplified(
        unitVariableCost: v,
        fixedProductionCosts: f,
        quantityProduced: q,
      );
      final totalCost = totalCostsCvp(
        fixedCosts: f,
        unitVariableCost: v,
        quantity: q,
      );

      return {
        'fixed_per_unit': FormulaResult.value(fixedPerUnit),
        'unit_cost': unitCostResult,
        'total_cost': FormulaResult.value(totalCost),
      };
    },
    buildChart: (inputs, outputs) {
      final vByn = inputs['v'] ?? 0.53;
      final fByn = inputs['F'] ?? 296.0;
      final capacity = inputs['capacity'] ?? 821.0;

      final points = <MiniSimChartPoint>[];
      for (var q = 100; q <= 1200; q += 50) {
        final c = vByn + (fByn / q);
        points.add(MiniSimChartPoint(x: q.toDouble(), y: c));
      }

      return MiniSimChartData(
        type: MiniSimChartType.line,
        title: 'Зависимость себестоимости единицы от объёма С_ед(Q)',
        xLabel: 'Выпуск Q, шт.',
        yLabel: 'Себестоимость, Br',
        series1: points,
        verticalMarkerX: capacity,
        verticalMarkerLabel: 'Предел мощности ($capacity шт)',
        horizontalMarkerY: vByn,
        horizontalMarkerLabel: 'Асимптота V (${vByn.toStringAsFixed(2)} Br)',
        lossZoneStartX: capacity,
        lossZoneEndX: 1200,
      );
    },
    conclusions: [
      MiniSimConclusion(
        condition: (inputs, outputs) =>
            (inputs['Q'] ?? 650) > (inputs['capacity'] ?? 821),
        textBuilder: (inputs, outputs) =>
            'Такой выпуск (${(inputs['Q'] ?? 650).round()} шт.) невозможен без новых ресурсов: '
            'постоянные затраты вырастут скачком, и формула с прежним F перестанет быть верной.',
      ),
      MiniSimConclusion(
        condition: (inputs, outputs) => (inputs['Q'] ?? 650) > 650,
        textBuilder: (inputs, outputs) {
          final fixedUnit = outputs['fixed_per_unit']?.valueOrNull as Money?;
          final fixedStr = fixedUnit != null ? formatMoney(fixedUnit) : '0 Br';
          return 'Постоянные затраты распределились на большее число изделий: '
              'постоянная часть на штуку упала до $fixedStr. '
              'Но выгода будет только при наличии спроса — непроданное уйдёт в порчу.';
        },
      ),
      MiniSimConclusion(
        condition: (inputs, outputs) => (inputs['Q'] ?? 650) < 650,
        textBuilder: (inputs, outputs) {
          final unitCost = outputs['unit_cost']?.valueOrNull as Money?;
          final costStr = unitCost != null ? formatMoney(unitCost) : '0 Br';
          return 'Те же постоянные затраты легли на меньший выпуск: себестоимость единицы выросла до $costStr.';
        },
      ),
      MiniSimConclusion(
        condition: (inputs, outputs) => true,
        textBuilder: (inputs, outputs) =>
            'Сдвиньте выпуск Q или переменные затраты V, чтобы исследовать эффект масштаба.',
      ),
    ],
    edgeCases: [
      MiniSimEdgeCase(
        condition: (inputs) => (inputs['Q'] ?? 650) <= 0,
        message: 'Себестоимость единицы не определяется: нет выпуска (Q = 0).',
      ),
      MiniSimEdgeCase(
        condition: (inputs) =>
            (inputs['v'] ?? 0.53) < 0 || (inputs['F'] ?? 296) < 0,
        message: 'Затраты не могут быть отрицательными.',
      ),
    ],
  ),

  // 2. L02: Безубыточность (ms_break_even)
  MiniSimDefinition(
    id: 'ms_break_even',
    lessonId: 'L02_break_even',
    title: 'Точка безубыточности и запас финансовой прочности',
    subtitle: 'Рассчитайте CVP-порог, маржинальный доход и операционный рычаг',
    inputs: const [
      MiniSimInput(
        key: 'P',
        label: 'P — средняя цена без НДС',
        unit: 'Br',
        min: 0.50,
        max: 5.00,
        step: 0.01,
        defaultValue: 1.94,
      ),
      MiniSimInput(
        key: 'v',
        label: 'v — переменные затраты на ед.',
        unit: 'Br',
        min: 0.10,
        max: 3.00,
        step: 0.01,
        defaultValue: 0.58,
      ),
      MiniSimInput(
        key: 'F',
        label: 'F — постоянные затраты в месяц',
        unit: 'Br',
        min: 5000,
        max: 50000,
        step: 100,
        defaultValue: 21900,
      ),
      MiniSimInput(
        key: 'Q',
        label: 'Q — продажи в месяц',
        unit: 'шт',
        min: 0,
        max: 40000,
        step: 100,
        defaultValue: 18800,
      ),
    ],
    outputs: const [
      MiniSimOutput(
        key: 'unit_margin',
        label: 'Маржинальный доход ед. МД_ед',
        unit: 'Br',
        formulaId: 'F156',
      ),
      MiniSimOutput(
        key: 'break_even_q',
        label: 'Точка безубыточности Q₀',
        unit: 'шт',
        formulaId: 'F155',
      ),
      MiniSimOutput(
        key: 'break_even_rev',
        label: 'Порог безубыточности В₀',
        unit: 'Br',
        formulaId: 'F159',
      ),
      MiniSimOutput(
        key: 'profit',
        label: 'Прибыль П(Q)',
        unit: 'Br',
        formulaId: 'F157',
      ),
      MiniSimOutput(
        key: 'safety_margin_percent',
        label: 'Запас финансовой прочности ЗФП',
        unit: '%',
        formulaId: 'F158',
      ),
    ],
    calculate: (inputs) {
      final p = Money.fromByn(inputs['P'] ?? 1.94);
      final v = Money.fromByn(inputs['v'] ?? 0.58);
      final f = Money.fromByn(inputs['F'] ?? 21900);
      final q = (inputs['Q'] ?? 18800).round();

      if (p <= v) {
        return {
          'unit_margin': FormulaResult.value(p - v),
          'break_even_q': const FormulaResult.undefined(
            'Цена P ≤ v: безубыточность недостижима',
          ),
          'break_even_rev': const FormulaResult.undefined(
            'Цена P ≤ v: порог выручки не существует',
          ),
          'profit': FormulaResult.value(
            cvpProfit(
              quantity: q,
              unitPrice: p,
              unitVariableCost: v,
              fixedCosts: f,
            ),
          ),
          'safety_margin_percent': const FormulaResult.undefined(
            'Безубыточность недостижима',
          ),
        };
      }

      final unitMargin = unitContributionMargin(
        unitPrice: p,
        unitVariableCost: v,
      );
      final breakEvenUnitsRes = breakEvenUnits(
        fixedCosts: f,
        unitPrice: p,
        unitVariableCost: v,
      );
      final breakEvenRevRes = breakEvenRevenue(
        fixedCosts: f,
        unitPrice: p,
        unitVariableCost: v,
      );
      final profitVal = cvpProfit(
        quantity: q,
        unitPrice: p,
        unitVariableCost: v,
        fixedCosts: f,
      );

      FormulaResult<double> safetyRatio;
      if (q <= 0) {
        safetyRatio = const FormulaResult.undefined('Нет продаж: Q = 0');
      } else if (breakEvenUnitsRes.isDefined) {
        final q0 = breakEvenUnitsRes.valueOrThrow.discrete;
        final marginUnits = q - q0;
        safetyRatio = FormulaResult.value(marginUnits / q * 100.0);
      } else {
        safetyRatio = const FormulaResult.undefined('Не определено');
      }

      return {
        'unit_margin': FormulaResult.value(unitMargin),
        'break_even_q': breakEvenUnitsRes.map((u) => u.discrete),
        'break_even_rev': breakEvenRevRes.map((r) => r.discrete),
        'profit': FormulaResult.value(profitVal),
        'safety_margin_percent': safetyRatio,
      };
    },
    conclusions: [
      MiniSimConclusion(
        condition: (inputs, outputs) =>
            (inputs['P'] ?? 1.94) <= (inputs['v'] ?? 0.58),
        textBuilder: (inputs, outputs) =>
            'Каждая проданная единица увеличивает убыток: цена не покрывает даже переменные затраты. Безубыточность недостижима.',
      ),
      MiniSimConclusion(
        condition: (inputs, outputs) {
          final profit = outputs['profit']?.valueOrNull as Money?;
          return profit != null && profit < Money.zero;
        },
        textBuilder: (inputs, outputs) {
          final profit = outputs['profit']?.valueOrNull as Money?;
          final q0 = outputs['break_even_q']?.valueOrNull as int?;
          final q = (inputs['Q'] ?? 18800).round();
          final deficit = q0 != null ? q0 - q : 0;
          final profitStr = profit != null ? formatMoney(profit.abs()) : '0 Br';
          return 'Продаж не хватает до безубыточности: нужно продать ещё $deficit шт. Текущий убыток: $profitStr.';
        },
      ),
      MiniSimConclusion(
        condition: (inputs, outputs) {
          final zfp = outputs['safety_margin_percent']?.valueOrNull as double?;
          return zfp != null && zfp < 10.0;
        },
        textBuilder: (inputs, outputs) {
          final zfp = outputs['safety_margin_percent']?.valueOrNull as double?;
          return 'Запас финансовой прочности всего ${zfp?.toStringAsFixed(1)}%: небольшое падение спроса приведёт к убытку.';
        },
      ),
      MiniSimConclusion(
        condition: (inputs, outputs) => true,
        textBuilder: (inputs, outputs) {
          final zfp = outputs['safety_margin_percent']?.valueOrNull as double?;
          return 'Выручка выше точки безубыточности на ${zfp?.toStringAsFixed(1) ?? '—'}%. Предприятие работает в зоне прибыли.';
        },
      ),
    ],
    edgeCases: [
      MiniSimEdgeCase(
        condition: (inputs) => (inputs['P'] ?? 1.94) <= (inputs['v'] ?? 0.58),
        message:
            'Каждая проданная единица увеличивает убыток: цена не покрывает даже переменные затраты (P ≤ v).',
      ),
      MiniSimEdgeCase(
        condition: (inputs) => (inputs['Q'] ?? 18800) == 0,
        message:
            'При нулевом объёме продаж запас финансовой прочности не определяется.',
      ),
    ],
  ),

  // 3. L03: Ценовая эластичность (ms_price_elasticity)
  MiniSimDefinition(
    id: 'ms_price_elasticity',
    lessonId: 'L03_price_elasticity',
    title: 'Ценовая эластичность и максимизация маржи',
    subtitle:
        'Оцените изменение спроса, выручки и маржинального дохода при изменении цены',
    inputs: const [
      MiniSimInput(
        key: 'P0',
        label: 'P₀ — текущая цена с НДС',
        unit: 'Br',
        min: 0.50,
        max: 6.00,
        step: 0.05,
        defaultValue: 2.10,
      ),
      MiniSimInput(
        key: 'Q0',
        label: 'Q₀ — опорный спрос',
        unit: 'шт/день',
        min: 10,
        max: 1000,
        step: 5,
        defaultValue: 280,
      ),
      MiniSimInput(
        key: 'E0',
        label: 'E₀ — эластичность',
        unit: '',
        min: -3.0,
        max: -0.1,
        step: 0.05,
        defaultValue: -0.8,
      ),
      MiniSimInput(
        key: 'v',
        label: 'v — прямые затраты на ед.',
        unit: 'Br',
        min: 0.10,
        max: 3.00,
        step: 0.01,
        defaultValue: 0.59,
      ),
      MiniSimInput(
        key: 'P',
        label: 'P — новая цена с НДС',
        unit: 'Br',
        min: 0.50,
        max: 6.00,
        step: 0.05,
        defaultValue: 2.30,
      ),
    ],
    outputs: const [
      MiniSimOutput(
        key: 'new_demand',
        label: 'Новый спрос Q(P)',
        unit: 'шт/день',
        formulaId: 'F196',
      ),
      MiniSimOutput(
        key: 'point_elasticity',
        label: 'Точечная эластичность E(P)',
        unit: '',
        formulaId: 'F197',
      ),
      MiniSimOutput(
        key: 'unit_margin',
        label: 'Маржа на ед. без НДС',
        unit: 'Br',
        formulaId: 'F156',
      ),
      MiniSimOutput(
        key: 'total_margin',
        label: 'Маржинальный доход в день',
        unit: 'Br',
        formulaId: 'F156',
      ),
    ],
    calculate: (inputs) {
      final p0 = Money.fromByn(inputs['P0'] ?? 2.10);
      final q0 = (inputs['Q0'] ?? 280).round();
      final e0 = inputs['E0'] ?? -0.8;
      final v = Money.fromByn(inputs['v'] ?? 0.59);
      final pNew = Money.fromByn(inputs['P'] ?? 2.30);

      final curveRes = LinearDemandCurve.fromReferencePoint(
        q0: q0,
        p0: p0,
        elasticity: e0,
      );

      if (curveRes.isUndefined) {
        return {
          'new_demand': const FormulaResult.undefined(
            'Ошибка параметров спроса',
          ),
          'point_elasticity': const FormulaResult.undefined(
            'Ошибка параметров спроса',
          ),
          'unit_margin': const FormulaResult.undefined(
            'Ошибка параметров спроса',
          ),
          'total_margin': const FormulaResult.undefined(
            'Ошибка параметров спроса',
          ),
        };
      }

      final curve = curveRes.valueOrThrow;
      final newQ = curve.discreteDemand(pNew);
      if (newQ <= 0) {
        return {
          'new_demand': const FormulaResult.undefined(
            'При такой цене спрос падает до нуля (Q=0)',
          ),
          'point_elasticity': const FormulaResult.undefined(
            'Спрос равен 0: за пределами модели',
          ),
          'unit_margin': FormulaResult.value(pNew.netFromGross(1000) - v),
          'total_margin': const FormulaResult.value(Money.zero),
        };
      }

      final pNet = pNew.netFromGross(1000); // 10% VAT
      final unitMargin = pNet - v;
      final totalMargin = unitMargin * newQ;
      final pointE = curve.b * pNew.toByn() / newQ;

      return {
        'new_demand': FormulaResult.value(newQ),
        'point_elasticity': FormulaResult.value(-pointE),
        'unit_margin': FormulaResult.value(unitMargin),
        'total_margin': FormulaResult.value(totalMargin),
      };
    },
    conclusions: [
      MiniSimConclusion(
        condition: (inputs, outputs) =>
            outputs['new_demand']?.isUndefined ?? false,
        textBuilder: (inputs, outputs) =>
            'При такой цене спрос падает до нуля: модель выходит за границы применимости линейного спроса.',
      ),
      MiniSimConclusion(
        condition: (inputs, outputs) => true,
        textBuilder: (inputs, outputs) {
          final newQ = outputs['new_demand']?.valueOrNull as int?;
          final q0 = (inputs['Q0'] ?? 280).round();
          final totalMargin = outputs['total_margin']?.valueOrNull as Money?;
          final marginStr = totalMargin != null
              ? formatMoney(totalMargin)
              : '0 Br';
          return 'Новый спрос: $newQ шт./день (было $q0 шт.). Суммарный маржинальный доход: $marginStr в день.';
        },
      ),
    ],
    edgeCases: [
      MiniSimEdgeCase(
        condition: (inputs) {
          final p0 = Money.fromByn(inputs['P0'] ?? 2.10);
          final q0 = (inputs['Q0'] ?? 280).round();
          final e0 = inputs['E0'] ?? -0.8;
          final pNew = Money.fromByn(inputs['P'] ?? 2.30);
          final curve = LinearDemandCurve.fromReferencePoint(
            q0: q0,
            p0: p0,
            elasticity: e0,
          );
          return curve.isDefined &&
              curve.valueOrThrow.discreteDemand(pNew) <= 0;
        },
        message:
            'При такой цене модель предсказывает нулевой спрос — это за пределами её применимости.',
      ),
    ],
  ),

  // 4. L04: Амортизация (ms_depreciation)
  MiniSimDefinition(
    id: 'ms_depreciation',
    lessonId: 'L04_fixed_assets',
    title: 'Методы начисления амортизации основных средств',
    subtitle:
        'Сравните линейный метод, кумулятивный и метод уменьшаемого остатка',
    inputs: const [
      MiniSimInput(
        key: 'cost',
        label: 'Первоначальная стоимость',
        unit: 'Br',
        min: 1000,
        max: 100000,
        step: 1000,
        defaultValue: 28000,
      ),
      MiniSimInput(
        key: 'years',
        label: 'Срок полезного использования',
        unit: 'лет',
        min: 2,
        max: 20,
        step: 1,
        defaultValue: 7,
      ),
      MiniSimInput(
        key: 'salvage',
        label: 'Ликвидационная стоимость',
        unit: 'Br',
        min: 0,
        max: 10000,
        step: 500,
        defaultValue: 0,
      ),
    ],
    outputs: const [
      MiniSimOutput(
        key: 'linear_annual',
        label: 'Линейная амортизация (год)',
        unit: 'Br/год',
        formulaId: 'F069',
      ),
      MiniSimOutput(
        key: 'linear_monthly',
        label: 'Линейная амортизация (месяц)',
        unit: 'Br/мес',
        formulaId: 'F072',
      ),
      MiniSimOutput(
        key: 'total_depreciable',
        label: 'Амортизируемая стоимость',
        unit: 'Br',
        formulaId: 'F074',
      ),
    ],
    calculate: (inputs) {
      final cost = Money.fromByn(inputs['cost'] ?? 28000);
      final years = (inputs['years'] ?? 7).round();
      final salvage = Money.fromByn(inputs['salvage'] ?? 0);

      if (years <= 0) {
        return {
          'linear_annual': const FormulaResult.undefined(
            'Срок службы должен быть больше 0',
          ),
          'linear_monthly': const FormulaResult.undefined(
            'Срок службы должен быть больше 0',
          ),
          'total_depreciable': FormulaResult.value(cost - salvage),
        };
      }
      if (salvage >= cost) {
        return {
          'linear_annual': const FormulaResult.undefined(
            'Ликвидационная стоимость не может превышать первоначальную',
          ),
          'linear_monthly': const FormulaResult.undefined(
            'Ликвидационная стоимость не может превышать первоначальную',
          ),
          'total_depreciable': const FormulaResult.value(Money.zero),
        };
      }

      final annualRes = linearDepreciationAnnualAmount(
        initialCost: cost,
        salvageValue: salvage,
        usefulLifeYears: years,
      );

      final monthlyRes = annualRes.map((a) => Money((a.kopecks / 12).round()));

      return {
        'linear_annual': annualRes,
        'linear_monthly': monthlyRes,
        'total_depreciable': FormulaResult.value(cost - salvage),
      };
    },
    conclusions: [
      MiniSimConclusion(
        condition: (inputs, outputs) => true,
        textBuilder: (inputs, outputs) {
          final annual = outputs['linear_annual']?.valueOrNull as Money?;
          final monthly = outputs['linear_monthly']?.valueOrNull as Money?;
          final annualStr = annual != null ? formatMoney(annual) : '0 Br';
          final monthlyStr = monthly != null ? formatMoney(monthly) : '0 Br';
          return 'При линейном методе амортизация списывается равными долями: $annualStr в год ($monthlyStr/мес.). '
              'Амортизация не требует денежных выплат, но входит в себестоимость.';
        },
      ),
    ],
    edgeCases: [
      MiniSimEdgeCase(
        condition: (inputs) => (inputs['years'] ?? 7) <= 0,
        message: 'Срок полезного использования должен быть строго больше нуля.',
      ),
      MiniSimEdgeCase(
        condition: (inputs) =>
            (inputs['salvage'] ?? 0) >= (inputs['cost'] ?? 28000),
        message:
            'Ликвидационная стоимость не может превышать или равняться первоначальной стоимости.',
      ),
    ],
  ),

  // 5. L05: Оборотные средства (ms_inventory)
  MiniSimDefinition(
    id: 'ms_inventory',
    lessonId: 'L05_working_capital',
    title: 'Нормирование производственных запасов',
    subtitle:
        'Рассчитайте текущий, страховой запас и совокупный норматив сырья',
    inputs: const [
      MiniSimInput(
        key: 'm',
        label: 'Среднесуточный расход сырья',
        unit: 'кг/день',
        min: 50,
        max: 1000,
        step: 10,
        defaultValue: 300,
      ),
      MiniSimInput(
        key: 't_cur',
        label: 'Интервал между поставками',
        unit: 'дней',
        min: 1,
        max: 30,
        step: 1,
        defaultValue: 7,
      ),
      MiniSimInput(
        key: 't_saf',
        label: 'Страховой запас',
        unit: 'дней',
        min: 0,
        max: 15,
        step: 1,
        defaultValue: 3,
      ),
      MiniSimInput(
        key: 't_prep',
        label: 'Подготовительный запас',
        unit: 'дней',
        min: 0,
        max: 5,
        step: 1,
        defaultValue: 1,
      ),
      MiniSimInput(
        key: 'price',
        label: 'Цена за 1 кг',
        unit: 'Br/кг',
        min: 0.50,
        max: 5.00,
        step: 0.10,
        defaultValue: 1.20,
      ),
    ],
    outputs: const [
      MiniSimOutput(
        key: 'norm_days',
        label: 'Совокупная норма запаса',
        unit: 'дней',
        formulaId: 'F141',
      ),
      MiniSimOutput(
        key: 'norm_weight',
        label: 'Норматив запаса в натуре',
        unit: 'кг',
        formulaId: 'F141',
      ),
      MiniSimOutput(
        key: 'norm_money',
        label: 'Норматив в денежном выражении',
        unit: 'Br',
        formulaId: 'F141',
      ),
    ],
    calculate: (inputs) {
      final m = inputs['m'] ?? 300.0;
      final tCur = inputs['t_cur'] ?? 7.0;
      final tSaf = inputs['t_saf'] ?? 3.0;
      final tPrep = inputs['t_prep'] ?? 1.0;
      final price = Money.fromByn(inputs['price'] ?? 1.20);

      if (m <= 0) {
        return {
          'norm_days': const FormulaResult.undefined(
            'Расход = 0: запас не требуется',
          ),
          'norm_weight': const FormulaResult.undefined(
            'Норматив не нужен: материал не расходуется',
          ),
          'norm_money': const FormulaResult.value(Money.zero),
        };
      }

      final normDays = tCur / 2.0 + tSaf + tPrep;
      final normWeight = m * normDays;
      final normMoney = price.multiplyRate(normWeight);

      return {
        'norm_days': FormulaResult.value(normDays),
        'norm_weight': FormulaResult.value(normWeight),
        'norm_money': FormulaResult.value(normMoney),
      };
    },
    conclusions: [
      MiniSimConclusion(
        condition: (inputs, outputs) => (inputs['t_saf'] ?? 3.0) == 0,
        textBuilder: (inputs, outputs) =>
            'Страховой запас равен нулю: любая задержка поставки остановит производство пекарни.',
      ),
      MiniSimConclusion(
        condition: (inputs, outputs) => (inputs['t_cur'] ?? 7.0) > 14.0,
        textBuilder: (inputs, outputs) =>
            'Большой интервал поставок замораживает лишние деньги в обороте и увеличивает риск порчи сырья.',
      ),
      MiniSimConclusion(
        condition: (inputs, outputs) => true,
        textBuilder: (inputs, outputs) {
          final money = outputs['norm_money']?.valueOrNull as Money?;
          final moneyStr = money != null ? formatMoney(money) : '0 Br';
          return 'Норматив запаса: $moneyStr. Столько денежных средств постоянно связано в запасе этого материала.';
        },
      ),
    ],
    edgeCases: [
      MiniSimEdgeCase(
        condition: (inputs) => (inputs['m'] ?? 300) <= 0,
        message: 'Норматив не нужен: материал не расходуется (m = 0).',
      ),
    ],
  ),

  // 6. L06: Оплата труда (ms_payroll)
  MiniSimDefinition(
    id: 'ms_payroll',
    lessonId: 'L06_labor_payroll',
    title: 'Фонд оплаты труда и налоговая нагрузка в РБ',
    subtitle:
        'Рассчитайте оклад, удержания (подоходный 13%, ФСЗН 1%) и взносы нанимателя (34.6%)',
    inputs: const [
      MiniSimInput(
        key: 'salary',
        label: 'Оклад одного работника',
        unit: 'Br/мес',
        min: 500,
        max: 5000,
        step: 50,
        defaultValue: 1500,
      ),
      MiniSimInput(
        key: 'headcount',
        label: 'Количество работников',
        unit: 'чел.',
        min: 1,
        max: 20,
        step: 1,
        defaultValue: 4,
      ),
    ],
    outputs: const [
      MiniSimOutput(
        key: 'fot',
        label: 'ФОТ начисленный',
        unit: 'Br',
        formulaId: 'F110',
      ),
      MiniSimOutput(
        key: 'net_pay',
        label: 'К выплате на руки (86%)',
        unit: 'Br',
        formulaId: 'F114',
      ),
      MiniSimOutput(
        key: 'employer_taxes',
        label: 'Взносы нанимателя (34.6%)',
        unit: 'Br',
        formulaId: 'F115',
      ),
      MiniSimOutput(
        key: 'total_cost',
        label: 'Полные затраты на персонал',
        unit: 'Br',
        formulaId: 'F117',
      ),
    ],
    calculate: (inputs) {
      final salary = Money.fromByn(inputs['salary'] ?? 1500);
      final count = (inputs['headcount'] ?? 4).round();

      if (salary <= Money.zero) {
        return {
          'fot': const FormulaResult.undefined('Нет начисления зарплаты'),
          'net_pay': const FormulaResult.undefined('Нет выплат'),
          'employer_taxes': const FormulaResult.value(Money.zero),
          'total_cost': const FormulaResult.value(Money.zero),
        };
      }

      final fot = salary * count;
      final incomeTax = fot.percentBp(1300); // 13%
      final fszn1 = fot.percentBp(100); // 1%
      final netPay = fot - incomeTax - fszn1;

      final fszn34 = fot.percentBp(3400); // 34%
      final belgosstrakh = fot.percentBp(60); // 0.6%
      final employerTaxes = fszn34 + belgosstrakh;
      final totalCost = fot + employerTaxes;

      return {
        'fot': FormulaResult.value(fot),
        'net_pay': FormulaResult.value(netPay),
        'employer_taxes': FormulaResult.value(employerTaxes),
        'total_cost': FormulaResult.value(totalCost),
      };
    },
    conclusions: [
      MiniSimConclusion(
        condition: (inputs, outputs) => (inputs['salary'] ?? 1500) < 858,
        textBuilder: (inputs, outputs) =>
            'Оклад ниже минимальной заработной платы в РБ (858 Br) при полной занятости — законодательное нарушение.',
      ),
      MiniSimConclusion(
        condition: (inputs, outputs) => true,
        textBuilder: (inputs, outputs) =>
            'На каждый рубль, полученный работником на руки, предприятие тратит 1,565 Br затрат (с учётом ФСЗН 34% и Белгосстраха 0.6%).',
      ),
    ],
    edgeCases: [
      MiniSimEdgeCase(
        condition: (inputs) => (inputs['salary'] ?? 1500) <= 0,
        message: 'Оклад должен быть строго больше нуля.',
      ),
      MiniSimEdgeCase(
        condition: (inputs) => (inputs['salary'] ?? 1500) < 858,
        message:
            'Оклад ниже минимальной заработной платы при полной ставке (858 Br) — так нельзя.',
      ),
    ],
  ),

  // 7. L07: Прибыль и рентабельность (ms_profit_waterfall)
  MiniSimDefinition(
    id: 'ms_profit_waterfall',
    lessonId: 'L07_profit',
    title: 'Формирование финансовых результатов и чистой прибыли',
    subtitle:
        'Исследуйте цепочку формирования чистой прибыли от выручки до налога на прибыль',
    inputs: const [
      MiniSimInput(
        key: 'revenue',
        label: 'Выручка без НДС',
        unit: 'Br',
        min: 0,
        max: 80000,
        step: 500,
        defaultValue: 36500,
      ),
      MiniSimInput(
        key: 'cogs',
        label: 'Себестоимость реализованной продукции',
        unit: 'Br',
        min: 0,
        max: 60000,
        step: 500,
        defaultValue: 20400,
      ),
      MiniSimInput(
        key: 'mgmt',
        label: 'Управленческие расходы',
        unit: 'Br',
        min: 0,
        max: 20000,
        step: 100,
        defaultValue: 5000,
      ),
      MiniSimInput(
        key: 'sell',
        label: 'Расходы на реализацию',
        unit: 'Br',
        min: 0,
        max: 20000,
        step: 100,
        defaultValue: 7400,
      ),
      MiniSimInput(
        key: 'interest',
        label: 'Проценты к уплате',
        unit: 'Br',
        min: 0,
        max: 3000,
        step: 50,
        defaultValue: 350,
      ),
    ],
    outputs: const [
      MiniSimOutput(
        key: 'gross_profit',
        label: 'Валовая прибыль',
        unit: 'Br',
        formulaId: 'F160',
      ),
      MiniSimOutput(
        key: 'operating_profit',
        label: 'Прибыль от реализации',
        unit: 'Br',
        formulaId: 'F160',
      ),
      MiniSimOutput(
        key: 'net_profit',
        label: 'Чистая прибыль',
        unit: 'Br',
        formulaId: 'F162',
      ),
      MiniSimOutput(
        key: 'ros',
        label: 'Рентабельность продаж (ROS)',
        unit: '%',
        formulaId: 'F163',
      ),
    ],
    calculate: (inputs) {
      final rev = Money.fromByn(inputs['revenue'] ?? 36500);
      final cogs = Money.fromByn(inputs['cogs'] ?? 20400);
      final mgmt = Money.fromByn(inputs['mgmt'] ?? 5000);
      final sell = Money.fromByn(inputs['sell'] ?? 7400);
      final interest = Money.fromByn(inputs['interest'] ?? 350);

      final gross = rev - cogs;
      final opProfit = gross - mgmt - sell;
      final ebt = opProfit - interest;
      final tax = ebt > Money.zero ? ebt.percentBp(2000) : Money.zero;
      final netProfit = ebt - tax;

      FormulaResult<double> rosRes;
      if (rev <= Money.zero) {
        rosRes = const FormulaResult.undefined(
          'Рентабельность продаж не определяется: нет выручки',
        );
      } else {
        rosRes = returnOnSales(operatingProfit: opProfit, revenue: rev);
      }

      return {
        'gross_profit': FormulaResult.value(gross),
        'operating_profit': FormulaResult.value(opProfit),
        'net_profit': FormulaResult.value(netProfit),
        'ros': rosRes,
      };
    },
    conclusions: [
      MiniSimConclusion(
        condition: (inputs, outputs) {
          final net = outputs['net_profit']?.valueOrNull as Money?;
          return net != null && net <= Money.zero;
        },
        textBuilder: (inputs, outputs) =>
            'Прибыли до налогообложения нет — налог на прибыль равен 0. Убыток уменьшит налоговую базу следующих периодов.',
      ),
      MiniSimConclusion(
        condition: (inputs, outputs) {
          final ros = outputs['ros']?.valueOrNull as double?;
          return ros != null && ros < 5.0;
        },
        textBuilder: (inputs, outputs) {
          final ros = outputs['ros']?.valueOrNull as double?;
          return 'Рентабельность продаж ${ros?.toStringAsFixed(1)}%: небольшое падение выручки приведёт к убытку.';
        },
      ),
      MiniSimConclusion(
        condition: (inputs, outputs) => true,
        textBuilder: (inputs, outputs) {
          final net = outputs['net_profit']?.valueOrNull as Money?;
          final netStr = net != null ? formatMoney(net) : '0 Br';
          return 'Чистая прибыль предприятия: $netStr. Предприятие эффективно окупает затраты.';
        },
      ),
    ],
    edgeCases: [
      MiniSimEdgeCase(
        condition: (inputs) => (inputs['revenue'] ?? 36500) <= 0,
        message: 'Рентабельность продаж не определяется: нет выручки (В = 0).',
      ),
    ],
  ),

  // 8. L08: Ликвидность и кассовый разрыв (ms_liquidity)
  MiniSimDefinition(
    id: 'ms_liquidity',
    lessonId: 'L08_liquidity',
    title: 'Кассовый разрыв и оперативная ликвидность',
    subtitle:
        'Смоделируйте ежедневный денежный баланс и оцените потребность в овердрафте',
    inputs: const [
      MiniSimInput(
        key: 'start_cash',
        label: 'Остаток денег на начало месяца',
        unit: 'Br',
        min: 0,
        max: 30000,
        step: 500,
        defaultValue: 8000,
      ),
      MiniSimInput(
        key: 'daily_inflow',
        label: 'Ежедневные поступления от продаж',
        unit: 'Br/день',
        min: 500,
        max: 3000,
        step: 50,
        defaultValue: 1200,
      ),
      MiniSimInput(
        key: 'overdraft_limit',
        label: 'Лимит овердрафта',
        unit: 'Br',
        min: 0,
        max: 20000,
        step: 1000,
        defaultValue: 10000,
      ),
    ],
    outputs: const [
      MiniSimOutput(
        key: 'min_cash',
        label: 'Минимальный остаток денег',
        unit: 'Br',
        formulaId: 'F201',
      ),
      MiniSimOutput(
        key: 'max_gap',
        label: 'Максимальный кассовый разрыв',
        unit: 'Br',
        formulaId: 'F214',
      ),
      MiniSimOutput(
        key: 'ending_cash',
        label: 'Остаток на конец месяца (день 30)',
        unit: 'Br',
        formulaId: 'F201',
      ),
    ],
    calculate: (inputs) {
      final startCash = Money.fromByn(inputs['start_cash'] ?? 8000);
      final dailyInflow = Money.fromByn(inputs['daily_inflow'] ?? 1200);

      // Модель платежей месяца:
      // День 5: зарплата, налоги, кредит, аренда (~15 311 Br)
      // День 15: коммуналка (~1 320 Br)
      // День 20: аванс (~4 560 Br)
      // День 22: налоги (~4 000 Br)
      final dailyFlows = <({Money inflow, Money outflow})>[];
      for (var day = 1; day <= 30; day++) {
        var outflow = Money.zero;
        if (day == 5) outflow = Money.fromByn(15311);
        if (day == 15) outflow = Money.fromByn(1320);
        if (day == 20) outflow = Money.fromByn(4560);
        if (day == 22) outflow = Money.fromByn(4000);
        dailyFlows.add((inflow: dailyInflow, outflow: outflow));
      }

      final gapForecast = forecastCashGap(
        startingCash: startCash,
        dailyCashFlows: dailyFlows,
      );

      return {
        'min_cash': FormulaResult.value(gapForecast.lowestBalance),
        'max_gap': FormulaResult.value(gapForecast.maximumShortfall),
        'ending_cash': FormulaResult.value(gapForecast.endingBalance),
      };
    },
    conclusions: [
      MiniSimConclusion(
        condition: (inputs, outputs) {
          final maxGap = outputs['max_gap']?.valueOrNull as Money?;
          final overdraftLimit = Money.fromByn(
            inputs['overdraft_limit'] ?? 10000,
          );
          return maxGap != null && maxGap > overdraftLimit;
        },
        textBuilder: (inputs, outputs) {
          final maxGap = outputs['max_gap']?.valueOrNull as Money?;
          final gapStr = maxGap != null ? formatMoney(maxGap) : '0 Br';
          return 'Кассовый разрыв ($gapStr) превышает лимит овердрафта: платежи будут заблокированы.';
        },
      ),
      MiniSimConclusion(
        condition: (inputs, outputs) {
          final maxGap = outputs['max_gap']?.valueOrNull as Money?;
          return maxGap != null && maxGap > Money.zero;
        },
        textBuilder: (inputs, outputs) {
          final maxGap = outputs['max_gap']?.valueOrNull as Money?;
          final gapStr = maxGap != null ? formatMoney(maxGap) : '0 Br';
          return 'Разрыв $gapStr успешно закрывается овердрафтом. Проценты составят небольшую сумму.';
        },
      ),
      MiniSimConclusion(
        condition: (inputs, outputs) => true,
        textBuilder: (inputs, outputs) {
          final minCash = outputs['min_cash']?.valueOrNull as Money?;
          final cashStr = minCash != null ? formatMoney(minCash) : '0 Br';
          return 'Денег хватает на все обязательства. Минимальный остаток месяца: $cashStr.';
        },
      ),
    ],
    edgeCases: [
      MiniSimEdgeCase(
        condition: (inputs) => (inputs['daily_inflow'] ?? 1200) < 0,
        message: 'Поступления не могут быть отрицательными.',
      ),
    ],
  ),

  // 9. L09: Инвестиции (ms_npv)
  MiniSimDefinition(
    id: 'ms_npv',
    lessonId: 'L09_investments',
    title: 'Инвестиции: окупаемость и NPV',
    subtitle:
        'Рассчитайте простой срок окупаемости, дисконтированный доход и индекс доходности',
    inputs: const [
      MiniSimInput(
        key: 'I0',
        label: 'I₀ — начальные инвестиции',
        unit: 'Br',
        min: 1000,
        max: 100000,
        step: 500,
        defaultValue: 12000,
      ),
      MiniSimInput(
        key: 'CF',
        label: 'CF — ежегодный чистый поток',
        unit: 'Br/год',
        min: 0,
        max: 50000,
        step: 100,
        defaultValue: 3600,
      ),
      MiniSimInput(
        key: 'r',
        label: 'r — ставка дисконтирования',
        unit: '%',
        min: 0,
        max: 30,
        step: 0.5,
        defaultValue: 14,
      ),
      MiniSimInput(
        key: 'T',
        label: 'T — срок проекта',
        unit: 'лет',
        min: 1,
        max: 15,
        step: 1,
        defaultValue: 5,
      ),
    ],
    outputs: const [
      MiniSimOutput(
        key: 'simple_payback',
        label: 'Простая окупаемость',
        unit: 'лет',
        formulaId: 'F178',
      ),
      MiniSimOutput(
        key: 'npv',
        label: 'Чистый дисконтированный доход (NPV)',
        unit: 'Br',
        formulaId: 'F173',
      ),
      MiniSimOutput(
        key: 'pi',
        label: 'Индекс доходности (PI)',
        unit: '',
        formulaId: 'F177',
      ),
      MiniSimOutput(
        key: 'discounted_payback',
        label: 'Дисконтированная окупаемость',
        unit: 'лет',
        formulaId: 'F179',
      ),
    ],
    calculate: (inputs) {
      final i0 = Money.fromByn(inputs['I0'] ?? 12000);
      final cf = Money.fromByn(inputs['CF'] ?? 3600);
      final rPercent = inputs['r'] ?? 14.0;
      final t = (inputs['T'] ?? 5).round();

      if (cf <= Money.zero) {
        return {
          'simple_payback': const FormulaResult.undefined(
            'Окупаемость не наступает: CF ≤ 0',
          ),
          'npv': FormulaResult.value(-i0),
          'pi': const FormulaResult.undefined(
            'Индекс доходности не определяется: доход = 0',
          ),
          'discounted_payback': const FormulaResult.undefined(
            'Окупаемость не наступает: CF ≤ 0',
          ),
        };
      }
      if (i0 <= Money.zero) {
        return {
          'simple_payback': const FormulaResult.value(0.0),
          'npv': const FormulaResult.undefined('Инвестиции I0 ≤ 0'),
          'pi': const FormulaResult.undefined(
            'Индекс доходности не определяется: нет инвестиций',
          ),
          'discounted_payback': const FormulaResult.value(0.0),
        };
      }

      final rate = rPercent / 100.0;
      final flows = List<Money>.filled(t, cf);

      final simplePb = simplePaybackPeriod(
        initialInvestment: i0,
        annualCashFlow: cf,
      );
      final npvRes = netPresentValue(
        initialInvestment: i0,
        cashFlows: flows,
        discountRate: rate,
      );
      final piRes = profitabilityIndex(
        initialInvestment: i0,
        cashFlows: flows,
        discountRate: rate,
      );
      final discPb = paybackPeriod(
        initialInvestment: i0,
        cashFlows: flows,
        discountRate: rate,
      );

      return {
        'simple_payback': simplePb,
        'npv': npvRes,
        'pi': piRes,
        'discounted_payback': discPb,
      };
    },
    conclusions: [
      MiniSimConclusion(
        condition: (inputs, outputs) {
          final npv = outputs['npv']?.valueOrNull as Money?;
          return npv != null && npv > Money.zero;
        },
        textBuilder: (inputs, outputs) {
          final npv = outputs['npv']?.valueOrNull as Money?;
          final r = inputs['r'] ?? 14.0;
          final npvStr = npv != null ? formatMoney(npv) : '0 Br';
          return 'Проект окупает вложения и приносит сверх требуемой ставки $r% ещё $npvStr чистой приведённой стоимости.';
        },
      ),
      MiniSimConclusion(
        condition: (inputs, outputs) {
          final npv = outputs['npv']?.valueOrNull as Money?;
          return npv != null && npv < Money.zero;
        },
        textBuilder: (inputs, outputs) {
          final npv = outputs['npv']?.valueOrNull as Money?;
          final r = inputs['r'] ?? 14.0;
          final npvStr = npv != null ? formatMoney(npv.abs()) : '0 Br';
          return 'При ставке $r% проект не окупается: дисконтированные поступления меньше вложений на $npvStr.';
        },
      ),
      MiniSimConclusion(
        condition: (inputs, outputs) => true,
        textBuilder: (inputs, outputs) =>
            'Оцените показатели окупаемости и влияние ставки дисконтирования на инвестиционную привлекательность.',
      ),
    ],
    edgeCases: [
      MiniSimEdgeCase(
        condition: (inputs) => (inputs['CF'] ?? 3600) <= 0,
        message:
            'Окупаемость не наступает: проект не генерирует положительного денежного потока (CF ≤ 0).',
      ),
      MiniSimEdgeCase(
        condition: (inputs) => (inputs['I0'] ?? 12000) <= 0,
        message:
            'Индекс доходности не определяется: нет начальных инвестиций (I₀ ≤ 0).',
      ),
    ],
  ),
];

// ==========================================================================
// B02: Раздел 5 Производство и Stage 2
// ==========================================================================

final List<MiniSimDefinition> kStage2MiniSims = [
  // 10. Урок 5.2: Мощность и узкие места (ms_bottleneck)
  MiniSimDefinition(
    id: 'ms_bottleneck',
    lessonId: '5.2',
    title: 'Узкие места печи и пекарей',
    subtitle: 'Определите узкий ресурс пекарни и оптимизируйте ассортимент',
    inputs: const [
      MiniSimInput(
        key: 'oven_limit',
        label: 'Мощность печи в день',
        unit: 'печ. ед.',
        min: 200,
        max: 900,
        step: 10,
        defaultValue: 660,
        fromEnterpriseField: 'oven_capacity',
      ),
      MiniSimInput(
        key: 'baker_minutes',
        label: 'Фонд времени пекарей',
        unit: 'мин/день',
        min: 600,
        max: 2000,
        step: 10,
        defaultValue: 1320,
        fromEnterpriseField: 'baker_minutes',
      ),
      MiniSimInput(
        key: 'q_baton',
        label: 'План: Батон нарезной',
        unit: 'шт.',
        min: 0,
        max: 500,
        step: 5,
        defaultValue: 295,
      ),
      MiniSimInput(
        key: 'q_bun',
        label: 'План: Булочка с маком',
        unit: 'шт.',
        min: 0,
        max: 500,
        step: 5,
        defaultValue: 250,
      ),
      MiniSimInput(
        key: 'q_croissant',
        label: 'План: Круассан',
        unit: 'шт.',
        min: 0,
        max: 300,
        step: 5,
        defaultValue: 105,
      ),
    ],
    outputs: const [
      MiniSimOutput(
        key: 'oven_util',
        label: 'Загрузка печи',
        unit: '%',
        formulaId: 'F018',
      ),
      MiniSimOutput(
        key: 'baker_util',
        label: 'Загрузка пекарей',
        unit: '%',
        formulaId: 'F018',
      ),
      MiniSimOutput(
        key: 'daily_margin',
        label: 'Маржинальный доход',
        unit: 'Br',
        formulaId: 'F156',
      ),
      MiniSimOutput(
        key: 'used_oven',
        label: 'Потребность печи',
        unit: 'печ. ед.',
        formulaId: 'F018',
      ),
      MiniSimOutput(
        key: 'used_baker',
        label: 'Потребность пекарей',
        unit: 'мин',
        formulaId: 'F192',
      ),
    ],
    calculate: (Map<String, double> inputs) {
      final ovenLimit = inputs['oven_limit'] ?? 660.0;
      final bakerLimit = inputs['baker_minutes'] ?? 1320.0;
      final qBaton = inputs['q_baton'] ?? 295.0;
      final qBun = inputs['q_bun'] ?? 250.0;
      final qCroissant = inputs['q_croissant'] ?? 105.0;

      final usedOven = qBaton * 1.0 + qBun * 0.4 + qCroissant * 0.5;
      final usedBaker = qBaton * 1.2 + qBun * 1.5 + qCroissant * 3.0;

      final ovenUtilRes = capacityUtilizationRate(
        actualOutput: usedOven,
        averageCapacity: ovenLimit,
      );
      final bakerUtilRes = capacityUtilizationRate(
        actualOutput: usedBaker,
        averageCapacity: bakerLimit,
      );

      final totalMarginByn = qBaton * 1.319 + qBun * 1.038 + qCroissant * 2.516;
      final dailyMargin = Money.fromByn(totalMarginByn);

      return {
        'used_oven': FormulaResult.value(usedOven),
        'used_baker': FormulaResult.value(usedBaker),
        'oven_util': ovenUtilRes.map((r) => r * 100.0),
        'baker_util': bakerUtilRes.map((r) => r * 100.0),
        'daily_margin': FormulaResult.value(dailyMargin),
      };
    },
    conclusions: [
      MiniSimConclusion(
        condition: (inputs, outputs) {
          final bUtil = outputs['baker_util']?.valueOrNull as double?;
          final oUtil = outputs['oven_util']?.valueOrNull as double?;
          return bUtil != null && oUtil != null && bUtil > oUtil;
        },
        textBuilder: (inputs, outputs) =>
            'Пекари загружены сильнее печи: узким местом пекарни является труд. При дефиците времени батоны дают максимальную отдачу маржи на минуту труда (1,10 Br/мин против 0,84 Br/мин у круассана).',
      ),
      MiniSimConclusion(
        condition: (inputs, outputs) {
          final bUtil = outputs['baker_util']?.valueOrNull as double?;
          final oUtil = outputs['oven_util']?.valueOrNull as double?;
          return bUtil != null && oUtil != null && oUtil > bUtil;
        },
        textBuilder: (inputs, outputs) =>
            'Печь загружена сильнее труда: узким местом является печь. В первую очередь выгоднее печь круассаны (5,03 Br на печную единицу) и булочки (2,60 Br/ед.).',
      ),
      MiniSimConclusion(
        condition: (inputs, outputs) => true,
        textBuilder: (inputs, outputs) =>
            'Сопоставляйте загрузку оборудования и труда, чтобы не допускать перегрузки узкого звена.',
      ),
    ],
    edgeCases: [
      MiniSimEdgeCase(
        condition: (inputs) =>
            (inputs['oven_limit'] ?? 660) <= 0 ||
            (inputs['baker_minutes'] ?? 1320) <= 0,
        message:
            'Мощность печи и фонд времени пекарей должны быть строго больше 0.',
      ),
      MiniSimEdgeCase(
        condition: (inputs) {
          final ovenLimit = inputs['oven_limit'] ?? 660.0;
          final usedOven =
              (inputs['q_baton'] ?? 295.0) * 1.0 +
              (inputs['q_bun'] ?? 250.0) * 0.4 +
              (inputs['q_croissant'] ?? 105.0) * 0.5;
          return usedOven > ovenLimit;
        },
        message:
            'Превышена мощность печи! Фактический выпуск будет ограничен оборудованием.',
      ),
      MiniSimEdgeCase(
        condition: (inputs) {
          final bakerLimit = inputs['baker_minutes'] ?? 1320.0;
          final usedBaker =
              (inputs['q_baton'] ?? 295.0) * 1.2 +
              (inputs['q_bun'] ?? 250.0) * 1.5 +
              (inputs['q_croissant'] ?? 105.0) * 3.0;
          return usedBaker > bakerLimit;
        },
        message:
            'Превышен фонд времени пекарей! Фактический выпуск будет ограничен трудом.',
      ),
    ],
  ),

  // 11. Урок 5.3: Материальные ресурсы и материалоотдача (ms_materials)
  MiniSimDefinition(
    id: 'ms_materials',
    lessonId: '5.3',
    title: 'Нормы расхода и материалоотдача',
    subtitle:
        'Влияние норм расхода и цен сырья на материалоотдачу и прибыль пекарни',
    inputs: const [
      MiniSimInput(
        key: 'revenue',
        label: 'Выручка без НДС в месяц',
        unit: 'Br',
        min: 20000,
        max: 60000,
        step: 500,
        defaultValue: 36535,
        fromEnterpriseField: 'monthly_revenue_net',
      ),
      MiniSimInput(
        key: 'mat_costs',
        label: 'Материальные затраты в месяц',
        unit: 'Br',
        min: 5000,
        max: 25000,
        step: 100,
        defaultValue: 10455,
        fromEnterpriseField: 'monthly_material_costs',
      ),
      MiniSimInput(
        key: 'profit',
        label: 'Прибыль от реализации в месяц',
        unit: 'Br',
        min: 0,
        max: 15000,
        step: 100,
        defaultValue: 3687,
        fromEnterpriseField: 'monthly_operating_profit',
      ),
      MiniSimInput(
        key: 'norm_change_pct',
        label: 'Изменение норм расхода сырья',
        unit: '%',
        min: -15,
        max: 15,
        step: 1,
        defaultValue: 0,
      ),
    ],
    outputs: const [
      MiniSimOutput(
        key: 'mo',
        label: 'Материалоотдача (МО)',
        unit: 'Br/Br',
        formulaId: 'F_material_productivity',
      ),
      MiniSimOutput(
        key: 'me',
        label: 'Материалоёмкость (МЕ)',
        unit: 'Br/Br',
        formulaId: 'F_material_intensity',
      ),
      MiniSimOutput(
        key: 'romc',
        label: 'Рентабельность МЗ',
        unit: '%',
        formulaId: 'F_return_on_material_costs',
      ),
      MiniSimOutput(
        key: 'adjusted_profit',
        label: 'Прибыль от реализации',
        unit: 'Br',
        formulaId: 'F160',
      ),
      MiniSimOutput(
        key: 'adjusted_mat_costs',
        label: 'Материальные затраты',
        unit: 'Br',
        formulaId: 'F143',
      ),
    ],
    calculate: (Map<String, double> inputs) {
      final revByn = inputs['revenue'] ?? 36535.0;
      final baseMatByn = inputs['mat_costs'] ?? 10455.0;
      final baseProfitByn = inputs['profit'] ?? 3687.0;
      final normChange = inputs['norm_change_pct'] ?? 0.0;

      final adjustedMatByn = baseMatByn * (1.0 + normChange / 100.0);
      final deltaCosts = adjustedMatByn - baseMatByn;
      final adjustedProfitByn = baseProfitByn - deltaCosts;

      final revMoney = Money.fromByn(revByn);
      final matMoney = Money.fromByn(adjustedMatByn);
      final profitMoney = Money.fromByn(adjustedProfitByn);

      final moRes = materialProductivity(
        revenue: revMoney,
        materialCosts: matMoney,
      );
      final meRes = materialIntensity(
        materialCosts: matMoney,
        revenue: revMoney,
      );
      final romcRes = returnOnMaterialCosts(
        profit: profitMoney,
        materialCosts: matMoney,
      );

      return {
        'adjusted_mat_costs': FormulaResult.value(matMoney),
        'adjusted_profit': FormulaResult.value(profitMoney),
        'mo': moRes,
        'me': meRes,
        'romc': romcRes,
      };
    },
    conclusions: [
      MiniSimConclusion(
        condition: (inputs, outputs) =>
            (inputs['norm_change_pct'] ?? 0.0) < -0.01,
        textBuilder: (inputs, outputs) {
          final normChange = (inputs['norm_change_pct'] ?? 0.0).abs();
          return 'Экономия сырья: снижение норм расхода на ${normChange.toStringAsFixed(0)}% повышает материалоотдачу и увеличивает прибыль предприятия.';
        },
      ),
      MiniSimConclusion(
        condition: (inputs, outputs) =>
            (inputs['norm_change_pct'] ?? 0.0) > 0.01,
        textBuilder: (inputs, outputs) {
          final normChange = inputs['norm_change_pct'] ?? 0.0;
          return 'Перерасход сырья: рост норм расхода на ${normChange.toStringAsFixed(0)}% снижает материалоотдачу и напрямую уменьшает прибыль от реализации.';
        },
      ),
      MiniSimConclusion(
        condition: (inputs, outputs) => true,
        textBuilder: (inputs, outputs) =>
            'Материалоотдача и материалоёмкость отражают эффективность превращения сырья в готовую продукцию.',
      ),
    ],
    edgeCases: [
      MiniSimEdgeCase(
        condition: (inputs) =>
            (inputs['revenue'] ?? 36535) <= 0 ||
            (inputs['mat_costs'] ?? 10455) <= 0,
        message: 'Выручка и материальные затраты должны быть строго больше 0.',
      ),
    ],
  ),

  // ==========================================================================
  // B03: Раздел 3 Оборотные средства и закупки
  // ==========================================================================

  // 12. Урок 3.3: Калькулятор ROP и EOQ (ms_purchasing_rop_eoq)
  MiniSimDefinition(
    id: 'ms_purchasing_rop_eoq',
    lessonId: '3.3',
    title: 'Калькулятор точки заказа (ROP) и партии (EOQ)',
    subtitle:
        'Расчёт точки возобновления заказа, дней запаса и оптимальной партии сырья',
    inputs: const [
      MiniSimInput(
        key: 'daily_usage',
        label: 'Дневной расход сырья',
        unit: 'ед/день',
        min: 1,
        max: 1000,
        step: 1,
        defaultValue: 95.4,
        fromEnterpriseField: 'daily_consumption',
      ),
      MiniSimInput(
        key: 'lead_time',
        label: 'Срок поставки (Lead Time)',
        unit: 'дней',
        min: 1,
        max: 7,
        step: 1,
        defaultValue: 2,
      ),
      MiniSimInput(
        key: 'safety_days',
        label: 'Страховой запас',
        unit: 'дней',
        min: 0,
        max: 5,
        step: 1,
        defaultValue: 2,
      ),
      MiniSimInput(
        key: 'order_cost',
        label: 'Затраты на размещение заказа (S)',
        unit: 'Br',
        min: 5,
        max: 200,
        step: 5,
        defaultValue: 40,
      ),
      MiniSimInput(
        key: 'holding_cost',
        label: 'Затраты на хранение 1 ед. за мес. (H)',
        unit: 'Br/ед.',
        min: 0.10,
        max: 5.0,
        step: 0.05,
        defaultValue: 0.40,
      ),
      MiniSimInput(
        key: 'current_stock',
        label: 'Текущий фактический остаток',
        unit: 'ед.',
        min: 0,
        max: 3000,
        step: 10,
        defaultValue: 400,
      ),
    ],
    outputs: const [
      MiniSimOutput(
        key: 'rop',
        label: 'Точка заказа (ROP)',
        unit: 'ед.',
        formulaId: 'F_reorder_point',
      ),
      MiniSimOutput(
        key: 'days_left',
        label: 'Дней запаса на складе',
        unit: 'дней',
        formulaId: 'F_days_left',
      ),
      MiniSimOutput(
        key: 'eoq',
        label: 'Оптимальная партия (EOQ)',
        unit: 'ед.',
        formulaId: 'F_economic_order_quantity',
      ),
      MiniSimOutput(
        key: 'order_interval_days',
        label: 'Периодичность заказов',
        unit: 'дней',
        formulaId: 'F_order_interval',
      ),
    ],
    calculate: (Map<String, double> inputs) {
      final d = inputs['daily_usage'] ?? 95.4;
      final l = inputs['lead_time'] ?? 2.0;
      final sDays = inputs['safety_days'] ?? 2.0;
      final orderCostByn = inputs['order_cost'] ?? 40.0;
      final holdingCostByn = inputs['holding_cost'] ?? 0.40;
      final currentStock = inputs['current_stock'] ?? 400.0;

      final periodDemand = d * 30.0;

      final ropRes = reorderPoint(
        dailyConsumption: d,
        leadTimeDays: l,
        safetyStockDays: sDays,
      );
      final eoqRes = economicOrderQuantity(
        periodDemand: periodDemand,
        orderCost: Money.fromByn(orderCostByn),
        holdingCostPerUnit: Money.fromByn(holdingCostByn),
      );

      final daysLeft = d > 0 ? (currentStock / d) : 0.0;
      final eoqVal = eoqRes.valueOrNull ?? 0.0;
      final orderInterval = (d > 0 && eoqVal > 0) ? (eoqVal / d) : 0.0;

      return {
        'rop': ropRes,
        'days_left': FormulaResult.value(daysLeft),
        'eoq': eoqRes,
        'order_interval_days': FormulaResult.value(orderInterval),
      };
    },
    conclusions: [
      MiniSimConclusion(
        condition: (inputs, outputs) {
          final stock = inputs['current_stock'] ?? 400.0;
          final rop = outputs['rop']?.valueOrNull as double?;
          return rop != null && stock <= rop;
        },
        textBuilder: (inputs, outputs) {
          final stock = inputs['current_stock'] ?? 400.0;
          final rop = (outputs['rop']?.valueOrNull as double?) ?? 0.0;
          return 'Внимание: остаток на складе (${stock.toStringAsFixed(0)} ед.) ниже или равен точке заказа ROP (${rop.toStringAsFixed(0)} ед.)! Срочно оформите заказ поставщику, пока не наступил простой.';
        },
      ),
      MiniSimConclusion(
        condition: (inputs, outputs) {
          final stock = inputs['current_stock'] ?? 400.0;
          final rop = outputs['rop']?.valueOrNull as double?;
          return rop != null && stock > rop;
        },
        textBuilder: (inputs, outputs) {
          final days = (outputs['days_left']?.valueOrNull as double?) ?? 0.0;
          return 'Запас на складе в норме: текущего остатка хватит примерно на ${days.toStringAsFixed(1)} дн. Заказ пока оформлять не требуется.';
        },
      ),
      MiniSimConclusion(
        condition: (inputs, outputs) => true,
        textBuilder: (inputs, outputs) =>
            'Точка заказа (ROP) гарантирует непрерывность производства, а формула Уилсона (EOQ) минимизирует совокупные расходы на заказ и хранение.',
      ),
    ],
    edgeCases: [
      MiniSimEdgeCase(
        condition: (inputs) =>
            (inputs['daily_usage'] ?? 95.4) <= 0 ||
            (inputs['order_cost'] ?? 40) <= 0 ||
            (inputs['holding_cost'] ?? 0.4) <= 0,
        message:
            'Дневной расход и затраты на заказ и хранение должны быть строго больше 0.',
      ),
    ],
  ),

  // ==========================================================================
  // B04: Разделы 6-7 Затраты и ценообразование
  // ==========================================================================

  // 13. Урок 6.3: Факторы снижения себестоимости (ms_cost_factors)
  MiniSimDefinition(
    id: 'ms_cost_factors',
    lessonId: '6.3',
    title: 'Факторы снижения себестоимости',
    subtitle:
        'Оценка влияния норм сырья, цен и производительности труда на себестоимость',
    inputs: const [
      MiniSimInput(
        key: 'norm_idx',
        label: 'Индекс норм расхода сырья (I_нр)',
        unit: 'коэфф.',
        min: 0.85,
        max: 1.15,
        step: 0.01,
        defaultValue: 0.95,
      ),
      MiniSimInput(
        key: 'price_idx',
        label: 'Индекс цен сырья (I_ц)',
        unit: 'коэфф.',
        min: 0.85,
        max: 1.30,
        step: 0.01,
        defaultValue: 1.03,
      ),
      MiniSimInput(
        key: 'mat_share',
        label: 'Доля сырья в затратах (d_м)',
        unit: 'доля',
        min: 0.10,
        max: 0.60,
        step: 0.01,
        defaultValue: 0.32,
      ),
      MiniSimInput(
        key: 'wage_idx',
        label: 'Индекс роста зарплаты (I_зп)',
        unit: 'коэфф.',
        min: 0.90,
        max: 1.30,
        step: 0.01,
        defaultValue: 1.10,
      ),
      MiniSimInput(
        key: 'prod_idx',
        label: 'Индекс производительности (I_пт)',
        unit: 'коэфф.',
        min: 0.85,
        max: 1.30,
        step: 0.01,
        defaultValue: 1.15,
      ),
      MiniSimInput(
        key: 'labor_share',
        label: 'Доля ФОТ со взносами (d_зп)',
        unit: 'доля',
        min: 0.20,
        max: 0.65,
        step: 0.01,
        defaultValue: 0.47,
      ),
    ],
    outputs: const [
      MiniSimOutput(
        key: 'mat_effect_pct',
        label: 'Эффект норм и цен сырья',
        unit: '%',
        formulaId: 'F_factor_mat',
      ),
      MiniSimOutput(
        key: 'labor_effect_pct',
        label: 'Эффект выработки и зарплаты',
        unit: '%',
        formulaId: 'F_factor_labor',
      ),
      MiniSimOutput(
        key: 'total_effect_pct',
        label: 'Совокупное снижение затрат',
        unit: '%',
        formulaId: 'F_total_cost_reduction',
      ),
    ],
    calculate: (Map<String, double> inputs) {
      final normIdx = inputs['norm_idx'] ?? 0.95;
      final priceIdx = inputs['price_idx'] ?? 1.03;
      final matShare = inputs['mat_share'] ?? 0.32;
      final wageIdx = inputs['wage_idx'] ?? 1.10;
      final prodIdx = inputs['prod_idx'] ?? 1.15;
      final laborShare = inputs['labor_share'] ?? 0.47;

      final matRes = costReductionFromMaterialsPercent(
        normIndex: normIdx,
        priceIndex: priceIdx,
        materialCostShare: matShare,
      );
      final laborRes = costReductionFromLaborPercent(
        wageIndex: wageIdx,
        productivityIndex: prodIdx,
        laborCostShare: laborShare,
      );

      final matVal = matRes.valueOrNull ?? 0.0;
      final laborVal = laborRes.valueOrNull ?? 0.0;
      final total = matVal + laborVal;

      return {
        'mat_effect_pct': matRes,
        'labor_effect_pct': laborRes,
        'total_effect_pct': FormulaResult.value(total),
      };
    },
    conclusions: [
      MiniSimConclusion(
        condition: (inputs, outputs) {
          final total = outputs['total_effect_pct']?.valueOrNull as double?;
          return total != null && total > 0.05;
        },
        textBuilder: (inputs, outputs) {
          final total =
              (outputs['total_effect_pct']?.valueOrNull as double?) ?? 0.0;
          return 'Экономия затрат: себестоимость снижается на ${total.toStringAsFixed(2)}%. Превышение роста производительности труда над зарплатой и бережливость по сырью повышают прибыль.';
        },
      ),
      MiniSimConclusion(
        condition: (inputs, outputs) {
          final total = outputs['total_effect_pct']?.valueOrNull as double?;
          return total != null && total < -0.05;
        },
        textBuilder: (inputs, outputs) {
          final total =
              (outputs['total_effect_pct']?.valueOrNull as double?) ?? 0.0;
          return 'Рост себестоимости: издержки увеличиваются на ${(-total).toStringAsFixed(2)}%. Опережающий рост зарплат или цен поставщиков требует пересмотра отпускных цен.';
        },
      ),
      MiniSimConclusion(
        condition: (inputs, outputs) => true,
        textBuilder: (inputs, outputs) =>
            'Факторный анализ показывает вклад каждого производственного фактора в изменение себестоимости.',
      ),
    ],
    edgeCases: [
      MiniSimEdgeCase(
        condition: (inputs) =>
            (inputs['prod_idx'] ?? 1.15) <= 0 ||
            (inputs['mat_share'] ?? 0.32) < 0 ||
            (inputs['labor_share'] ?? 0.47) < 0,
        message: 'Индексы и доли затрат должны быть положительными числами.',
      ),
    ],
  ),

  // 14. Урок 7.1: Калькулятор наценки, маржи и НДС (ms_pricing_markup)
  MiniSimDefinition(
    id: 'ms_pricing_markup',
    lessonId: '7.1',
    title: 'Калькулятор наценки, маржи и НДС',
    subtitle:
        'Расчёт цены без НДС, суммы налога, цены на полке и коэффициента маржи',
    inputs: const [
      MiniSimInput(
        key: 'unit_cost',
        label: 'Прямые затраты на шт. (v)',
        unit: 'Br',
        min: 0.20,
        max: 2.00,
        step: 0.01,
        defaultValue: 0.59,
      ),
      MiniSimInput(
        key: 'markup_pct',
        label: 'Торговая наценка',
        unit: '%',
        min: 20,
        max: 400,
        step: 5,
        defaultValue: 223,
      ),
      MiniSimInput(
        key: 'vat_rate',
        label: 'Ставка НДС (РБ)',
        unit: '%',
        min: 10,
        max: 20,
        step: 10,
        defaultValue: 10,
      ),
    ],
    outputs: const [
      MiniSimOutput(
        key: 'price_net',
        label: 'Цена без НДС',
        unit: 'Br',
        formulaId: 'F_cost_plus',
      ),
      MiniSimOutput(
        key: 'vat_amount',
        label: 'Сумма НДС',
        unit: 'Br',
        formulaId: 'F_vat',
      ),
      MiniSimOutput(
        key: 'price_gross',
        label: 'Цена на ценнике (с НДС)',
        unit: 'Br',
        formulaId: 'F_price_gross',
      ),
      MiniSimOutput(
        key: 'margin_pct',
        label: 'Маржинальность',
        unit: '%',
        formulaId: 'F_margin_pct',
      ),
    ],
    calculate: (Map<String, double> inputs) {
      final v = inputs['unit_cost'] ?? 0.59;
      final markup = inputs['markup_pct'] ?? 223.0;
      final vatRate = (inputs['vat_rate'] ?? 10.0).round();

      final costMoney = Money.fromByn(v);
      final priceNet = costPlusPrice(
        unitCost: costMoney,
        markupRate: markup / 100.0,
      );

      final vatAmount = priceNet.vatOnNet(vatRate * 100);
      final priceGross = priceNet + vatAmount;

      final marginPct = priceNet > Money.zero
          ? ((priceNet - costMoney).toByn() / priceNet.toByn() * 100.0)
          : 0.0;

      return {
        'price_net': FormulaResult.value(priceNet),
        'vat_amount': FormulaResult.value(vatAmount),
        'price_gross': FormulaResult.value(priceGross),
        'margin_pct': FormulaResult.value(marginPct),
      };
    },
    conclusions: [
      MiniSimConclusion(
        condition: (inputs, outputs) => true,
        textBuilder: (inputs, outputs) {
          final markup = inputs['markup_pct'] ?? 223.0;
          final margin = (outputs['margin_pct']?.valueOrNull as double?) ?? 0.0;
          final pGross =
              (outputs['price_gross']?.valueOrNull as Money?)?.toByn() ?? 0.0;
          return 'При наценке ${markup.toStringAsFixed(0)}% к себестоимости розничная цена на полке составит ${pGross.toStringAsFixed(2)} Br, а маржинальность в выручке — ${margin.toStringAsFixed(1)}%.';
        },
      ),
    ],
    edgeCases: [
      MiniSimEdgeCase(
        condition: (inputs) =>
            (inputs['unit_cost'] ?? 0.59) <= 0 ||
            (inputs['markup_pct'] ?? 223) < 0,
        message: 'Прямые затраты должны быть строго больше нуля.',
      ),
    ],
  ),

  // ==========================================================================
  // B05: Разделы 8-10 Налоги, баланс и кредиты
  // ==========================================================================

  // 15. Урок 10.2: Калькулятор аннуитетного кредита (ms_loan_annuity)
  MiniSimDefinition(
    id: 'ms_loan_annuity',
    lessonId: '10.2',
    title: 'Калькулятор аннуитетного кредита',
    subtitle:
        'Расчёт ежемесячного аннуитета, структуры платежей и итоговой переплаты',
    inputs: const [
      MiniSimInput(
        key: 'principal',
        label: 'Сумма кредита (S)',
        unit: 'Br',
        min: 5000,
        max: 100000,
        step: 1000,
        defaultValue: 30000,
      ),
      MiniSimInput(
        key: 'annual_rate',
        label: 'Годовая ставка',
        unit: '%',
        min: 6,
        max: 28,
        step: 0.5,
        defaultValue: 14,
      ),
      MiniSimInput(
        key: 'months',
        label: 'Срок кредита',
        unit: 'мес.',
        min: 6,
        max: 60,
        step: 6,
        defaultValue: 36,
      ),
    ],
    outputs: const [
      MiniSimOutput(
        key: 'monthly_payment',
        label: 'Ежемесячный аннуитет',
        unit: 'Br/мес',
        formulaId: 'F186',
      ),
      MiniSimOutput(
        key: 'total_paid',
        label: 'Всего выплат по кредиту',
        unit: 'Br',
        formulaId: 'F_total_paid',
      ),
      MiniSimOutput(
        key: 'total_interest',
        label: 'Суммарная переплата',
        unit: 'Br',
        formulaId: 'F_total_interest',
      ),
      MiniSimOutput(
        key: 'first_month_interest',
        label: 'Проценты в 1-й месяц',
        unit: 'Br',
        formulaId: 'F207',
      ),
    ],
    calculate: (Map<String, double> inputs) {
      final pByn = inputs['principal'] ?? 30000.0;
      final ratePct = inputs['annual_rate'] ?? 14.0;
      final months = (inputs['months'] ?? 36.0).round();

      final principal = Money.fromByn(pByn);
      final rate = ratePct / 100.0;

      final annuityRes = monthlyAnnuityPayment(
        principal: principal,
        annualInterestRate: rate,
        termMonths: months,
      );

      final annuityVal = annuityRes.valueOrNull ?? Money.zero;
      final totalPaid = annuityVal * months;
      final totalInterest = totalPaid > principal
          ? (totalPaid - principal)
          : Money.zero;
      final firstMonthInterest = Money.fromByn(pByn * (rate / 12.0));

      return {
        'monthly_payment': annuityRes,
        'total_paid': FormulaResult.value(totalPaid),
        'total_interest': FormulaResult.value(totalInterest),
        'first_month_interest': FormulaResult.value(firstMonthInterest),
      };
    },
    conclusions: [
      MiniSimConclusion(
        condition: (inputs, outputs) => true,
        textBuilder: (inputs, outputs) {
          final pByn = inputs['principal'] ?? 30000.0;
          final ratePct = inputs['annual_rate'] ?? 14.0;
          final months = (inputs['months'] ?? 36.0).round();
          final annuity =
              (outputs['monthly_payment']?.valueOrNull as Money?)?.toByn() ??
              0.0;
          final interest =
              (outputs['total_interest']?.valueOrNull as Money?)?.toByn() ??
              0.0;
          return 'При кредите ${pByn.toStringAsFixed(0)} Br под ${ratePct.toStringAsFixed(1)}% годовых на $months мес. ежемесячный платёж составляет ${annuity.toStringAsFixed(2)} Br, а суммарная переплата — ${interest.toStringAsFixed(2)} Br.';
        },
      ),
    ],
    edgeCases: [
      MiniSimEdgeCase(
        condition: (inputs) =>
            (inputs['principal'] ?? 30000) <= 0 ||
            (inputs['annual_rate'] ?? 14) <= 0 ||
            (inputs['months'] ?? 36) <= 0,
        message: 'Сумма, ставка и срок кредита должны быть строго больше нуля.',
      ),
    ],
  ),

  // 6. Урок 2.3: Экономика планового ТО оборудования (ms_equipment_to)
  MiniSimDefinition(
    id: 'ms_equipment_to',
    lessonId: '2.3',
    title: 'Экономика планового ТО оборудования',
    subtitle:
        'Сравните регулярные затраты на ТО с риском поломки, ремонта и простоя',
    inputs: const [
      MiniSimInput(
        key: 'to_monthly',
        label: 'Затраты на ТО в месяц',
        unit: 'Br',
        min: 0,
        max: 600,
        step: 50,
        defaultValue: 200,
      ),
      MiniSimInput(
        key: 'breakdown_prob_pct',
        label: 'Вероятность поломки в год без ТО',
        unit: '%',
        min: 5,
        max: 95,
        step: 5,
        defaultValue: 60,
      ),
      MiniSimInput(
        key: 'repair_cost',
        label: 'Стоимость срочного ремонта',
        unit: 'Br',
        min: 500,
        max: 5000,
        step: 100,
        defaultValue: 1800,
      ),
      MiniSimInput(
        key: 'downtime_days',
        label: 'Дней простоя при поломке',
        unit: 'дней',
        min: 1,
        max: 7,
        step: 1,
        defaultValue: 2,
      ),
      MiniSimInput(
        key: 'daily_margin',
        label: 'Дневной маржинальный доход',
        unit: 'Br',
        min: 300,
        max: 1500,
        step: 50,
        defaultValue: 842,
      ),
    ],
    outputs: const [
      MiniSimOutput(
        key: 'annual_to_cost',
        label: 'Годовые затраты на ТО',
        unit: 'Br',
        formulaId: 'F_to_annual',
      ),
      MiniSimOutput(
        key: 'single_breakdown_loss',
        label: 'Ущерб от 1 поломки',
        unit: 'Br',
        formulaId: 'F_breakdown_loss',
      ),
      MiniSimOutput(
        key: 'expected_loss_no_to',
        label: 'Мат. ожидание потерь без ТО',
        unit: 'Br',
        formulaId: 'F_expected_loss',
      ),
      MiniSimOutput(
        key: 'to_net_benefit',
        label: 'Чистая выгода от ТО',
        unit: 'Br',
        formulaId: 'F_to_benefit',
      ),
    ],
    calculate: (Map<String, double> inputs) {
      final toMonthly = inputs['to_monthly'] ?? 200.0;
      final breakdownProbPct = inputs['breakdown_prob_pct'] ?? 60.0;
      final repairCost = inputs['repair_cost'] ?? 1800.0;
      final downtimeDays = (inputs['downtime_days'] ?? 2.0).round();
      final dailyMargin = inputs['daily_margin'] ?? 842.0;

      final annualToCost = Money.fromByn(toMonthly * 12.0);
      final downtimeMarginLoss = Money.fromByn(downtimeDays * dailyMargin);
      final singleBreakdownLoss =
          Money.fromByn(repairCost) + downtimeMarginLoss;
      final expectedLossNoTo = Money.fromByn(
        (breakdownProbPct / 100.0) * singleBreakdownLoss.toByn(),
      );
      final toNetBenefit = expectedLossNoTo - annualToCost;

      return {
        'annual_to_cost': FormulaResult.value(annualToCost),
        'single_breakdown_loss': FormulaResult.value(singleBreakdownLoss),
        'expected_loss_no_to': FormulaResult.value(expectedLossNoTo),
        'to_net_benefit': FormulaResult.value(toNetBenefit),
      };
    },
    conclusions: [
      MiniSimConclusion(
        condition: (inputs, outputs) => true,
        textBuilder: (inputs, outputs) {
          final toAnnual =
              (outputs['annual_to_cost']?.valueOrNull as Money?)?.toByn() ??
              0.0;
          final singleLoss =
              (outputs['single_breakdown_loss']?.valueOrNull as Money?)
                  ?.toByn() ??
              0.0;
          final expectedLoss =
              (outputs['expected_loss_no_to']?.valueOrNull as Money?)
                  ?.toByn() ??
              0.0;
          final benefit =
              (outputs['to_net_benefit']?.valueOrNull as Money?)?.toByn() ??
              0.0;
          final benefitText = benefit >= 0
              ? 'чистую выгоду ${benefit.toStringAsFixed(2)} Br в год'
              : 'переплату ${(-benefit).toStringAsFixed(2)} Br в год';
          return 'При годовом ТО ${toAnnual.toStringAsFixed(0)} Br ущерб от одной аварии составляет ${singleLoss.toStringAsFixed(2)} Br. Математическое ожидание потерь без ТО — ${expectedLoss.toStringAsFixed(2)} Br/год, поэтому регулярное обслуживание даёт $benefitText.';
        },
      ),
    ],
    edgeCases: [
      MiniSimEdgeCase(
        condition: (inputs) =>
            (inputs['breakdown_prob_pct'] ?? 60) <= 0 ||
            (inputs['repair_cost'] ?? 1800) <= 0 ||
            (inputs['downtime_days'] ?? 2) <= 0 ||
            (inputs['daily_margin'] ?? 842) <= 0,
        message:
            'Параметры ремонта, простоя и маржинального дохода должны быть строго больше нуля.',
      ),
    ],
  ),

  // 17. L12.3: Сценарный анализ «Что если» и стресс-тест (ms_scenario_whatif)
  MiniSimDefinition(
    id: 'ms_scenario_whatif',
    lessonId: '12.3',
    title: 'Сценарный анализ «Что если» и стресс-тест',
    subtitle:
        'Исследуйте устойчивость прибыли к одновременному изменению спроса, цен и затрат',
    inputs: const [
      MiniSimInput(
        key: 'demand_delta_pct',
        label: 'Δ спроса (объёма продаж)',
        unit: '%',
        min: -30.0,
        max: 30.0,
        step: 1.0,
        defaultValue: 0.0,
      ),
      MiniSimInput(
        key: 'price_delta_pct',
        label: 'Δ отпускных цен',
        unit: '%',
        min: -20.0,
        max: 20.0,
        step: 1.0,
        defaultValue: 0.0,
      ),
      MiniSimInput(
        key: 'raw_cost_delta_pct',
        label: 'Δ цен сырья (переменных затрат)',
        unit: '%',
        min: -20.0,
        max: 40.0,
        step: 1.0,
        defaultValue: 0.0,
      ),
      MiniSimInput(
        key: 'payroll_delta_pct',
        label: 'Δ постоянных затрат (ФОТ/аренда)',
        unit: '%',
        min: -10.0,
        max: 30.0,
        step: 1.0,
        defaultValue: 0.0,
      ),
    ],
    outputs: const [
      MiniSimOutput(
        key: 'new_revenue',
        label: 'Выручка (новая)',
        unit: 'Br',
        formulaId: 'F_whatif_revenue',
      ),
      MiniSimOutput(
        key: 'new_margin',
        label: 'Маржинальный доход',
        unit: 'Br',
        formulaId: 'F_whatif_margin',
      ),
      MiniSimOutput(
        key: 'new_operating_profit',
        label: 'Прибыль от реализации',
        unit: 'Br',
        formulaId: 'F_whatif_profit',
      ),
      MiniSimOutput(
        key: 'profit_delta_pct',
        label: 'Δ прибыли к базе',
        unit: '%',
        formulaId: 'F_whatif_delta_pct',
      ),
    ],
    calculate: (inputs) {
      final demandDelta = inputs['demand_delta_pct'] ?? 0.0;
      final priceDelta = inputs['price_delta_pct'] ?? 0.0;
      final rawCostDelta = inputs['raw_cost_delta_pct'] ?? 0.0;
      final payrollDelta = inputs['payroll_delta_pct'] ?? 0.0;

      const baseRevenue = 36535.0;
      const baseVariable = 10937.0;
      const baseFixed = 21911.0;
      const baseOperatingProfit = 3687.0;

      final demandFactor = 1.0 + (demandDelta / 100.0);
      final priceFactor = 1.0 + (priceDelta / 100.0);
      final rawCostFactor = 1.0 + (rawCostDelta / 100.0);
      final payrollFactor = 1.0 + (payrollDelta / 100.0);

      if (demandFactor < 0 ||
          priceFactor < 0 ||
          rawCostFactor < 0 ||
          payrollFactor < 0) {
        return {
          'new_revenue': const FormulaResult<Money>.undefined(
            'Коэффициент не может быть отрицательным',
          ),
          'new_margin': const FormulaResult<Money>.undefined(
            'Коэффициент не может быть отрицательным',
          ),
          'new_operating_profit': const FormulaResult<Money>.undefined(
            'Коэффициент не может быть отрицательным',
          ),
          'profit_delta_pct': const FormulaResult<double>.undefined(
            'Коэффициент не может быть отрицательным',
          ),
        };
      }

      final newRevByn = baseRevenue * demandFactor * priceFactor;
      final newVarByn = baseVariable * demandFactor * rawCostFactor;
      final newMarginByn = newRevByn - newVarByn;
      final newFixedByn = baseFixed * payrollFactor;
      final newProfitByn = newMarginByn - newFixedByn;
      final profitDeltaPct =
          ((newProfitByn - baseOperatingProfit) / baseOperatingProfit) * 100.0;

      return {
        'new_revenue': FormulaResult.value(Money.fromByn(newRevByn)),
        'new_margin': FormulaResult.value(Money.fromByn(newMarginByn)),
        'new_operating_profit': FormulaResult.value(
          Money.fromByn(newProfitByn),
        ),
        'profit_delta_pct': FormulaResult.value(profitDeltaPct),
      };
    },
    conclusions: [
      MiniSimConclusion(
        condition: (inputs, outputs) {
          final profitMoney =
              outputs['new_operating_profit']?.valueOrNull as Money?;
          return profitMoney != null && profitMoney.kopecks < 0;
        },
        textBuilder: (inputs, outputs) {
          final profit =
              (outputs['new_operating_profit']?.valueOrNull as Money?)
                  ?.toByn() ??
              0.0;
          return 'Критический сценарий: предприятие уходит в операционный убыток ${(-profit).toStringAsFixed(2)} Br/мес! Необходимы экстренные меры по защите ликвидности.';
        },
      ),
      MiniSimConclusion(
        condition: (inputs, outputs) {
          final profitMoney =
              outputs['new_operating_profit']?.valueOrNull as Money?;
          return profitMoney != null && profitMoney.kopecks >= 368700;
        },
        textBuilder: (inputs, outputs) {
          final profit =
              (outputs['new_operating_profit']?.valueOrNull as Money?)
                  ?.toByn() ??
              0.0;
          final delta =
              (outputs['profit_delta_pct']?.valueOrNull as double?) ?? 0.0;
          return 'Благоприятный сценарий: операционная прибыль увеличилась на +${delta.toStringAsFixed(1)}% до ${profit.toStringAsFixed(2)} Br/мес.';
        },
      ),
      MiniSimConclusion(
        condition: (inputs, outputs) {
          final profitMoney =
              outputs['new_operating_profit']?.valueOrNull as Money?;
          return profitMoney != null &&
              profitMoney.kopecks >= 0 &&
              profitMoney.kopecks < 368700;
        },
        textBuilder: (inputs, outputs) {
          final profit =
              (outputs['new_operating_profit']?.valueOrNull as Money?)
                  ?.toByn() ??
              0.0;
          final delta =
              (outputs['profit_delta_pct']?.valueOrNull as double?) ?? 0.0;
          return 'Стресс-сценарий: прибыль сократилась на ${(-delta).toStringAsFixed(1)}% до ${profit.toStringAsFixed(2)} Br/мес, но предприятие остаётся выше точки безубыточности.';
        },
      ),
    ],
    edgeCases: [
      MiniSimEdgeCase(
        condition: (inputs) =>
            (inputs['demand_delta_pct'] ?? 0) < -100 ||
            (inputs['price_delta_pct'] ?? 0) < -100 ||
            (inputs['raw_cost_delta_pct'] ?? 0) < -100 ||
            (inputs['payroll_delta_pct'] ?? 0) < -100,
        message:
            'Падение параметров более чем на 100% экономически невозможно.',
      ),
    ],
  ),

  // 18. Урок 8.4: Виды рентабельности, модель Дюпона и рычаг (ms_profitability_dupont)
  MiniSimDefinition(
    id: 'ms_profitability_dupont',
    lessonId: '8.4',
    title: 'Виды рентабельности, модель Дюпона и рычаг',
    subtitle:
        'Исследуйте связь ROS, Rпрод, ROA, ROE и эффекта финансового рычага на данных пекарни',
    inputs: const [
      MiniSimInput(
        key: 'revenue',
        label: 'Годовая выручка без НДС (В)',
        unit: 'Br',
        min: 100000,
        max: 900000,
        step: 10000,
        defaultValue: 438420,
      ),
      MiniSimInput(
        key: 'full_cost',
        label: 'Годовая полная себестоимость',
        unit: 'Br',
        min: 80000,
        max: 850000,
        step: 10000,
        defaultValue: 394176,
      ),
      MiniSimInput(
        key: 'fixed_assets',
        label: 'Среднегодовые ОС (Фср)',
        unit: 'Br',
        min: 20000,
        max: 200000,
        step: 5000,
        defaultValue: 65000,
      ),
      MiniSimInput(
        key: 'working_capital',
        label: 'Средние ОбС (ОбСср)',
        unit: 'Br',
        min: 5000,
        max: 100000,
        step: 5000,
        defaultValue: 20000,
      ),
      MiniSimInput(
        key: 'debt',
        label: 'Заёмный капитал (кредит)',
        unit: 'Br',
        min: 0,
        max: 150000,
        step: 5000,
        defaultValue: 30000,
      ),
      MiniSimInput(
        key: 'interest_rate',
        label: 'Ставка кредита',
        unit: '%',
        min: 5,
        max: 30,
        step: 1,
        defaultValue: 14,
      ),
    ],
    outputs: const [
      MiniSimOutput(
        key: 'ros_op',
        label: 'Операционная ROS',
        unit: '%',
        formulaId: 'F163',
      ),
      MiniSimOutput(
        key: 'r_prod',
        label: 'Рентабельность продукции Rпрод',
        unit: '%',
        formulaId: 'F_rprod',
      ),
      MiniSimOutput(
        key: 'r_pf',
        label: 'Рентабельность произв. фондов Rпф',
        unit: '%',
        formulaId: 'F166',
      ),
      MiniSimOutput(
        key: 'roa',
        label: 'Рентабельность активов ROA',
        unit: '%',
        formulaId: 'F164',
      ),
      MiniSimOutput(
        key: 'roe',
        label: 'Рентабельность капитала ROE (DuPont)',
        unit: '%',
        formulaId: 'F165',
      ),
      MiniSimOutput(
        key: 'efr',
        label: 'Эффект финансового рычага (ЭФР)',
        unit: 'п.п.',
        formulaId: 'F189',
      ),
    ],
    calculate: (inputs) {
      final revMoney = Money.fromByn(inputs['revenue'] ?? 438420);
      final costMoney = Money.fromByn(inputs['full_cost'] ?? 394176);
      final faMoney = Money.fromByn(inputs['fixed_assets'] ?? 65000);
      final wcMoney = Money.fromByn(inputs['working_capital'] ?? 20000);
      final debtMoney = Money.fromByn(inputs['debt'] ?? 30000);
      final ratePct = inputs['interest_rate'] ?? 14.0;

      final assetsMoney = faMoney + wcMoney;
      final equityMoney = assetsMoney - debtMoney;
      final ebitMoney = revMoney - costMoney;
      final interestMoney = debtMoney.multiplyRate(ratePct / 100.0);
      final pbtMoney = profitBeforeTax(
        operatingProfit: ebitMoney,
        otherIncome: Money.zero,
        otherExpenses: Money.zero,
        interestExpenses: interestMoney,
      );
      final taxMoney = pbtMoney > Money.zero
          ? pbtMoney.multiplyRate(0.20)
          : Money.zero;
      final npMoney = netProfit(profitBeforeTax: pbtMoney, profitTax: taxMoney);

      final rosOp = returnOnSales(
        operatingProfit: ebitMoney,
        revenue: revMoney,
      );
      final rProd = productProfitability(
        operatingProfit: ebitMoney,
        fullCost: costMoney,
      );
      final rPf = returnOnProductionFunds(
        profit: ebitMoney,
        averageFixedAssets: faMoney,
        averageWorkingCapital: wcMoney,
      );
      final roa = returnOnAssets(
        netProfit: npMoney,
        averageAssets: assetsMoney,
      );
      final roe = dupontRoe(
        netProfit: npMoney,
        revenue: revMoney,
        averageAssets: assetsMoney,
        averageEquity: equityMoney,
      ).map((b) => b.roePercent);

      final efr = switch (rPf) {
        FormulaValue(:final value) => financialLeverageEffect(
          economicReturnOnAssetsAnnualPercent: value,
          averageDebtInterestRateAnnualPercent: ratePct,
          incomeTaxRate: 0.20,
          totalDebt: debtMoney,
          equity: equityMoney,
        ),
        FormulaUndefined(:final reason) => FormulaResult<double>.undefined(
          reason,
        ),
      };

      return {
        'ros_op': rosOp,
        'r_prod': rProd,
        'r_pf': rPf,
        'roa': roa,
        'roe': roe,
        'efr': efr,
      };
    },
    conclusions: [
      MiniSimConclusion(
        condition: (inputs, outputs) => outputs['roe']?.isUndefined ?? false,
        textBuilder: (inputs, outputs) =>
            'Собственный капитал не положителен (долг ≥ активов): предприятие финансируется полностью за чужой счёт, ROE и ЭФР экономически не определены.',
      ),
      MiniSimConclusion(
        condition: (inputs, outputs) {
          final rPf = outputs['r_pf']?.valueOrNull as double?;
          return (outputs['roe']?.isDefined ?? false) && rPf != null && rPf < 0;
        },
        textBuilder: (inputs, outputs) {
          final efr = (outputs['efr']?.valueOrNull as double?) ?? 0.0;
          return 'Себестоимость превышает выручку (убыток от реализации). В этом режиме кредит усиливает падение доходности: ЭФР = ${efr.toStringAsFixed(1)} п.п.';
        },
      ),
      MiniSimConclusion(
        condition: (inputs, outputs) {
          final efr = outputs['efr']?.valueOrNull as double?;
          final rPf = outputs['r_pf']?.valueOrNull as double?;
          return (outputs['roe']?.isDefined ?? false) &&
              rPf != null &&
              rPf >= 0 &&
              efr != null &&
              efr >= 0;
        },
        textBuilder: (inputs, outputs) {
          final roa = (outputs['roa']?.valueOrNull as double?) ?? 0.0;
          final roe = (outputs['roe']?.valueOrNull as double?) ?? 0.0;
          final efr = (outputs['efr']?.valueOrNull as double?) ?? 0.0;
          return 'Положительный рычаг: активы зарабатывают больше стоимости кредита, поэтому ROE (${roe.toStringAsFixed(1)}%) выше ROA (${roa.toStringAsFixed(1)}%), ЭФР = +${efr.toStringAsFixed(1)} п.п.';
        },
      ),
      MiniSimConclusion(
        condition: (inputs, outputs) {
          final efr = outputs['efr']?.valueOrNull as double?;
          final rPf = outputs['r_pf']?.valueOrNull as double?;
          return (outputs['roe']?.isDefined ?? false) &&
              rPf != null &&
              rPf >= 0 &&
              efr != null &&
              efr < 0;
        },
        textBuilder: (inputs, outputs) {
          final rPf = (outputs['r_pf']?.valueOrNull as double?) ?? 0.0;
          final rate = inputs['interest_rate'] ?? 14.0;
          final efr = (outputs['efr']?.valueOrNull as double?) ?? 0.0;
          return 'Отрицательный рычаг: доналоговая отдача активов (${rPf.toStringAsFixed(1)}%) ниже ставки кредита (${rate.toStringAsFixed(0)}%), долг снижает ROE на ${efr.toStringAsFixed(1)} п.п.';
        },
      ),
    ],
    edgeCases: [
      MiniSimEdgeCase(
        condition: (inputs) =>
            (inputs['debt'] ?? 0) >=
            (inputs['fixed_assets'] ?? 0) + (inputs['working_capital'] ?? 0),
        message:
            'Долг достиг или превысил стоимость активов (собственный капитал ≤ 0): расчёт ROE и ЭФР невозможен.',
      ),
      MiniSimEdgeCase(
        condition: (inputs) =>
            (inputs['full_cost'] ?? 0) >= (inputs['revenue'] ?? 0),
        message:
            'Полная себестоимость не ниже выручки: предприятие работает с нулевой или отрицательной операционной прибылью.',
      ),
    ],
  ),

  // 19. Урок 3.1: Оборачиваемость, высвобождение ОбС и цикл CCC (ms_wc_turnover)
  MiniSimDefinition(
    id: 'ms_wc_turnover',
    lessonId: '3.1',
    title: 'Оборачиваемость, высвобождение ОбС и цикл CCC',
    subtitle:
        'Исследуйте скорость оборота оборотных средств, эффект высвобождения денег и финансовый цикл',
    inputs: const [
      MiniSimInput(
        key: 'revenue',
        label: 'Годовая выручка (РП)',
        unit: 'Br',
        min: 100000,
        max: 900000,
        step: 10000,
        defaultValue: 438420,
      ),
      MiniSimInput(
        key: 'profit',
        label: 'Годовая операционная прибыль',
        unit: 'Br',
        min: 0,
        max: 120000,
        step: 2000,
        defaultValue: 44244,
      ),
      MiniSimInput(
        key: 'wc_base',
        label: 'Базовые средние ОбС (период 1)',
        unit: 'Br',
        min: 5000,
        max: 80000,
        step: 1000,
        defaultValue: 20000,
      ),
      MiniSimInput(
        key: 'wc_plan',
        label: 'Плановые средние ОбС (период 2)',
        unit: 'Br',
        min: 5000,
        max: 80000,
        step: 1000,
        defaultValue: 15000,
      ),
      MiniSimInput(
        key: 'dio',
        label: 'Дни оборота запасов (DIO)',
        unit: 'дн.',
        min: 1,
        max: 30,
        step: 1,
        defaultValue: 5,
      ),
      MiniSimInput(
        key: 'dso',
        label: 'Дни дебиторки (DSO)',
        unit: 'дн.',
        min: 0,
        max: 30,
        step: 1,
        defaultValue: 1,
      ),
      MiniSimInput(
        key: 'dpo',
        label: 'Дни отсрочки поставщиков (DPO)',
        unit: 'дн.',
        min: 0,
        max: 30,
        step: 1,
        defaultValue: 10,
      ),
    ],
    outputs: const [
      MiniSimOutput(
        key: 'k_ob',
        label: 'Коэффициент оборачиваемости Коб (план)',
        unit: 'об.',
        formulaId: 'F126',
      ),
      MiniSimOutput(
        key: 't_ob',
        label: 'Длительность 1 оборота Тоб (план)',
        unit: 'дн.',
        formulaId: 'F128',
      ),
      MiniSimOutput(
        key: 'k_z',
        label: 'Коэффициент закрепления Кз',
        unit: 'Br/Br',
        formulaId: 'F127',
      ),
      MiniSimOutput(
        key: 'release',
        label: 'Относительное высвобождение Эотн',
        unit: 'Br',
        formulaId: 'F131',
      ),
      MiniSimOutput(
        key: 'r_obs',
        label: 'Рентабельность ОбС (Rобс)',
        unit: '%',
        formulaId: 'F129',
      ),
      MiniSimOutput(
        key: 'ccc',
        label: 'Финансовый цикл (CCC)',
        unit: 'дн.',
        formulaId: 'F_ccc',
      ),
    ],
    calculate: (inputs) {
      final revMoney = Money.fromByn(inputs['revenue'] ?? 438420);
      final profitMoney = Money.fromByn(inputs['profit'] ?? 44244);
      final wcBaseMoney = Money.fromByn(inputs['wc_base'] ?? 20000);
      final wcPlanMoney = Money.fromByn(inputs['wc_plan'] ?? 15000);
      final dio = inputs['dio'] ?? 5.0;
      final dso = inputs['dso'] ?? 1.0;
      final dpo = inputs['dpo'] ?? 10.0;

      final kOb = turnoverRatio(
        salesRevenue: revMoney,
        averageWorkingCapital: wcPlanMoney,
      );
      final tOb = turnoverDurationDays(
        averageWorkingCapital: wcPlanMoney,
        salesRevenue: revMoney,
        daysInPeriod: 360,
      );
      final tObBase = turnoverDurationDays(
        averageWorkingCapital: wcBaseMoney,
        salesRevenue: revMoney,
        daysInPeriod: 360,
      );
      final kZ = capitalFixingRatio(
        averageWorkingCapital: wcPlanMoney,
        salesRevenue: revMoney,
      );
      final release = switch (tObBase) {
        FormulaValue(value: final t1) => switch (tOb) {
          FormulaValue(value: final t2) => relativeCapitalRelease(
            salesPeriod2: revMoney,
            daysPeriod2: 360,
            turnoverDaysPeriod1: t1,
            turnoverDaysPeriod2: t2,
          ),
          FormulaUndefined(:final reason) => FormulaResult<Money>.undefined(
            reason,
          ),
        },
        FormulaUndefined(:final reason) => FormulaResult<Money>.undefined(
          reason,
        ),
      };
      final rObs = returnOnWorkingCapital(
        profit: profitMoney,
        averageWorkingCapital: wcPlanMoney,
      );
      final ccc = cashConversionCycleDays(
        dioDays: dio,
        dsoDays: dso,
        dpoDays: dpo,
      );

      return {
        'k_ob': kOb,
        't_ob': tOb,
        'k_z': kZ,
        'release': release,
        'r_obs': rObs,
        'ccc': ccc,
      };
    },
    conclusions: [
      MiniSimConclusion(
        condition: (inputs, outputs) {
          final rel = outputs['release']?.valueOrNull as Money?;
          return rel != null && rel > Money.zero;
        },
        textBuilder: (inputs, outputs) {
          final rel = (outputs['release']?.valueOrNull as Money?)?.toByn() ?? 0;
          final ccc = (outputs['ccc']?.valueOrNull as double?) ?? 0;
          return 'Ускорение оборачиваемости высвобождает ${rel.toStringAsFixed(0)} Br на расчётный счёт. Финансовый цикл CCC = ${ccc.toStringAsFixed(0)} дн.${ccc < 0 ? " (бизнес финансируется за счёт отсрочки поставщиков)" : ""}.';
        },
      ),
      MiniSimConclusion(
        condition: (inputs, outputs) {
          final rel = outputs['release']?.valueOrNull as Money?;
          return rel != null && rel <= Money.zero;
        },
        textBuilder: (inputs, outputs) {
          final rel = (outputs['release']?.valueOrNull as Money?)?.toByn() ?? 0;
          final ccc = (outputs['ccc']?.valueOrNull as double?) ?? 0;
          return rel < 0
              ? 'Замедление оборота заморозило дополнительно ${(-rel).toStringAsFixed(0)} Br капитала. Текущий цикл CCC = ${ccc.toStringAsFixed(0)} дн.'
              : 'Оборачиваемость осталась на базовом уровне (высвобождение 0 Br). Финансовый цикл CCC = ${ccc.toStringAsFixed(0)} дн.';
        },
      ),
    ],
    edgeCases: [
      MiniSimEdgeCase(
        condition: (inputs) =>
            (inputs['wc_plan'] ?? 0) <= 0 || (inputs['revenue'] ?? 0) <= 0,
        message:
            'Выручка и остатки оборотных средств должны быть строго больше нуля.',
      ),
    ],
  ),

  // 20. Урок 4.1: Выработка, фондоотдача и правило опережения ПТ над ЗП (ms_resource_productivity)
  MiniSimDefinition(
    id: 'ms_resource_productivity',
    lessonId: '4.1',
    title: 'Выработка, фондоотдача и правило опережения ПТ над ЗП',
    subtitle:
        'Проверьте тождество Фо = ПТ / Фв, зарплатоотдачу и экономию ФОТ при росте производительности',
    inputs: const [
      MiniSimInput(
        key: 'revenue',
        label: 'Годовая выручка без НДС',
        unit: 'Br',
        min: 100000,
        max: 900000,
        step: 10000,
        defaultValue: 438420,
      ),
      MiniSimInput(
        key: 'headcount',
        label: 'Численность персонала',
        unit: 'чел.',
        min: 2,
        max: 25,
        step: 1,
        defaultValue: 8,
      ),
      MiniSimInput(
        key: 'fixed_assets',
        label: 'Среднегодовые ОС (Фср)',
        unit: 'Br',
        min: 20000,
        max: 200000,
        step: 5000,
        defaultValue: 65000,
      ),
      MiniSimInput(
        key: 'monthly_payroll',
        label: 'Месячный ФОТ (без взносов)',
        unit: 'Br',
        min: 3000,
        max: 40000,
        step: 500,
        defaultValue: 11400,
      ),
      MiniSimInput(
        key: 'pt_growth_pct',
        label: 'Прирост производительности труда (ΔПТ)',
        unit: '%',
        min: -20,
        max: 40,
        step: 1,
        defaultValue: 10,
      ),
      MiniSimInput(
        key: 'wage_growth_pct',
        label: 'Прирост средней зарплаты (ΔЗП)',
        unit: '%',
        min: -10,
        max: 40,
        step: 1,
        defaultValue: 5,
      ),
    ],
    outputs: const [
      MiniSimOutput(
        key: 'pt_money',
        label: 'Годовая выработка ПТ',
        unit: 'Br/чел.',
        formulaId: 'F086',
      ),
      MiniSimOutput(
        key: 'fv',
        label: 'Фондовооружённость Фв',
        unit: 'Br/чел.',
        formulaId: 'F079',
      ),
      MiniSimOutput(
        key: 'fo',
        label: 'Фондоотдача Фо = ПТ / Фв',
        unit: 'Br/Br',
        formulaId: 'F080',
      ),
      MiniSimOutput(
        key: 'wage_prod',
        label: 'Зарплатоотдача (с взносами 34,6%)',
        unit: 'Br/Br',
        formulaId: 'F_wage_prod',
      ),
      MiniSimOutput(
        key: 'advance_ratio',
        label: 'Коэффициент опережения Iпт / Iзп',
        unit: 'коэфф.',
        formulaId: 'F125',
      ),
      MiniSimOutput(
        key: 'fot_saving',
        label: 'Относит. экономия ФОТ (F125)',
        unit: 'Br/год',
        formulaId: 'F125',
      ),
    ],
    calculate: (inputs) {
      final revMoney = Money.fromByn(inputs['revenue'] ?? 438420);
      final headcount = (inputs['headcount'] ?? 8).round();
      final faMoney = Money.fromByn(inputs['fixed_assets'] ?? 65000);
      final monthlyPayroll = inputs['monthly_payroll'] ?? 11400.0;
      final ptGrowthPct = inputs['pt_growth_pct'] ?? 10.0;
      final wageGrowthPct = inputs['wage_growth_pct'] ?? 5.0;

      final ptMoney = laborProductivityMoney(
        grossOutput: revMoney,
        averageHeadcount: headcount,
      );
      final fvMoney = capitalLaborRatio(
        averageFixedAssets: faMoney,
        workerCount: headcount,
      );
      final fo = switch (ptMoney) {
        FormulaValue(value: final pt) => switch (fvMoney) {
          FormulaValue(value: final fv) => capitalProductivityFromLabor(
            laborProductivity: pt,
            capitalLaborRatio: fv,
          ),
          FormulaUndefined(:final reason) => FormulaResult<double>.undefined(
            reason,
          ),
        },
        FormulaUndefined(:final reason) => FormulaResult<double>.undefined(
          reason,
        ),
      };

      final annualPayrollTotal = Money.fromByn(monthlyPayroll * 12.0 * 1.346);
      final wageProd = wageProductivity(
        revenue: revMoney,
        payrollCosts: annualPayrollTotal,
      );

      final iPt = 1.0 + ptGrowthPct / 100.0;
      final iWage = 1.0 + wageGrowthPct / 100.0;
      final advance = productivityWageAdvanceRatio(
        productivityIndex: iPt,
        wageIndex: iWage,
      );
      final saving = relativePayrollSaving(
        plannedPayroll: annualPayrollTotal,
        wageIndex: iWage,
        productivityIndex: iPt,
      );

      return {
        'pt_money': ptMoney,
        'fv': fvMoney,
        'fo': fo,
        'wage_prod': wageProd,
        'advance_ratio': advance,
        'fot_saving': saving,
      };
    },
    conclusions: [
      MiniSimConclusion(
        condition: (inputs, outputs) {
          final adv = outputs['advance_ratio']?.valueOrNull as double?;
          return adv != null && adv >= 1.0;
        },
        textBuilder: (inputs, outputs) {
          final adv = (outputs['advance_ratio']?.valueOrNull as double?) ?? 1.0;
          final saving =
              (outputs['fot_saving']?.valueOrNull as Money?)?.toByn() ?? 0.0;
          return 'Правило опережения выполняется (Коп = ${adv.toStringAsFixed(2)} ≥ 1,0): выработка растёт быстрее зарплаты, что даёт относительную экономию ФОТ ${saving.toStringAsFixed(0)} Br/год и снижает себестоимость.';
        },
      ),
      MiniSimConclusion(
        condition: (inputs, outputs) {
          final adv = outputs['advance_ratio']?.valueOrNull as double?;
          return adv == null || adv < 1.0;
        },
        textBuilder: (inputs, outputs) {
          final adv = (outputs['advance_ratio']?.valueOrNull as double?) ?? 0.0;
          final saving =
              (outputs['fot_saving']?.valueOrNull as Money?)?.toByn() ?? 0.0;
          return 'Зарплата опережает производительность (Коп = ${adv.toStringAsFixed(2)} < 1,0): возникает относительный перерасход ФОТ ${(-saving).toStringAsFixed(0)} Br/год, что удорожает единицу продукции.';
        },
      ),
    ],
    edgeCases: [
      MiniSimEdgeCase(
        condition: (inputs) =>
            (inputs['pt_growth_pct'] ?? 0) <= -100 ||
            (inputs['wage_growth_pct'] ?? 0) <= -100,
        message:
            'Падение производительности или зарплаты на 100% и более экономически невозможно.',
      ),
    ],
  ),
];

/// Полный канонический каталог мини-симуляций учебника (MVP + Stage 2).
final List<MiniSimDefinition> kMiniSimsCatalog = [
  ...kAllMvpMiniSims,
  ...kStage2MiniSims,
];
