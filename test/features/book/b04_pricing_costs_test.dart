import 'package:flutter_test/flutter_test.dart';
import 'package:economic_lab/content/book/lessons/lessons_catalog.dart';
import 'package:economic_lab/content/book/mini_sims_catalog.dart';
import 'package:economic_lab/content/book/quizzes_catalog.dart';
import 'package:economic_lab/engine/formulas/costs.dart';
import 'package:economic_lab/engine/money.dart';
import 'package:economic_lab/engine/rng.dart';

void main() {
  group('B04: Sections 6-7 Pricing & Costs Lessons, MiniSims and Quizzes', () {
    test(
      '1) Lessons 6.1, 6.3, 7.1 are registered in catalog with all blocks',
      () {
        expect(kLessonsCatalog.containsKey('6.1'), isTrue);
        expect(kLessonsCatalog.containsKey('6.3'), isTrue);
        expect(kLessonsCatalog.containsKey('7.1'), isTrue);

        final l61 = kLessonsCatalog['6.1']!;
        expect(l61.sectionId, equals('sec_06'));
        expect(l61.number, equals('6.1'));
        expect(l61.title, isNotEmpty);
        expect(l61.blocks, isNotEmpty);

        final l63 = kLessonsCatalog['6.3']!;
        expect(l63.sectionId, equals('sec_06'));
        expect(l63.number, equals('6.3'));
        expect(l63.title, isNotEmpty);
        expect(l63.blocks, isNotEmpty);

        final l71 = kLessonsCatalog['7.1']!;
        expect(l71.sectionId, equals('sec_07'));
        expect(l71.number, equals('7.1'));
        expect(l71.title, isNotEmpty);
        expect(l71.blocks, isNotEmpty);
      },
    );

    test(
      '2) Mini-simulations ms_cost_factors and ms_pricing_markup compute correctly',
      () {
        // 2a. ms_cost_factors
        final costSim = kMiniSimsCatalog.firstWhere(
          (s) => s.id == 'ms_cost_factors',
        );
        expect(costSim.lessonId, equals('6.3'));

        final costDefaults = {
          for (final inp in costSim.inputs) inp.key: inp.defaultValue,
        };
        final costOut = costSim.calculate(costDefaults);

        expect(costOut['mat_effect_pct']?.isDefined, isTrue);
        expect(costOut['labor_effect_pct']?.isDefined, isTrue);
        expect(costOut['total_effect_pct']?.isDefined, isTrue);

        final matEff = costOut['mat_effect_pct']!.valueOrNull as double;
        // (1 - 0.95 * 1.03) * 0.32 * 100% = (1 - 0.9785) * 32 = 0.688%
        expect(matEff, closeTo(0.688, 0.01));

        final laborEff = costOut['labor_effect_pct']!.valueOrNull as double;
        // (1 - 1.10 / 1.15) * 0.47 * 100% = 0.04348 * 47 = 2.043%
        expect(laborEff, closeTo(2.043, 0.02));

        // 2b. ms_pricing_markup
        final pricingSim = kMiniSimsCatalog.firstWhere(
          (s) => s.id == 'ms_pricing_markup',
        );
        expect(pricingSim.lessonId, equals('7.1'));

        final pricingDefaults = {
          for (final inp in pricingSim.inputs) inp.key: inp.defaultValue,
        };
        final pricingOut = pricingSim.calculate(pricingDefaults);

        expect(pricingOut['price_net']?.isDefined, isTrue);
        expect(pricingOut['vat_amount']?.isDefined, isTrue);
        expect(pricingOut['price_gross']?.isDefined, isTrue);
        expect(pricingOut['margin_pct']?.isDefined, isTrue);

        final net = pricingOut['price_net']!.valueOrNull as Money;
        // 0.59 * (1 + 2.23) = 1.9057 -> 1.91 Br
        expect(net.toByn(), closeTo(1.91, 0.02));

        final gross = pricingOut['price_gross']!.valueOrNull as Money;
        // 1.91 + 10% = 2.10 Br
        expect(gross.toByn(), closeTo(2.10, 0.02));

        final margin = pricingOut['margin_pct']!.valueOrNull as double;
        // (1.91 - 0.59) / 1.91 * 100% ≈ 69.1%
        expect(margin, closeTo(69.1, 0.5));
      },
    );

    test(
      '3) Quizzes quiz_6_1, quiz_6_3, quiz_7_1 and numeric tasks instantiate',
      () {
        final q61 = kQuizzesCatalog.firstWhere((q) => q.id == 'quiz_6_1');
        expect(q61.lessonId, equals('6.1'));
        expect(q61.choiceQuestions.length, greaterThanOrEqualTo(3));
        expect(q61.numericTasks, isNotEmpty);

        final q63 = kQuizzesCatalog.firstWhere((q) => q.id == 'quiz_6_3');
        expect(q63.lessonId, equals('6.3'));
        expect(q63.choiceQuestions.length, greaterThanOrEqualTo(3));
        expect(q63.numericTasks, isNotEmpty);

        final q71 = kQuizzesCatalog.firstWhere((q) => q.id == 'quiz_7_1');
        expect(q71.lessonId, equals('7.1'));
        expect(q71.choiceQuestions.length, greaterThanOrEqualTo(3));
        expect(q71.numericTasks, isNotEmpty);

        // 100 sets for nt_6_1_dol
        final dolTask = q61.numericTasks.first;
        for (var i = 0; i < 100; i++) {
          final rng = Rng.forDay(61, i, dolTask.id);
          final inst = dolTask.instantiate(rng);
          final cm = inst.paramValues['CM']!;
          final op = inst.paramValues['OP']!;
          final expectedDol = (cm / op * 100).round() / 100.0;
          final target = inst.targets.first;
          expect(target.expectedValue, closeTo(expectedDol, 0.01));
        }

        // 100 sets for nt_6_3_cost_reduction
        final costTask = q63.numericTasks.first;
        for (var i = 0; i < 100; i++) {
          final rng = Rng.forDay(63, i, costTask.id);
          final inst = costTask.instantiate(rng);
          final inorm = inst.paramValues['INORM']!;
          final iprice = inst.paramValues['IPRICE']!;
          final share = inst.paramValues['SHARE']!;
          final raw = costReductionFromMaterialsPercent(
            normIndex: inorm,
            priceIndex: iprice,
            materialCostShare: share / 100.0,
          ).valueOrThrow;
          final expected = (raw * 100).round() / 100.0;
          final target = inst.targets.first;
          expect(target.expectedValue, closeTo(expected, 0.001));
        }

        // 100 sets for nt_7_1_vat_markup
        final markupTask = q71.numericTasks.first;
        for (var i = 0; i < 100; i++) {
          final rng = Rng.forDay(71, i, markupTask.id);
          final inst = markupTask.instantiate(rng);
          final gross = inst.paramValues['GROSS']!;
          final v = inst.paramValues['V']!;
          final grossMoney = Money.fromByn(gross);
          final vat = grossMoney.vatFromGross(1000);
          final net = grossMoney - vat;
          final expectedMarkup =
              ((net.toByn() - v) / v * 100.0 * 10).round() / 10.0;
          final target = inst.targets.first;
          expect(target.expectedValue, closeTo(expectedMarkup, 0.01));
        }
      },
    );
  });
}
