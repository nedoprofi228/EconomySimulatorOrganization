import 'package:flutter_test/flutter_test.dart';
import 'package:economic_lab/content/book/lessons/lessons_catalog.dart';
import 'package:economic_lab/content/book/mini_sims_catalog.dart';
import 'package:economic_lab/content/book/quizzes_catalog.dart';
import 'package:economic_lab/engine/formulas/investments.dart';
import 'package:economic_lab/engine/formulas/liquidity.dart';
import 'package:economic_lab/engine/money.dart';
import 'package:economic_lab/engine/rng.dart';

void main() {
  group(
    'B05: Sections 8-10 Taxes, Balance & Credit Lessons, MiniSims and Quizzes',
    () {
      test(
        '1) Lessons 8.3, 9.2, 10.2 are registered in catalog with all blocks',
        () {
          expect(kLessonsCatalog.containsKey('8.3'), isTrue);
          expect(kLessonsCatalog.containsKey('9.2'), isTrue);
          expect(kLessonsCatalog.containsKey('10.2'), isTrue);

          final l83 = kLessonsCatalog['8.3']!;
          expect(l83.sectionId, equals('sec_08'));
          expect(l83.number, equals('8.3'));
          expect(l83.title, isNotEmpty);
          expect(l83.blocks, isNotEmpty);

          final l92 = kLessonsCatalog['9.2']!;
          expect(l92.sectionId, equals('sec_09'));
          expect(l92.number, equals('9.2'));
          expect(l92.title, isNotEmpty);
          expect(l92.blocks, isNotEmpty);

          final l102 = kLessonsCatalog['10.2']!;
          expect(l102.sectionId, equals('sec_10'));
          expect(l102.number, equals('10.2'));
          expect(l102.title, isNotEmpty);
          expect(l102.blocks, isNotEmpty);
        },
      );

      test('2) Mini-simulation ms_loan_annuity computes correctly', () {
        final sim = kMiniSimsCatalog.firstWhere(
          (s) => s.id == 'ms_loan_annuity',
        );
        expect(sim.lessonId, equals('10.2'));

        final defaults = {
          for (final inp in sim.inputs) inp.key: inp.defaultValue,
        };
        final outputs = sim.calculate(defaults);

        expect(outputs['monthly_payment']?.isDefined, isTrue);
        expect(outputs['total_paid']?.isDefined, isTrue);
        expect(outputs['total_interest']?.isDefined, isTrue);
        expect(outputs['first_month_interest']?.isDefined, isTrue);

        final monthlyPayment = outputs['monthly_payment']!.valueOrNull as Money;
        // 30 000 Br, 14%, 36 мес -> 1 025.33 Br
        expect(monthlyPayment, equals(Money.fromByn(1025.33)));

        final totalPaid = outputs['total_paid']!.valueOrNull as Money;
        // 1 025.33 * 36 = 36 911.88 Br
        expect(totalPaid, equals(Money.fromByn(36911.88)));

        final totalInterest = outputs['total_interest']!.valueOrNull as Money;
        // 36 911.88 - 30 000 = 6 911.88 Br
        expect(totalInterest, equals(Money.fromByn(6911.88)));
      });

      test(
        '3) Quizzes quiz_8_3, quiz_9_2, quiz_10_2 and numeric tasks instantiate',
        () {
          final q83 = kQuizzesCatalog.firstWhere((q) => q.id == 'quiz_8_3');
          expect(q83.lessonId, equals('8.3'));
          expect(q83.choiceQuestions.length, greaterThanOrEqualTo(3));
          expect(q83.numericTasks, isNotEmpty);

          final q92 = kQuizzesCatalog.firstWhere((q) => q.id == 'quiz_9_2');
          expect(q92.lessonId, equals('9.2'));
          expect(q92.choiceQuestions.length, greaterThanOrEqualTo(3));
          expect(q92.numericTasks, isNotEmpty);

          final q102 = kQuizzesCatalog.firstWhere((q) => q.id == 'quiz_10_2');
          expect(q102.lessonId, equals('10.2'));
          expect(q102.choiceQuestions.length, greaterThanOrEqualTo(3));
          expect(q102.numericTasks, isNotEmpty);

          // 100 sets for nt_8_3_vat_payable
          final vatTask = q83.numericTasks.first;
          for (var i = 0; i < 100; i++) {
            final rng = Rng.forDay(83, i, vatTask.id);
            final inst = vatTask.instantiate(rng);
            final out = inst.paramValues['OUTPUT']!;
            final inp = inst.paramValues['INPUT']!;
            final expected = out > inp ? (out - inp) : 0.0;
            final target = inst.targets.first;
            expect(target.expectedValue, closeTo(expected, 0.01));
          }

          // 100 sets for nt_9_2_autonomy
          final autoTask = q92.numericTasks.first;
          for (var i = 0; i < 100; i++) {
            final rng = Rng.forDay(92, i, autoTask.id);
            final inst = autoTask.instantiate(rng);
            final eq = inst.paramValues['EQ']!;
            final assets = inst.paramValues['ASSETS']!;
            final rawRatio = autonomyRatio(
              equity: Money.fromByn(eq),
              totalAssets: Money.fromByn(assets),
            ).valueOrThrow;
            final expected = (rawRatio * 1000).round() / 1000.0;
            final target = inst.targets.first;
            expect(target.expectedValue, closeTo(expected, 0.001));
          }

          // 100 sets for nt_10_2_annuity
          final annTask = q102.numericTasks.first;
          for (var i = 0; i < 100; i++) {
            final rng = Rng.forDay(102, i, annTask.id);
            final inst = annTask.instantiate(rng);
            final s = inst.paramValues['S']!;
            final rate = inst.paramValues['RATE']!;
            final months = inst.paramValues['MONTHS']!.round();
            final rawMoney = monthlyAnnuityPayment(
              principal: Money.fromByn(s),
              annualInterestRate: rate / 100.0,
              termMonths: months,
            ).valueOrThrow;
            final target = inst.targets.first;
            expect(target.expectedValue, closeTo(rawMoney.toByn(), 0.01));
          }
        },
      );
    },
  );
}
