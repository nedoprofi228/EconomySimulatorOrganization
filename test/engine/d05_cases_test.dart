import 'package:economic_lab/core/storage/save_storage.dart';
import 'package:economic_lab/engine/accounting/statements.dart';
import 'package:economic_lab/engine/cases/case_definition.dart';
import 'package:economic_lab/engine/cases/case_evaluator.dart';
import 'package:economic_lab/engine/cases/cases_catalog.dart';
import 'package:economic_lab/engine/money.dart';
import 'package:economic_lab/engine/settings/realism_settings.dart';
import 'package:economic_lab/features/simulation/bloc/simulation_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('D05: CasesCatalog & initialization of all 4 educational cases', () {
    test(
      'all 4 cases exist and initialize with strictly balanced opening balance sheet',
      () {
        expect(CasesCatalog.all.length, equals(4));
        expect(
          CasesCatalog.all.map((c) => c.id).toList(),
          equals([
            'case_01_start',
            'case_02_shock',
            'case_03_capex',
            'case_04_crisis',
          ]),
        );

        for (final def in CasesCatalog.all) {
          final sim = createSimulationForCase(def, seed: 42);
          sim.enterprise.assertInvariants();
          final bs = generateBalanceSheet(
            sim.enterprise.ledger,
            asOf: sim.currentDate,
          );
          expect(bs.isBalanced, isTrue, reason: '${def.id} opening balance');
          expect(sim.enterprise.activeCaseId, equals(def.id));

          final eval = evaluateCase(sim.enterprise, def);
          expect(eval.goals.length, equals(3));
          expect(eval.isTermCompleted, isFalse);
          expect(eval.verdict, equals(CaseVerdict.inProgress));
        }
      },
    );

    test(
      'case_01_start has 12 000 Br cash, realistic without cold start, 6 months',
      () {
        final sim = createSimulationForCase(CasesCatalog.case01Start);
        expect(sim.enterprise.totalCash, equals(const Money(1200000)));
        expect(sim.enterprise.settings.realism.coldStartRampUp, isFalse);
        expect(sim.enterprise.settings.realism.reputationMemory, isTrue);
        expect(CasesCatalog.case01Start.durationMonths, equals(6));
      },
    );

    test(
      'case_02_shock has 8 500 Br cash, 9% inflation, guaranteed E01 (~day 40) & E03 (~day 110)',
      () {
        final sim = createSimulationForCase(CasesCatalog.case02Shock, seed: 42);
        expect(sim.enterprise.totalCash, equals(const Money(850000)));
        expect(
          sim.enterprise.settings.simulation.purchaseInflationYearly,
          closeTo(0.09, 1e-6),
        );

        var sawE01 = false;
        var sawE03 = false;
        for (var d = 0; d < 125; d++) {
          sim.step();
          if (sim.pendingEvent != null) {
            final ev = sim.pendingEvent!;
            if (ev.id == 'E01_flour_price') sawE01 = true;
            if (ev.id == 'E03_new_competitor') sawE03 = true;
            sim.eventsSystem.selectChoice(
              enterprise: sim.enterprise,
              eventId: ev.id,
              choiceId: ev.defaultChoiceId ?? ev.choices.first.id,
              seed: sim.seed,
              dayIndex: sim.dayIndex,
            );
          }
        }
        expect(sawE01, isTrue);
        expect(sawE03, isTrue);
      },
    );

    test(
      'case_03_capex starts with oven at 55% and 10 000 Br cash for 12 months',
      () {
        final sim = createSimulationForCase(CasesCatalog.case03Capex);
        expect(sim.enterprise.totalCash, equals(const Money(1000000)));
        expect(sim.enterprise.equipmentCondition['oven'], closeTo(0.55, 1e-6));
        expect(CasesCatalog.case03Capex.durationMonths, equals(12));
      },
    );

    test(
      'case_04_crisis starts with 2 800 Br cash, 3 400 Br overdue obligation, -18% demand, and stays balanced',
      () {
        final sim = createSimulationForCase(CasesCatalog.case04Crisis);
        expect(sim.enterprise.totalCash, equals(const Money(280000)));
        expect(sim.enterprise.totalOverdueAmount, equals(const Money(340000)));
        expect(sim.enterprise.demandMultipliers['all'], closeTo(0.82, 1e-6));
        expect(
          sim.enterprise.settings.realism.difficulty,
          equals(SimDifficulty.hard),
        );

        // Прогон нескольких дней подтверждает сбалансированность и частичное погашение просрочки
        sim.runDays(10);
        final bs = generateBalanceSheet(
          sim.enterprise.ledger,
          asOf: sim.currentDate,
        );
        expect(bs.isBalanced, isTrue);
        final crisisObligation = sim.enterprise.obligations.firstWhere(
          (o) => o.id == 'case04_overdue_supplier',
        );
        expect(crisisObligation.paidAmount.kopecks, greaterThan(0));
        expect(crisisObligation.remainingAmount.kopecks, lessThan(340000));
      },
    );
  });

  group('D05: CaseEvaluator completion & SimulationBloc/SaveStorage integration', () {
    test(
      'evaluateCase detects term completion at durationMonths and computes verdict',
      () {
        final sim = createSimulationForCase(
          CasesCatalog.case01Start,
          difficulty: SimDifficulty.textbook,
          seed: 42,
        );
        // Отключаем паузу на событиях, прогоняем 6 месяцев (~181 день: 31+28+31+30+31+30 = 181)
        for (var d = 0; d < 185; d++) {
          sim.step();
          if (sim.pendingEvent != null) {
            final ev = sim.pendingEvent!;
            sim.eventsSystem.selectChoice(
              enterprise: sim.enterprise,
              eventId: ev.id,
              choiceId: ev.defaultChoiceId ?? ev.choices.first.id,
              seed: sim.seed,
              dayIndex: sim.dayIndex,
            );
          }
          if (sim.enterprise.monthlyReports.length >=
              CasesCatalog.case01Start.durationMonths) {
            break;
          }
        }

        final eval = evaluateCase(sim.enterprise, CasesCatalog.case01Start);
        expect(eval.isTermCompleted, isTrue);
        expect(eval.elapsedMonths, equals(6));
        expect(eval.verdict, isNot(equals(CaseVerdict.inProgress)));
      },
    );

    test(
      'SimulationBloc CaseStarted sets activeCaseId, caseEvaluation, and persists activeCaseId in SaveStorage',
      () async {
        final storage = SaveStorage(useInMemoryOnly: true);
        final bloc = SimulationBloc(
          saveStorage: storage,
          tickerStream: const Stream.empty(),
        );
        addTearDown(bloc.close);

        bloc.add(
          const CaseStarted(
            caseDefinition: CasesCatalog.case02Shock,
            difficulty: SimDifficulty.realistic,
            seed: 77,
          ),
        );
        await Future<void>.delayed(const Duration(milliseconds: 20));

        expect(bloc.state.status, equals(SimulationStatus.running));
        expect(
          bloc.simulation?.enterprise.activeCaseId,
          equals('case_02_shock'),
        );
        expect(bloc.state.view?.caseEvaluation, isNotNull);
        expect(
          bloc.state.view?.caseEvaluation?.caseDefinition.id,
          equals('case_02_shock'),
        );

        bloc.add(const ManualSaveRequested(slot: 'case_slot'));
        await Future<void>.delayed(const Duration(milliseconds: 20));

        final saved = await storage.loadGame('case_slot');
        expect(saved?.activeCaseId, equals('case_02_shock'));

        // Загрузка сохранения восстанавливает activeCaseId и forcedEventDays
        bloc.add(const GameLoaded('case_slot'));
        await Future<void>.delayed(const Duration(milliseconds: 20));
        expect(
          bloc.simulation?.enterprise.activeCaseId,
          equals('case_02_shock'),
        );
        expect(
          bloc.state.view?.caseEvaluation?.caseDefinition.id,
          equals('case_02_shock'),
        );
      },
    );
  });
}
