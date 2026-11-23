import 'package:flutter_test/flutter_test.dart';
import 'package:economic_lab/content/book/lessons/lessons_catalog.dart';
import 'package:economic_lab/content/book/mini_sims_catalog.dart';
import 'package:economic_lab/content/book/quizzes_catalog.dart';
import 'package:economic_lab/engine/formulas/working_capital.dart';
import 'package:economic_lab/engine/money.dart';
import 'package:economic_lab/engine/rng.dart';

void main() {
  group('B03: Section 3 Purchasing Lessons, MiniSims and Quizzes', () {
    test(
      '1) Lessons 3.1 and 3.3 are registered in catalog with all blocks',
      () {
        expect(kLessonsCatalog.containsKey('3.1'), isTrue);
        expect(kLessonsCatalog.containsKey('3.3'), isTrue);

        final l31 = kLessonsCatalog['3.1']!;
        expect(l31.sectionId, equals('sec_03'));
        expect(l31.number, equals('3.1'));
        expect(l31.title, isNotEmpty);
        expect(l31.heroTitle, isNotEmpty);
        expect(l31.goal, isNotEmpty);
        expect(l31.minutes, greaterThan(0));
        expect(l31.blocks, isNotEmpty);

        final l33 = kLessonsCatalog['3.3']!;
        expect(l33.sectionId, equals('sec_03'));
        expect(l33.number, equals('3.3'));
        expect(l33.title, isNotEmpty);
        expect(l33.heroTitle, isNotEmpty);
        expect(l33.goal, isNotEmpty);
        expect(l33.minutes, greaterThan(0));
        expect(l33.blocks, isNotEmpty);
      },
    );

    test('2) Mini-simulation ms_purchasing_rop_eoq computes correctly', () {
      final sim = kMiniSimsCatalog.firstWhere(
        (s) => s.id == 'ms_purchasing_rop_eoq',
      );
      expect(sim.lessonId, equals('3.3'));

      final defaults = {
        for (final inp in sim.inputs) inp.key: inp.defaultValue,
      };
      final outputs = sim.calculate(defaults);

      expect(outputs['rop']?.isDefined, isTrue);
      expect(outputs['days_left']?.isDefined, isTrue);
      expect(outputs['eoq']?.isDefined, isTrue);
      expect(outputs['order_interval_days']?.isDefined, isTrue);

      final ropVal = outputs['rop']!.valueOrNull as double;
      // (2 + 2) * 95.4 = 381.6
      expect(ropVal, closeTo(381.6, 0.01));

      final eoqVal = outputs['eoq']!.valueOrNull as double;
      // sqrt(2 * (95.4 * 30) * 40 / 0.40) = sqrt(572400) ≈ 756.57
      expect(eoqVal, closeTo(756.57, 0.1));

      final daysLeft = outputs['days_left']!.valueOrNull as double;
      // 400 / 95.4 ≈ 4.19
      expect(daysLeft, closeTo(4.19, 0.05));
    });

    test('3) Quizzes quiz_3_1, quiz_3_3 and numeric tasks instantiate', () {
      final q31 = kQuizzesCatalog.firstWhere((q) => q.id == 'quiz_3_1');
      expect(q31.lessonId, equals('3.1'));
      expect(q31.choiceQuestions.length, greaterThanOrEqualTo(3));
      expect(q31.numericTasks, isNotEmpty);

      final q33 = kQuizzesCatalog.firstWhere((q) => q.id == 'quiz_3_3');
      expect(q33.lessonId, equals('3.3'));
      expect(q33.choiceQuestions.length, greaterThanOrEqualTo(3));
      expect(q33.numericTasks.length, equals(2));

      // 100 sets for nt_3_1_ccc
      final cccTask = q31.numericTasks.first;
      for (var i = 0; i < 100; i++) {
        final rng = Rng.forDay(31, i, cccTask.id);
        final inst = cccTask.instantiate(rng);
        final dio = inst.paramValues['DIO']!;
        final dso = inst.paramValues['DSO']!;
        final dpo = inst.paramValues['DPO']!;
        final expectedCcc = dio + dso - dpo;
        final target = inst.targets.first;
        expect(target.expectedValue, closeTo(expectedCcc, 0.001));
      }

      // 100 sets for nt_3_3_rop
      final ropTask = q33.numericTasks.firstWhere((t) => t.id == 'nt_3_3_rop');
      for (var i = 0; i < 100; i++) {
        final rng = Rng.forDay(33, i, ropTask.id);
        final inst = ropTask.instantiate(rng);
        final d = inst.paramValues['D']!;
        final l = inst.paramValues['L']!;
        final s = inst.paramValues['S']!;
        final expectedRop = (l + s) * d;
        final target = inst.targets.first;
        expect(target.expectedValue, closeTo(expectedRop, 0.001));
      }

      // 100 sets for nt_3_3_eoq
      final eoqTask = q33.numericTasks.firstWhere((t) => t.id == 'nt_3_3_eoq');
      for (var i = 0; i < 100; i++) {
        final rng = Rng.forDay(34, i, eoqTask.id);
        final inst = eoqTask.instantiate(rng);
        final d = inst.paramValues['D']!;
        final s = inst.paramValues['S']!;
        final h = inst.paramValues['H']!;
        final rawEoq = economicOrderQuantity(
          periodDemand: d,
          orderCost: Money.fromByn(s),
          holdingCostPerUnit: Money.fromByn(h),
        ).valueOrThrow;
        final expectedEoq = rawEoq.roundToDouble();
        final target = inst.targets.first;
        expect(target.expectedValue, equals(expectedEoq));
      }
    });
  });
}
