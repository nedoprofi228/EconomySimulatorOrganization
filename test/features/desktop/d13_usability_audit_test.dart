import 'package:economic_lab/app/app.dart';
import 'package:economic_lab/app/router.dart';
import 'package:economic_lab/app/theme/app_theme.dart';
import 'package:economic_lab/core/storage/save_storage.dart';
import 'package:economic_lab/engine/calendar.dart';
import 'package:economic_lab/engine/cases/case_definition.dart';
import 'package:economic_lab/engine/cases/case_evaluator.dart';
import 'package:economic_lab/engine/cases/cases_catalog.dart';
import 'package:economic_lab/engine/events/active_contract.dart';
import 'package:economic_lab/engine/events/catalog/events_catalog.dart';
import 'package:economic_lab/engine/events/effect.dart';
import 'package:economic_lab/engine/model/game_event.dart';
import 'package:economic_lab/engine/model/obligation.dart';
import 'package:economic_lab/engine/money.dart';
import 'package:economic_lab/engine/settings/realism_settings.dart';
import 'package:economic_lab/engine/simulation.dart';
import 'package:economic_lab/features/book/cubit/book_progress_cubit.dart';
import 'package:economic_lab/features/book/view/desktop_book_studio_page.dart';
import 'package:economic_lab/features/cases/view/case_debrief_dialog.dart';
import 'package:economic_lab/features/events/view/economic_event_page.dart';
import 'package:economic_lab/features/management/cubit/management_cubit.dart';
import 'package:economic_lab/features/management/widgets/desktop/desktop_management_view.dart';
import 'package:economic_lab/features/simulation/bloc/simulation_bloc.dart';
import 'package:flutter/material.dart' hide Simulation;
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Simulation buildPopulatedSimulation({
    CaseDefinition? caseDef,
    int days = 65,
  }) {
    final sim = createSimulationForCase(
      caseDef ?? CasesCatalog.case02Shock,
      difficulty: caseDef?.defaultDifficulty ?? SimDifficulty.realistic,
      seed: 42,
    );
    for (var i = 0; i < days; i++) {
      sim.step();
      if (sim.pendingEvent != null) {
        sim.eventsSystem.selectChoice(
          enterprise: sim.enterprise,
          eventId: sim.pendingEvent!.id,
          choiceId: sim.pendingEvent!.defaultChoiceId ?? 'A',
          seed: sim.seed,
          dayIndex: sim.enterprise.dayIndex,
        );
      }
    }
    return sim;
  }

  Future<void> pumpFrames(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
  }

  Future<List<String>> auditRoutesAtViewport(
    WidgetTester tester, {
    required Size viewport,
    double textScale = 1.0,
  }) async {
    final issues = <String>[];
    final prevOnError = FlutterError.onError;
    String currentContext = 'init';

    FlutterError.onError = (FlutterErrorDetails details) {
      final str = details.toString();
      final lines = str
          .split('\n')
          .where(
            (l) =>
                l.contains('overflowed') ||
                l.contains('creator:') ||
                l.contains('lib/features/') ||
                l.contains('lib/app/'),
          )
          .take(4)
          .join(' | ');
      issues.add(
        '[$viewport scale=$textScale @ $currentContext] ${details.exceptionAsString().split('\n').first} -> $lines',
      );
    };

    try {
      tester.view.physicalSize = viewport;
      tester.view.devicePixelRatio = 1.0;

      final sim = buildPopulatedSimulation(days: 65);
      final storage = SaveStorage(useInMemoryOnly: true);
      final bloc = SimulationBloc(
        saveStorage: storage,
        tickerStream: const Stream.empty(),
        initialSimulation: sim,
      );
      final bookCubit = BookProgressCubit(saveStorage: storage);
      addTearDown(bloc.close);
      addTearDown(bookCubit.close);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final router = createAppRouter(initialLocation: AppRoutePaths.simulator);
      addTearDown(router.dispose);

      await tester.pumpWidget(
        MediaQuery(
          data: MediaQueryData(
            size: viewport,
            textScaler: TextScaler.linear(textScale),
          ),
          child: EconomicLabApp(
            router: router,
            simulationBloc: bloc,
            bookProgressCubit: bookCubit,
            saveStorage: storage,
          ),
        ),
      );
      await pumpFrames(tester);

      Future<void> visitRoute(String label, String path) async {
        currentContext = label;
        router.go(path);
        await pumpFrames(tester);
        final ex = tester.takeException();
        if (ex != null) {
          issues.add('[$viewport scale=$textScale @ $label] Exception: $ex');
        }
      }

      await visitRoute('simulator', AppRoutePaths.simulator);

      // Management + all 6 tabs visible in Wrap
      await visitRoute('management_tab_0', AppRoutePaths.management);
      for (var t = 1; t < 6; t++) {
        currentContext = 'management_tab_$t';
        final tabFinder = find.byKey(Key('mgmt_desktop_tab_$t'));
        if (tabFinder.evaluate().isNotEmpty) {
          final center = tester.getCenter(tabFinder);
          if (center.dx > viewport.width || center.dx < 0) {
            issues.add(
              '[$viewport scale=$textScale @ $currentContext] UX: Tab offscreen horizontally at dx=${center.dx.toStringAsFixed(0)}',
            );
          }
          await tester.tap(tabFinder, warnIfMissed: false);
          await pumpFrames(tester);
          final ex = tester.takeException();
          if (ex != null) {
            issues.add('[$viewport scale=$textScale @ mgmt_tab_$t] $ex');
          }
        }
      }

      // Analytics + all 9 tabs visible in Wrap
      await visitRoute('analytics_tab_0', AppRoutePaths.analytics);
      for (var t = 1; t < 9; t++) {
        currentContext = 'analytics_tab_$t';
        final tabFinder = find.byKey(Key('analytics_desktop_tab_$t'));
        if (tabFinder.evaluate().isNotEmpty) {
          final center = tester.getCenter(tabFinder);
          if (center.dx > viewport.width || center.dx < 0) {
            issues.add(
              '[$viewport scale=$textScale @ $currentContext] UX: Tab offscreen horizontally at dx=${center.dx.toStringAsFixed(0)}',
            );
          }
          await tester.tap(tabFinder, warnIfMissed: false);
          await pumpFrames(tester);
          final ex = tester.takeException();
          if (ex != null) {
            issues.add('[$viewport scale=$textScale @ analytics_tab_$t] $ex');
          }
        }
      }

      // Book Studio + Quiz modal + Dictionary mode
      await visitRoute('book_studio', AppRoutePaths.book);
      final quizBtn = find.byKey(const Key('book_desktop_quiz_btn'));
      if (quizBtn.evaluate().isNotEmpty) {
        currentContext = 'book_quiz_modal';
        await tester.tap(quizBtn, warnIfMissed: false);
        await pumpFrames(tester);
        final closeFinder = find.byIcon(Icons.close);
        if (closeFinder.evaluate().isNotEmpty) {
          await tester.tap(closeFinder.first, warnIfMissed: false);
          await pumpFrames(tester);
        }
      }
      final dictBtn = find.byKey(const Key('book_desktop_dictionary_btn'));
      if (dictBtn.evaluate().isNotEmpty) {
        currentContext = 'book_dictionary';
        await tester.tap(dictBtn, warnIfMissed: false);
        await pumpFrames(tester);
        final ex = tester.takeException();
        if (ex != null) {
          issues.add('[$viewport scale=$textScale @ book_dictionary] $ex');
        }
      }

      // Cases Launcher + modes
      await visitRoute('cases_mode_0', AppRoutePaths.cases);
      for (final modeKey in [
        'cases_mode_sandbox',
        'cases_mode_saves',
        'cases_mode_cases',
      ]) {
        currentContext = modeKey;
        final finder = find.byKey(Key(modeKey));
        if (finder.evaluate().isNotEmpty) {
          await tester.tap(finder, warnIfMissed: false);
          await pumpFrames(tester);
          final ex = tester.takeException();
          if (ex != null) {
            issues.add('[$viewport scale=$textScale @ $modeKey] $ex');
          }
        }
      }

      // Secondary routes
      await visitRoute('settings', AppRoutePaths.settings);
      await visitRoute('saves', AppRoutePaths.saves);
      await visitRoute('about', AppRoutePaths.about);
      await visitRoute('notifications', AppRoutePaths.notifications);
      await visitRoute('anticrisis', AppRoutePaths.anticrisisMeasures);
      await visitRoute('replay', AppRoutePaths.replayFromMonth);
      await visitRoute('collapse', AppRoutePaths.financialCollapse);
    } finally {
      FlutterError.onError = prevOnError;
    }

    return issues;
  }

  group('Audit: Layout Overflows, Crash Fixes & Usability Regression', () {
    test(
      'All 4 cases complete multi-month simulations without invariant errors',
      () {
        for (final caseDef in CasesCatalog.all) {
          final sim = createSimulationForCase(caseDef, seed: 42);
          final maxDays = caseDef.durationMonths * 31 + 5;
          for (var d = 0; d < maxDays; d++) {
            if (sim.enterprise.crisisLevel == CrisisLevel.bankruptcy) break;
            if (sim.enterprise.monthlyReports.length >=
                caseDef.durationMonths) {
              break;
            }
            sim.step();
            if (sim.pendingEvent != null) {
              sim.eventsSystem.selectChoice(
                enterprise: sim.enterprise,
                eventId: sim.pendingEvent!.id,
                choiceId: sim.pendingEvent!.defaultChoiceId ?? 'A',
                seed: sim.seed,
                dayIndex: sim.enterprise.dayIndex,
              );
            }
          }
          final eval = evaluateCase(sim.enterprise, caseDef);
          expect(eval.elapsedMonths, caseDef.durationMonths);
          expect(eval.isCollapsed, isFalse);
          expect(sim.enterprise.assertInvariants, returnsNormally);
        }
      },
    );

    test(
      'Obligation, ActiveContract, TariffChange & Case 4 survive JSON round-trip without SimDate Map cast errors',
      () {
        final case4 = createSimulationForCase(CasesCatalog.case04Crisis);
        final roundTrippedSim = Simulation.fromJson(case4.toJson());
        expect(
          roundTrippedSim.enterprise.obligations.first.dueDate,
          const SimDate(2025, 12, 25),
        );

        final contract = ActiveContract(
          contractId: 'c_1',
          productId: 'baton',
          qtyPerDay: 20,
          priceNet: const Money(200),
          totalDays: 10,
          daysRemaining: 5,
          paymentDelayDays: 7,
          paymentDueDate: const SimDate(2026, 2, 10),
        );
        expect(
          ActiveContract.fromJson(contract.toJson()).paymentDueDate,
          const SimDate(2026, 2, 10),
        );

        const tariff = TariffChange(
          tariff: 'electricity',
          percent: 0.1,
          effectiveDate: SimDate(2026, 3, 1),
        );
        expect(
          TariffChange.fromJson(tariff.toJson()).effectiveDate,
          const SimDate(2026, 3, 1),
        );
      },
    );

    for (final cfg in [
      (size: const Size(960, 720), scale: 1.0),
      (size: const Size(1120, 720), scale: 1.0),
      (size: const Size(1360, 840), scale: 1.0),
      (size: const Size(1440, 900), scale: 1.0),
      (size: const Size(1120, 720), scale: 1.25),
    ]) {
      testWidgets(
        'Zero layout overflows and offscreen tabs at ${cfg.size} scale=${cfg.scale}',
        (tester) async {
          final issues = await auditRoutesAtViewport(
            tester,
            viewport: cfg.size,
            textScale: cfg.scale,
          );
          expect(issues, isEmpty, reason: issues.join('\n'));
        },
      );
    }

    testWidgets(
      'Modals (EventModal, LessonSideSheet, CaseDebriefDialog) have zero overflows at 960x720 & 1120x720',
      (tester) async {
        final issues = <String>[];
        final prevOnError = FlutterError.onError;
        String ctx = 'init';
        FlutterError.onError = (d) {
          issues.add('[$ctx] ${d.exceptionAsString().split('\n').first}');
        };

        try {
          for (final size in const [Size(960, 720), Size(1120, 720)]) {
            tester.view.physicalSize = size;
            tester.view.devicePixelRatio = 1.0;

            final sim = buildPopulatedSimulation(days: 65);
            final bloc = SimulationBloc(
              saveStorage: SaveStorage(useInMemoryOnly: true),
              tickerStream: const Stream.empty(),
              initialSimulation: sim,
            );
            addTearDown(bloc.close);
            addTearDown(tester.view.resetPhysicalSize);
            addTearDown(tester.view.resetDevicePixelRatio);

            final e01 = EventsCatalog.e01FlourPrice;
            final gameEvent = GameEvent(
              id: e01.id,
              title: e01.title,
              description: e01.buildDescription(sim.enterprise),
              category: e01.category.name,
              lessonId: e01.lessonId,
              severity: e01.severity.name,
              defaultChoiceId: e01.defaultChoiceId,
              keyFigures: const {'Цена муки': '1,15 -> 1,50 Br/кг'},
              choices: e01.choices
                  .map(
                    (c) => GameEventChoice(
                      id: c.id,
                      text: c.title,
                      description: c.description,
                      costHint: c.costHint,
                      risk: c.risk.description,
                      explanation: c.explanation,
                    ),
                  )
                  .toList(),
            );

            ctx = '$size EconomicEventPage';
            await tester.pumpWidget(
              BlocProvider<SimulationBloc>.value(
                value: bloc,
                child: MaterialApp(
                  theme: AppTheme.lightTheme,
                  home: EconomicEventPage(event: gameEvent),
                ),
              ),
            );
            await pumpFrames(tester);

            ctx = '$size LessonSideSheet';
            final openLessonBtn = find.byKey(
              const Key('desktop_event_open_lesson_btn'),
            );
            if (openLessonBtn.evaluate().isNotEmpty) {
              await tester.tap(openLessonBtn, warnIfMissed: false);
              await pumpFrames(tester);
            }

            ctx = '$size CaseDebriefDialog';
            final baseEval = bloc.state.view!.caseEvaluation!;
            final doneEval = CaseEvaluationResult(
              caseDefinition: baseEval.caseDefinition,
              goals: baseEval.goals,
              elapsedMonths: baseEval.totalMonths,
              totalMonths: baseEval.totalMonths,
              isTermCompleted: true,
              isCollapsed: false,
              verdict: CaseVerdict.partial,
            );
            await tester.pumpWidget(
              BlocProvider<SimulationBloc>.value(
                value: bloc,
                child: MaterialApp(
                  theme: AppTheme.lightTheme,
                  home: Scaffold(
                    body: CaseDebriefDialog(
                      evaluation: doneEval,
                      simView: bloc.state.view!,
                      simulation: sim,
                    ),
                  ),
                ),
              ),
            );
            await pumpFrames(tester);
          }
        } finally {
          FlutterError.onError = prevOnError;
        }

        expect(issues, isEmpty, reason: issues.join('\n'));
      },
    );

    testWidgets(
      'Logic & UX regression: Replay snapshots parse, hotkeys blocked behind modal, ManagementCubit refreshes, /book/lesson opens Studio & Notifications show real data',
      (tester) async {
        tester.view.physicalSize = const Size(1360, 840);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final storage = SaveStorage(useInMemoryOnly: true);
        final sim1 = buildPopulatedSimulation(
          caseDef: CasesCatalog.case01Start,
          days: 65,
        );
        expect(sim1.monthlySnapshots.length, greaterThanOrEqualTo(2));

        final bloc = SimulationBloc(
          saveStorage: storage,
          tickerStream: const Stream.empty(),
          initialSimulation: sim1,
        );
        final bookCubit = BookProgressCubit(saveStorage: storage);
        final router = createAppRouter(
          initialLocation: AppRoutePaths.simulator,
        );
        addTearDown(bloc.close);
        addTearDown(bookCubit.close);
        addTearDown(router.dispose);

        await tester.pumpWidget(
          EconomicLabApp(
            router: router,
            simulationBloc: bloc,
            bookProgressCubit: bookCubit,
            saveStorage: storage,
          ),
        );
        await tester.pumpAndSettle();

        // 1. ReplayFromMonthPage корректно читает реальные снимки без краша
        router.push(AppRoutePaths.replayFromMonth);
        await tester.pumpAndSettle();
        expect(find.text('Ежемесячные контрольные точки'), findsOneWidget);
        expect(find.text('1 Январь 2026'), findsOneWidget);
        expect(tester.takeException(), isNull);

        // 2. Хоткеи Space / . НЕ срабатывают, пока поверх открыт оверлей ReplayFromMonth
        final dayBeforeHotkey = bloc.simulation!.dayIndex;
        await tester.sendKeyEvent(LogicalKeyboardKey.period);
        await tester.pump(const Duration(milliseconds: 50));
        expect(bloc.simulation!.dayIndex, dayBeforeHotkey);

        // Закрываем ReplayFromMonthPage
        await tester.tap(find.byIcon(Icons.arrow_back));
        await tester.pumpAndSettle();

        // 3. /notifications на ПК показывает реальные уведомления без макетной заглушки «27 апреля»
        router.push(AppRoutePaths.notifications);
        await tester.pumpAndSettle();
        expect(find.textContaining('27 апреля'), findsNothing);
        await tester.tap(find.byType(CloseButton));
        await tester.pumpAndSettle();

        // 4. Открытие /book/lesson?id=7.1 на ПК открывает DesktopBookStudioPage на уроке 7.1
        router.go('/book/lesson?id=7.1');
        await tester.pumpAndSettle();
        expect(find.byType(DesktopBookStudioPage), findsOneWidget);
        expect(find.textContaining('Методы ценообразования'), findsWidgets);

        // 5. ManagementCubit обновляет ссылку на simulation после старта нового кейса
        router.go(AppRoutePaths.management);
        await tester.pumpAndSettle();
        final mgmtCtx1 = tester.element(find.byType(DesktopManagementView));
        expect(
          identical(mgmtCtx1.read<ManagementCubit>().simulation, sim1),
          isTrue,
        );

        bloc.add(
          const CaseStarted(
            caseDefinition: CasesCatalog.case04Crisis,
            difficulty: SimDifficulty.hard,
            seed: 42,
          ),
        );
        await tester.pump(const Duration(milliseconds: 50));
        await tester.pumpAndSettle();
        final mgmtCtx2 = tester.element(find.byType(DesktopManagementView));
        expect(
          identical(
            mgmtCtx2.read<ManagementCubit>().simulation,
            bloc.simulation,
          ),
          isTrue,
        );
        expect(
          bloc.simulation!.enterprise.activeCaseId,
          CasesCatalog.case04Crisis.id,
        );
        expect(tester.takeException(), isNull);
      },
    );
  });
}
