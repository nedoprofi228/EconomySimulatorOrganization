import 'package:flutter_test/flutter_test.dart';
import 'package:economic_lab/content/book/lessons/lessons_catalog.dart';
import 'package:economic_lab/content/book/mini_sims_catalog.dart';
import 'package:economic_lab/content/book/quizzes_catalog.dart';
import 'package:economic_lab/engine/formulas/production.dart';
import 'package:economic_lab/engine/money.dart';
import 'package:economic_lab/engine/rng.dart';
import 'package:economic_lab/features/book/models/book_models.dart';

void main() {
  group(
    'B06: Sections 1, 2, 4 Basics, Fixed Assets & Staff Lessons, MiniSims and Quizzes',
    () {
      test(
        '1) Lessons 1.1, 1.2, 1.3, 2.1, 2.3, 4.1 are registered in catalog',
        () {
          final expectedIds = ['1.1', '1.2', '1.3', '2.1', '2.3', '4.1'];
          for (final id in expectedIds) {
            expect(
              kLessonsCatalog.containsKey(id),
              isTrue,
              reason: 'Lesson $id missing',
            );
            final lesson = kLessonsCatalog[id]!;
            expect(lesson.number, equals(id));
            expect(lesson.title, isNotEmpty);
            expect(lesson.blocks, isNotEmpty);
          }

          final l11 = kLessonsCatalog['1.1']!;
          expect(l11.sectionId, equals('sec_01'));

          final l12 = kLessonsCatalog['1.2']!;
          expect(l12.sectionId, equals('sec_01'));

          final l13 = kLessonsCatalog['1.3']!;
          expect(l13.sectionId, equals('sec_01'));

          final l21 = kLessonsCatalog['2.1']!;
          expect(l21.sectionId, equals('sec_02'));

          final l23 = kLessonsCatalog['2.3']!;
          expect(l23.sectionId, equals('sec_02'));
          expect(
            l23.blocks.whereType<MiniSimBlock>().first.miniSimId,
            equals('ms_equipment_to'),
          );

          final l41 = kLessonsCatalog['4.1']!;
          expect(l41.sectionId, equals('sec_04'));
        },
      );

      test('2) Production equipment utilization formulas (F024, F025)', () {
        // F024: K_э = T_ф / T_реж
        final keRes = extensiveEquipmentUtilization(
          actualOperatingHours: 180,
          regimeFundHours: 200,
        );
        expect(keRes.isDefined, isTrue);
        expect(keRes.valueOrThrow, closeTo(0.90, 0.001));

        expect(
          extensiveEquipmentUtilization(
            actualOperatingHours: 100,
            regimeFundHours: 0,
          ).isUndefined,
          isTrue,
        );
        expect(
          extensiveEquipmentUtilization(
            actualOperatingHours: -10,
            regimeFundHours: 100,
          ).isUndefined,
          isTrue,
        );

        // F024b: K_и = П_ф / П_пл
        final kiRes = intensiveEquipmentUtilization(
          actualProductivity: 40,
          plannedProductivity: 50,
        );
        expect(kiRes.isDefined, isTrue);
        expect(kiRes.valueOrThrow, closeTo(0.80, 0.001));

        expect(
          intensiveEquipmentUtilization(
            actualProductivity: 40,
            plannedProductivity: 0,
          ).isUndefined,
          isTrue,
        );

        // F025: K_инт = K_э * K_и
        final kintRes = integralEquipmentUtilization(
          extensiveCoeff: 0.90,
          intensiveCoeff: 0.80,
        );
        expect(kintRes.isDefined, isTrue);
        expect(kintRes.valueOrThrow, closeTo(0.72, 0.001));

        expect(
          integralEquipmentUtilization(
            extensiveCoeff: -0.5,
            intensiveCoeff: 0.8,
          ).isUndefined,
          isTrue,
        );
      });

      test('3) Mini-simulation ms_equipment_to computes correctly', () {
        final sim = kMiniSimsCatalog.firstWhere(
          (s) => s.id == 'ms_equipment_to',
        );
        expect(sim.lessonId, equals('2.3'));

        final defaults = {
          for (final inp in sim.inputs) inp.key: inp.defaultValue,
        };
        final outputs = sim.calculate(defaults);

        expect(outputs['annual_to_cost']?.isDefined, isTrue);
        expect(outputs['single_breakdown_loss']?.isDefined, isTrue);
        expect(outputs['expected_loss_no_to']?.isDefined, isTrue);
        expect(outputs['to_net_benefit']?.isDefined, isTrue);

        // Годовое ТО: 200 Br * 12 = 2 400 Br
        final annualTo = outputs['annual_to_cost']!.valueOrNull as Money;
        expect(annualTo, equals(Money.fromByn(2400.0)));

        // Ущерб от 1 аварии: 1800 Br + 2 дня * 842 Br = 3 484 Br
        final singleLoss =
            outputs['single_breakdown_loss']!.valueOrNull as Money;
        expect(singleLoss, equals(Money.fromByn(3484.0)));

        // Мат. ожидание без ТО при 60% вероятности: 0.60 * 3 484 = 2 090.40 Br
        final expectedLoss =
            outputs['expected_loss_no_to']!.valueOrNull as Money;
        expect(expectedLoss, equals(Money.fromByn(2090.40)));

        // Чистая выгода: 2 090.40 - 2 400 = -309.60 Br
        final netBenefit = outputs['to_net_benefit']!.valueOrNull as Money;
        expect(netBenefit, equals(Money.fromByn(-309.60)));
      });

      test(
        '4) Quizzes quiz_1_1..quiz_4_1 and numeric tasks instantiate deterministically',
        () {
          final q11 = kQuizzesCatalog.firstWhere((q) => q.id == 'quiz_1_1');
          expect(q11.choiceQuestions.length, equals(3));

          final q12 = kQuizzesCatalog.firstWhere((q) => q.id == 'quiz_1_2');
          expect(q12.choiceQuestions.length, equals(3));

          final q13 = kQuizzesCatalog.firstWhere((q) => q.id == 'quiz_1_3');
          expect(q13.choiceQuestions.length, equals(3));

          final q21 = kQuizzesCatalog.firstWhere((q) => q.id == 'quiz_2_1');
          expect(q21.choiceQuestions.length, equals(4));

          final q23 = kQuizzesCatalog.firstWhere((q) => q.id == 'quiz_2_3');
          expect(q23.choiceQuestions.length, equals(4));
          expect(q23.numericTasks, isNotEmpty);

          final q41 = kQuizzesCatalog.firstWhere((q) => q.id == 'quiz_4_1');
          expect(q41.choiceQuestions.length, equals(4));
          expect(q41.numericTasks, isNotEmpty);

          // 100 sets for nt_2_3_utilization
          final utilTask = q23.numericTasks.first;
          for (var i = 0; i < 100; i++) {
            final rng = Rng.forDay(23, i, utilTask.id);
            final inst = utilTask.instantiate(rng);
            final tf = inst.paramValues['TF']!;
            final treg = inst.paramValues['TREG']!;
            final pf = inst.paramValues['PF']!;
            final ppl = inst.paramValues['PPL']!;

            final ke = tf / treg;
            final ki = pf / ppl;
            final kint = ke * ki;
            final expected = (kint * 1000).round() / 10.0;
            final target = inst.targets.first;
            expect(target.expectedValue, closeTo(expected, 0.15));
          }

          // 100 sets for nt_4_1_turnover
          final churnTask = q41.numericTasks.first;
          for (var i = 0; i < 100; i++) {
            final rng = Rng.forDay(41, i, churnTask.id);
            final inst = churnTask.instantiate(rng);
            final navg = inst.paramValues['NAVG']!.round();
            final nvol = inst.paramValues['NVOL']!.round();
            final ndisc = inst.paramValues['NDISC']!.round();

            final expected =
                ((nvol + ndisc) / navg * 100.0 * 10).round() / 10.0;
            final target = inst.targets.first;
            expect(target.expectedValue, closeTo(expected, 0.1));
          }
        },
      );
    },
  );
}
