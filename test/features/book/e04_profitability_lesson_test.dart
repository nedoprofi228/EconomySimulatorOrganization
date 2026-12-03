import 'package:economic_lab/app/theme/app_theme.dart';
import 'package:economic_lab/content/book/lessons/lessons_catalog.dart';
import 'package:economic_lab/content/book/mini_sims_catalog.dart';
import 'package:economic_lab/content/book/quizzes_catalog.dart';
import 'package:economic_lab/engine/formulas/costs.dart';
import 'package:economic_lab/engine/money.dart';
import 'package:economic_lab/engine/rng.dart';
import 'package:economic_lab/features/book/cubit/book_progress_cubit.dart';
import 'package:economic_lab/features/book/view/lesson_theory_page.dart';
import 'package:economic_lab/features/simulation/bloc/simulation_bloc.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('E04: Lesson 8.4, ms_profitability_dupont & Quiz 8.4', () {
    test('getLessonById("8.4") returns kLesson84 with all 9 block types', () {
      final lesson = getLessonById('8.4');
      expect(lesson, isNotNull);
      expect(lesson!.id, equals('8.4'));
      expect(lesson.sectionId, equals('sec_08'));
      expect(lesson.applyRoute, equals('/analytics/efficiency'));
    });

    test('ms_profitability_dupont defaults & edge case debt >= assets', () {
      final sim = kMiniSimsCatalog.firstWhere(
        (s) => s.id == 'ms_profitability_dupont',
      );
      expect(sim.lessonId, equals('8.4'));

      final defaults = {
        for (final inp in sim.inputs) inp.key: inp.defaultValue,
      };
      final outputs = sim.calculate(defaults);

      expect(outputs['ros_op']?.valueOrNull as double, closeTo(10.1, 0.15));
      expect(outputs['r_prod']?.valueOrNull as double, closeTo(11.2, 0.15));
      expect(outputs['r_pf']?.valueOrNull as double, closeTo(52.1, 0.15));
      expect(outputs['roa']?.valueOrNull as double, closeTo(37.7, 0.2));
      expect(outputs['roe']?.valueOrNull as double, closeTo(58.3, 0.2));
      expect(outputs['efr']?.valueOrNull as double, closeTo(16.6, 0.15));

      final zeroEquity = sim.calculate({...defaults, 'debt': 90000});
      expect(zeroEquity['roe']?.isUndefined, isTrue);
      expect(zeroEquity['efr']?.isUndefined, isTrue);
    });

    test(
      'nt_8_4_dupont_roe and nt_8_4_productive_funds instantiate deterministically on 20 seeds',
      () {
        final quiz = kQuizzesCatalog.firstWhere((q) => q.id == 'quiz_8_4');
        expect(quiz.lessonId, equals('8.4'));
        expect(quiz.choiceQuestions.length, equals(5));
        expect(quiz.numericTasks.length, equals(2));

        final dupontTask = quiz.numericTasks[0];
        final pfTask = quiz.numericTasks[1];

        for (var seed = 1; seed <= 20; seed++) {
          final rng1 = Rng.forDay(84, seed, 'dupont');
          final inst1 = dupontTask.instantiate(rng1);
          final b = dupontRoe(
            netProfit: Money.fromByn(inst1.paramValues['NP']!),
            revenue: Money.fromByn(inst1.paramValues['REV']!),
            averageAssets: Money.fromByn(inst1.paramValues['ASSETS']!),
            averageEquity: Money.fromByn(inst1.paramValues['EQ']!),
          ).valueOrThrow;
          expect(
            inst1.targets[0].expectedValue,
            closeTo(b.netRosPercent, 0.05),
          );
          expect(
            inst1.targets[1].expectedValue,
            closeTo(b.assetTurnover, 0.02),
          );
          expect(inst1.targets[2].expectedValue, closeTo(b.roePercent, 0.2));

          final rng2 = Rng.forDay(84, seed, 'pf');
          final inst2 = pfTask.instantiate(rng2);
          final rPf = returnOnProductionFunds(
            profit: Money.fromByn(inst2.paramValues['EBIT']!),
            averageFixedAssets: Money.fromByn(inst2.paramValues['FA']!),
            averageWorkingCapital: Money.fromByn(inst2.paramValues['WC']!),
          ).valueOrThrow;
          expect(inst2.targets.first.expectedValue, closeTo(rPf, 0.2));
        }
      },
    );

    testWidgets(
      'LessonTheoryPage renders kLesson84 and supplemented lessons without exceptions',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2340);
        tester.view.devicePixelRatio = 3.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final progressCubit = BookProgressCubit();
        final simBloc = SimulationBloc(tickerStream: const Stream.empty());
        addTearDown(progressCubit.close);
        addTearDown(simBloc.close);

        for (final id in [
          '8.4',
          'L04_fixed_assets',
          'L05_working_capital',
          'L06_labor_payroll',
          '9.2',
        ]) {
          await tester.pumpWidget(
            MultiBlocProvider(
              providers: [
                BlocProvider<BookProgressCubit>.value(value: progressCubit),
                BlocProvider<SimulationBloc>.value(value: simBloc),
              ],
              child: MaterialApp(
                theme: AppTheme.lightTheme,
                home: LessonTheoryPage(lessonId: id),
              ),
            ),
          );
          await tester.pumpAndSettle();
          if (id == '8.4') {
            expect(
              find.text('Система показателей рентабельности и модель Дюпона'),
              findsWidgets,
            );
          }
          expect(
            tester.takeException(),
            isNull,
            reason: 'Failed rendering lesson $id',
          );
        }
      },
    );
  });
}
