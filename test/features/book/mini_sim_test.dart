import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:economic_lab/app/theme/app_theme.dart';
import 'package:economic_lab/content/book/mini_sims_catalog.dart';
import 'package:economic_lab/engine/formulas/result.dart';
import 'package:economic_lab/engine/money.dart';
import 'package:economic_lab/features/book/view/lesson_breakdown_page.dart';
import 'package:economic_lab/features/book/view/lesson_simulation_page.dart';

void main() {
  group('T47: Mini-Simulations Engine & UI Tests', () {
    test('1) Все 9 мини-симуляций определены в каталоге', () {
      expect(kAllMvpMiniSims.length, 9);
      expect(kMiniSimsCatalog.length, greaterThanOrEqualTo(9));
      final ids = kMiniSimsCatalog.map((s) => s.id).toSet();
      expect(
        ids,
        containsAll([
          'ms_cost_price',
          'ms_break_even',
          'ms_price_elasticity',
          'ms_depreciation',
          'ms_inventory',
          'ms_payroll',
          'ms_profit_waterfall',
          'ms_liquidity',
          'ms_npv',
        ]),
      );
    });

    test(
      '2) ms_cost_price (L01): значения по умолчанию и граничный случай Q=0',
      () {
        final sim = kMiniSimsCatalog.firstWhere((s) => s.id == 'ms_cost_price');
        final defaults = {for (final i in sim.inputs) i.key: i.defaultValue};

        final outputs = sim.calculate(defaults);
        expect(outputs['fixed_per_unit']?.valueOrNull, Money.fromByn(0.46));
        expect(outputs['unit_cost']?.valueOrNull, Money.fromByn(0.99));
        expect(outputs['total_cost']?.valueOrNull, Money.fromByn(640.50));

        // Edge case: Q = 0
        final edgeOutputs = sim.calculate({...defaults, 'Q': 0});
        expect(edgeOutputs['unit_cost']?.isUndefined, isTrue);
        final reason = (edgeOutputs['unit_cost'] as FormulaUndefined).reason;
        expect(reason, contains('нет выпуска'));
      },
    );

    test(
      '3) ms_break_even (L02): значения по умолчанию и граничный случай P <= v',
      () {
        final sim = kMiniSimsCatalog.firstWhere((s) => s.id == 'ms_break_even');
        final defaults = {for (final i in sim.inputs) i.key: i.defaultValue};

        final outputs = sim.calculate(defaults);
        expect(outputs['unit_margin']?.valueOrNull, Money.fromByn(1.36));
        expect(outputs['break_even_q']?.valueOrNull, 16103);
        expect(outputs['profit']?.valueOrNull, Money.fromByn(3668.00));
        final zfp = outputs['safety_margin_percent']?.valueOrNull as double?;
        expect(zfp, closeTo(14.35, 0.5));

        // Edge case: P <= v (P = 0.50, v = 0.58)
        final edgeOutputs = sim.calculate({...defaults, 'P': 0.50, 'v': 0.58});
        expect(edgeOutputs['break_even_q']?.isUndefined, isTrue);
        final reason = (edgeOutputs['break_even_q'] as FormulaUndefined).reason;
        expect(reason, contains('P ≤ v'));
      },
    );

    test(
      '4) ms_price_elasticity (L03): значения по умолчанию и граничный случай спрос=0',
      () {
        final sim = kMiniSimsCatalog.firstWhere(
          (s) => s.id == 'ms_price_elasticity',
        );
        final defaults = {for (final i in sim.inputs) i.key: i.defaultValue};

        final outputs = sim.calculate(defaults);
        expect(outputs['new_demand']?.valueOrNull, 259);
        expect(outputs['unit_margin']?.valueOrNull, Money.fromByn(1.50));
        expect(outputs['total_margin']?.valueOrNull, Money.fromByn(388.50));

        // Edge case: запредельно высокая цена P = 6.0
        final edgeOutputs = sim.calculate({...defaults, 'P': 6.00});
        expect(edgeOutputs['new_demand']?.isUndefined, isTrue);
        final reason = (edgeOutputs['new_demand'] as FormulaUndefined).reason;
        expect(reason, contains('спрос падает до нуля'));
      },
    );

    test(
      '5) ms_depreciation (L04): значения по умолчанию и граничный случай years=0',
      () {
        final sim = kMiniSimsCatalog.firstWhere(
          (s) => s.id == 'ms_depreciation',
        );
        final defaults = {for (final i in sim.inputs) i.key: i.defaultValue};

        final outputs = sim.calculate(defaults);
        expect(outputs['linear_annual']?.valueOrNull, Money.fromByn(4000.00));
        expect(outputs['linear_monthly']?.valueOrNull, Money.fromByn(333.33));

        // Edge case: years = 0
        final edgeOutputs = sim.calculate({...defaults, 'years': 0});
        expect(edgeOutputs['linear_annual']?.isUndefined, isTrue);
        final reason =
            (edgeOutputs['linear_annual'] as FormulaUndefined).reason;
        expect(reason, contains('больше 0'));
      },
    );

    test(
      '6) ms_inventory (L05): значения по умолчанию и граничный случай m=0',
      () {
        final sim = kMiniSimsCatalog.firstWhere((s) => s.id == 'ms_inventory');
        final defaults = {for (final i in sim.inputs) i.key: i.defaultValue};

        final outputs = sim.calculate(defaults);
        expect(outputs['norm_days']?.valueOrNull, 7.5);
        expect(outputs['norm_weight']?.valueOrNull, 2250.0);
        expect(outputs['norm_money']?.valueOrNull, Money.fromByn(2700.00));

        // Edge case: расход m = 0
        final edgeOutputs = sim.calculate({...defaults, 'm': 0});
        expect(edgeOutputs['norm_weight']?.isUndefined, isTrue);
        final reason = (edgeOutputs['norm_weight'] as FormulaUndefined).reason;
        expect(reason, contains('не расходуется'));
      },
    );

    test(
      '7) ms_payroll (L06): значения по умолчанию и граничный случай оклад=0',
      () {
        final sim = kMiniSimsCatalog.firstWhere((s) => s.id == 'ms_payroll');
        final defaults = {for (final i in sim.inputs) i.key: i.defaultValue};

        final outputs = sim.calculate(defaults);
        expect(outputs['fot']?.valueOrNull, Money.fromByn(6000.00));
        expect(outputs['net_pay']?.valueOrNull, Money.fromByn(5160.00));
        expect(outputs['employer_taxes']?.valueOrNull, Money.fromByn(2076.00));
        expect(outputs['total_cost']?.valueOrNull, Money.fromByn(8076.00));

        // Edge case: salary = 0
        final edgeOutputs = sim.calculate({...defaults, 'salary': 0});
        expect(edgeOutputs['fot']?.isUndefined, isTrue);
        final reason = (edgeOutputs['fot'] as FormulaUndefined).reason;
        expect(reason, contains('Нет начисления'));
      },
    );

    test(
      '8) ms_profit_waterfall (L07): значения по умолчанию и граничный случай выручка=0',
      () {
        final sim = kMiniSimsCatalog.firstWhere(
          (s) => s.id == 'ms_profit_waterfall',
        );
        final defaults = {for (final i in sim.inputs) i.key: i.defaultValue};

        final outputs = sim.calculate(defaults);
        expect(outputs['gross_profit']?.valueOrNull, Money.fromByn(16100.00));
        expect(
          outputs['operating_profit']?.valueOrNull,
          Money.fromByn(3700.00),
        );
        expect(outputs['net_profit']?.valueOrNull, Money.fromByn(2680.00));
        final ros = outputs['ros']?.valueOrNull as double?;
        expect(ros, closeTo(10.14, 0.1));

        // Edge case: revenue = 0
        final edgeOutputs = sim.calculate({...defaults, 'revenue': 0});
        expect(edgeOutputs['ros']?.isUndefined, isTrue);
        final reason = (edgeOutputs['ros'] as FormulaUndefined).reason;
        expect(reason, contains('нет выручки'));
      },
    );

    test('9) ms_liquidity (L08): значения по умолчанию', () {
      final sim = kMiniSimsCatalog.firstWhere((s) => s.id == 'ms_liquidity');
      final defaults = {for (final i in sim.inputs) i.key: i.defaultValue};

      final outputs = sim.calculate(defaults);
      expect(outputs['max_gap']?.valueOrNull, Money.fromByn(1311.00));
      expect(outputs['min_cash']?.valueOrNull, Money.fromByn(-1311.00));
      expect(outputs['ending_cash']?.valueOrNull, Money.fromByn(18809.00));
    });

    test('10) ms_npv (L09): значения по умолчанию и граничный случай CF=0', () {
      final sim = kMiniSimsCatalog.firstWhere((s) => s.id == 'ms_npv');
      final defaults = {for (final i in sim.inputs) i.key: i.defaultValue};

      final outputs = sim.calculate(defaults);
      final simplePb = outputs['simple_payback']?.valueOrNull as double?;
      expect(simplePb, closeTo(3.33, 0.1));
      final npv = outputs['npv']?.valueOrNull as Money?;
      expect(npv?.toByn(), closeTo(359.10, 5.0));
      final pi = outputs['pi']?.valueOrNull as double?;
      expect(pi, closeTo(1.03, 0.05));
      final discPb = outputs['discounted_payback']?.valueOrNull as double?;
      expect(discPb, closeTo(4.72, 0.2));

      // Edge case: CF = 0
      final edgeOutputs = sim.calculate({...defaults, 'CF': 0});
      expect(edgeOutputs['simple_payback']?.isUndefined, isTrue);
      final reason = (edgeOutputs['simple_payback'] as FormulaUndefined).reason;
      expect(reason, contains('Окупаемость не наступает'));
    });

    testWidgets('11) LessonSimulationPage (макет 09) рендерится без ошибок', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const LessonSimulationPage(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('09_lesson_simulation'), findsOneWidget);
      expect(find.text('Интерактивная мини-симуляция'), findsOneWidget);
      expect(find.text('Параметры расчёта'), findsOneWidget);
      expect(find.text('Результаты расчёта'), findsOneWidget);
      expect(find.text('F148'), findsWidgets);
      expect(find.byType(Slider), findsWidgets);
    });

    testWidgets('12) LessonBreakdownPage (макет N23) рендерится без ошибок', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const LessonBreakdownPage(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('N23_lesson_breakdown'), findsOneWidget);
      expect(find.text('Разбор по шагам'), findsOneWidget);
      expect(find.text('Определение исходных данных пекарни'), findsOneWidget);
      expect(
        find.text('Распределение постоянных затрат на единицу'),
        findsOneWidget,
      );
      expect(find.text('Сложение с переменными затратами'), findsOneWidget);
    });
  });
}
