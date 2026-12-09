import 'dart:io';

import 'package:economic_lab/app/app.dart';
import 'package:economic_lab/app/router.dart';
import 'package:economic_lab/app/theme/app_theme.dart';
import 'package:economic_lab/core/storage/save_storage.dart';
import 'package:economic_lab/engine/cases/case_definition.dart';
import 'package:economic_lab/engine/cases/cases_catalog.dart';
import 'package:economic_lab/engine/decisions/decision.dart';
import 'package:economic_lab/engine/money.dart';
import 'package:economic_lab/engine/settings/realism_settings.dart';
import 'package:economic_lab/features/book/cubit/book_progress_cubit.dart';
import 'package:economic_lab/features/book/view/desktop_book_studio_page.dart';
import 'package:economic_lab/features/cases/view/case_debrief_dialog.dart';
import 'package:economic_lab/features/cases/view/cases_launcher_page.dart';
import 'package:economic_lab/features/events/widgets/desktop_event_modal.dart';
import 'package:economic_lab/features/simulation/bloc/simulation_bloc.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  void setViewport(WidgetTester tester, Size size) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  group('D12: Cases Launcher 2x2, Debrief Dialog & Desktop E2E', () {
    testWidgets(
      '1440x900 idle HomePage shows CasesLauncherPage 2x2 grid, difficulty chips & 3 modes',
      (tester) async {
        setViewport(tester, const Size(1440, 900));
        final storage = SaveStorage(useInMemoryOnly: true);
        final bloc = SimulationBloc(
          saveStorage: storage,
          tickerStream: const Stream.empty(),
        );
        final bookCubit = BookProgressCubit(saveStorage: storage);
        addTearDown(bloc.close);
        addTearDown(bookCubit.close);

        final router = createAppRouter(initialLocation: AppRoutePaths.home);
        await tester.pumpWidget(
          EconomicLabApp(
            router: router,
            simulationBloc: bloc,
            bookProgressCubit: bookCubit,
            saveStorage: storage,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('cases_launcher_page')), findsOneWidget);
        expect(find.byType(CasesLauncherPage), findsOneWidget);

        // Все 4 карточки кейсов отображаются на сетке 2x2
        for (final c in CasesCatalog.all) {
          expect(find.byKey(Key('case_card_${c.id}')), findsOneWidget);
          expect(find.text(c.title), findsOneWidget);
        }

        // Переключение выбора на Кейс 3
        await tester.tap(find.byKey(const Key('case_card_case_03_capex')));
        await tester.pumpAndSettle();
        expect(
          find.text('Параметры запуска · Кейс 3 (12 мес.)'),
          findsOneWidget,
        );
        expect(find.text('Печь изношена (55%)'), findsOneWidget);

        // Переключение сложности на hard открывает переключатель авто-плана
        await tester.tap(find.byKey(const Key('difficulty_chip_hard')));
        await tester.pumpAndSettle();
        expect(find.text('Авто-план на праздники (E11)'), findsOneWidget);

        // Режим «Свободная лаборатория»
        await tester.tap(find.byKey(const Key('cases_mode_sandbox')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('cases_sandbox_panel')), findsOneWidget);
        expect(find.byKey(const Key('launch_sandbox_btn')), findsOneWidget);

        // Режим «Загрузить сохранение»
        await tester.tap(find.byKey(const Key('cases_mode_saves')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('cases_saves_panel')), findsOneWidget);
        expect(find.text('Сохранённых сессий пока нет'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      '800x600 idle HomePage keeps mobile FirstLaunchView instead of CasesLauncherPage',
      (tester) async {
        setViewport(tester, const Size(800, 600));
        final storage = SaveStorage(useInMemoryOnly: true);
        final bloc = SimulationBloc(
          saveStorage: storage,
          tickerStream: const Stream.empty(),
        );
        final bookCubit = BookProgressCubit(saveStorage: storage);
        addTearDown(bloc.close);
        addTearDown(bookCubit.close);

        final router = createAppRouter(initialLocation: AppRoutePaths.home);
        await tester.pumpWidget(
          EconomicLabApp(
            router: router,
            simulationBloc: bloc,
            bookProgressCubit: bookCubit,
            saveStorage: storage,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('cases_launcher_page')), findsNothing);
        expect(find.text('Добро пожаловать!'), findsOneWidget);
      },
    );

    testWidgets(
      'CasesLauncherPage shows autosave banner and resumes saved session into Simulator',
      (tester) async {
        setViewport(tester, const Size(1440, 900));
        final storage = SaveStorage(useInMemoryOnly: true);
        final sim = createSimulationForCase(
          CasesCatalog.case01Start,
          difficulty: SimDifficulty.textbook,
          seed: 42,
        )..runDays(1);
        if (sim.pendingEvent != null) {
          sim.eventsSystem.selectChoice(
            enterprise: sim.enterprise,
            eventId: sim.pendingEvent!.id,
            choiceId: sim.pendingEvent!.defaultChoiceId ?? 'A',
            seed: sim.seed,
            dayIndex: sim.enterprise.dayIndex,
          );
        }
        expect(sim.pendingEvent, isNull);
        await storage.saveGame(
          SaveStorage.autosaveSlot,
          SimulationSave(
            presetId: 'bakery_default',
            seed: sim.seed,
            createdAt: '2026-01-04T12:00:00Z',
            virtualDate: sim.currentDate.toString(),
            speed: 1,
            state: sim.toJson(),
            title: 'Пекарня «Успех»',
            activeCaseId: sim.enterprise.activeCaseId,
          ),
        );

        final bloc = SimulationBloc(
          saveStorage: storage,
          tickerStream: const Stream.empty(),
        );
        final bookCubit = BookProgressCubit(saveStorage: storage);
        addTearDown(bloc.close);
        addTearDown(bookCubit.close);

        final router = createAppRouter(initialLocation: AppRoutePaths.home);
        await tester.pumpWidget(
          EconomicLabApp(
            router: router,
            simulationBloc: bloc,
            bookProgressCubit: bookCubit,
            saveStorage: storage,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('cases_autosave_banner')), findsOneWidget);
        await tester.tap(find.byKey(const Key('cases_continue_autosave_btn')));
        await tester.pumpAndSettle();

        expect(bloc.state.status, SimulationStatus.paused);
        expect(
          bloc.simulation?.enterprise.activeCaseId,
          CasesCatalog.case01Start.id,
        );
      },
    );

    testWidgets(
      'CaseDebriefDialog shows verdict, KPIs, exports .md report & exits to sandbox',
      (tester) async {
        setViewport(tester, const Size(1440, 900));
        final storage = SaveStorage(useInMemoryOnly: true);
        final sim = createSimulationForCase(
          CasesCatalog.case01Start,
          difficulty: SimDifficulty.textbook,
          seed: 42,
        )..runDays(65);
        final bloc = SimulationBloc(
          saveStorage: storage,
          tickerStream: const Stream.empty(),
          initialSimulation: sim,
        );
        addTearDown(bloc.close);

        final tmpDir = Directory.systemTemp.createTempSync('econ_debrief_');
        addTearDown(() {
          if (tmpDir.existsSync()) {
            tmpDir.deleteSync(recursive: true);
          }
        });

        final baseEval = bloc.state.view!.caseEvaluation!;
        final completedEval = CaseEvaluationResult(
          caseDefinition: baseEval.caseDefinition,
          goals: baseEval.goals,
          elapsedMonths: baseEval.caseDefinition.durationMonths,
          totalMonths: baseEval.caseDefinition.durationMonths,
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
                  evaluation: completedEval,
                  simView: bloc.state.view!,
                  simulation: sim,
                  exportDirectoryOverride: tmpDir,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('case_debrief_dialog')), findsOneWidget);
        expect(find.text('Выполнено частично'), findsOneWidget);
        for (final g in CasesCatalog.case01Start.goals) {
          expect(find.text(g.title), findsOneWidget);
        }

        // Экспорт .md справки для преподавателя
        await tester.tap(find.byKey(const Key('debrief_export_md_btn')));
        await tester.pumpAndSettle();
        final exportedFile = File(
          '${tmpDir.path}/case_debrief_${CasesCatalog.case01Start.id}.md',
        );
        expect(exportedFile.existsSync(), isTrue);
        final mdContent = exportedFile.readAsStringSync();
        expect(mdContent, contains('# Итоговая справка по учебному кейсу'));
        expect(mdContent, contains(CasesCatalog.case01Start.title));

        // Переход из кейса в свободную лабораторию
        await tester.tap(find.byKey(const Key('debrief_sandbox_btn')));
        await tester.pumpAndSettle();
        expect(bloc.simulation?.enterprise.activeCaseId, isNull);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'E2E Desktop flow: launch Case 2 -> run 62 days (handle E01) -> Management -> Analytics -> Book',
      (tester) async {
        setViewport(tester, const Size(1440, 900));
        final storage = SaveStorage(useInMemoryOnly: true);
        final bloc = SimulationBloc(
          saveStorage: storage,
          tickerStream: const Stream.empty(),
        );
        final bookCubit = BookProgressCubit(saveStorage: storage);
        addTearDown(bloc.close);
        addTearDown(bookCubit.close);

        final router = createAppRouter(initialLocation: AppRoutePaths.home);
        await tester.pumpWidget(
          EconomicLabApp(
            router: router,
            simulationBloc: bloc,
            bookProgressCubit: bookCubit,
            saveStorage: storage,
          ),
        );
        await tester.pumpAndSettle();

        // 1. Запускаем Кейс 2 («Ценовой шок») со стартового экрана 2x2
        expect(
          find.byKey(const Key('start_case_case_02_shock')),
          findsOneWidget,
        );
        await tester.ensureVisible(
          find.byKey(const Key('start_case_case_02_shock')),
        );
        await tester.tap(find.byKey(const Key('start_case_case_02_shock')));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('desktop_scaffold')), findsOneWidget);
        expect(
          bloc.simulation?.enterprise.activeCaseId,
          CasesCatalog.case02Shock.id,
        );
        expect(bloc.state.view?.cash, const Money(850000));

        // Ставим на паузу для пошагового прогона дней
        bloc.add(const PauseToggled());
        await tester.pump();

        var sawEventModal = false;
        for (
          var iter = 0;
          iter < 120 && (bloc.simulation?.dayIndex ?? 0) < 62;
          iter++
        ) {
          bloc.add(const StepOneDayRequested());
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 10));

          expect(
            bloc.state.status,
            isNot(SimulationStatus.collapsed),
            reason: 'Unexpected collapse at day ${bloc.simulation?.dayIndex}',
          );

          if (bloc.state.status == SimulationStatus.awaitingDecision) {
            await tester.pumpAndSettle();
            expect(find.byType(DesktopEventModal), findsOneWidget);
            sawEventModal = true;

            await tester.ensureVisible(
              find.byKey(const Key('desktop_event_apply_btn')),
            );
            await tester.tap(find.byKey(const Key('desktop_event_apply_btn')));
            await tester.pumpAndSettle();
            expect(
              find.byKey(const Key('desktop_decision_result_modal')),
              findsOneWidget,
            );
            await tester.tap(find.textContaining('Продолжить симуляцию'));
            await tester.pumpAndSettle();

            if (bloc.state.status == SimulationStatus.running) {
              bloc.add(const PauseToggled());
              await tester.pump();
            }
          }
        }
        expect(
          bloc.simulation?.dayIndex,
          greaterThanOrEqualTo(62),
          reason:
              'Stopped at day=${bloc.simulation?.dayIndex}, status=${bloc.state.status}, pending=${bloc.simulation?.pendingEvent?.id}',
        );

        expect(sawEventModal, isTrue);
        expect(
          bloc.simulation!.enterprise.monthlyReports.length,
          greaterThanOrEqualTo(2),
        );

        // 2. Переход в «Управление»: включаем вечернюю уценку -20%
        await tester.tap(find.byKey(const Key('sidebar_item_management')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('desktop_management_view')),
          findsOneWidget,
        );

        await tester.tap(find.byKey(const Key('mgmt_desktop_tab_1')));
        await tester.pumpAndSettle();
        await tester.ensureVisible(
          find.byKey(const Key('evening_discount_chip_20')),
        );
        await tester.tap(find.byKey(const Key('evening_discount_chip_20')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('desktop_mgmt_apply_btn')));
        await tester.pumpAndSettle();

        expect(
          bloc.simulation!.pendingDecisions.any(
            (d) =>
                d is SetEveningDiscount &&
                (d.discountPercent - 0.20).abs() < 1e-6,
          ),
          isTrue,
        );

        // 3. Переход в «Отчёты и аналитика»: видны 2 закрытых месяца, CVP и РБ нормативы
        await tester.tap(find.byKey(const Key('sidebar_item_analytics')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('desktop_analytics_workspace')),
          findsOneWidget,
        );
        expect(find.byKey(const Key('analytics_cvp_card')), findsOneWidget);
        expect(
          find.byKey(const Key('analytics_rb_benchmarks_card')),
          findsOneWidget,
        );

        // 4. Переход в «Экономическая книга»: открывается 3-панельная студия
        await tester.tap(find.byKey(const Key('sidebar_item_book')));
        await tester.pumpAndSettle();
        expect(find.byType(DesktopBookStudioPage), findsOneWidget);
        expect(find.byKey(const Key('desktop_book_nav_pane')), findsOneWidget);
        expect(
          find.byKey(const Key('desktop_book_reader_pane')),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'DesktopScaffold automatically opens CaseDebriefDialog when a case finishes its full term',
      (tester) async {
        setViewport(tester, const Size(1440, 900));
        final storage = SaveStorage(useInMemoryOnly: true);
        final sim = createSimulationForCase(
          CasesCatalog.case01Start,
          difficulty: SimDifficulty.textbook,
          seed: 42,
        );
        // Почти весь 6-месячный срок (до 30 июня) — остаётся несколько дней
        for (var d = 0; d < 178; d++) {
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
        expect(sim.pendingEvent, isNull);
        expect(sim.enterprise.monthlyReports.length, lessThan(6));

        final bloc = SimulationBloc(
          saveStorage: storage,
          tickerStream: const Stream.empty(),
          initialSimulation: sim,
        );
        final bookCubit = BookProgressCubit(saveStorage: storage);
        addTearDown(bloc.close);
        addTearDown(bookCubit.close);

        final router = createAppRouter(
          initialLocation: AppRoutePaths.simulator,
        );
        await tester.pumpWidget(
          EconomicLabApp(
            router: router,
            simulationBloc: bloc,
            bookProgressCubit: bookCubit,
            saveStorage: storage,
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('case_debrief_dialog')), findsNothing);

        var guard = 0;
        while (!(bloc.state.view?.caseEvaluation?.isFinished ?? false) &&
            guard < 25) {
          guard++;
          if (bloc.state.status == SimulationStatus.awaitingDecision) {
            await tester.pumpAndSettle();
            if (find.byType(DesktopEventModal).evaluate().isNotEmpty) {
              await tester.ensureVisible(
                find.byKey(const Key('desktop_event_apply_btn')),
              );
              await tester.tap(
                find.byKey(const Key('desktop_event_apply_btn')),
              );
              await tester.pumpAndSettle();
              await tester.tap(find.textContaining('Продолжить симуляцию'));
              await tester.pumpAndSettle();
              if (bloc.state.status == SimulationStatus.running) {
                bloc.add(const PauseToggled());
                await tester.pump();
              }
            } else if (bloc.state.view?.activeEvent != null) {
              bloc.add(
                EventChoiceSelected(
                  bloc.state.view!.activeEvent!.id,
                  bloc.state.view!.activeEvent!.defaultChoiceId ?? 'A',
                ),
              );
              await tester.pump();
            }
          } else {
            bloc.add(const StepOneDayRequested());
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 10));
          }
        }

        expect(bloc.state.view?.caseEvaluation?.isFinished, isTrue);
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('case_debrief_dialog')),
          findsOneWidget,
          reason:
              'eval=${bloc.state.view?.caseEvaluation?.verdict}, status=${bloc.state.status}, monthReports=${bloc.simulation?.enterprise.monthlyReports.length}',
        );
        expect(tester.takeException(), isNull);
      },
    );
  });
}
