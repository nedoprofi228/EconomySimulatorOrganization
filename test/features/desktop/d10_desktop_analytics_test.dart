import 'dart:io';

import 'package:economic_lab/app/theme/app_theme.dart';
import 'package:economic_lab/core/export/report_exporter.dart';
import 'package:economic_lab/core/storage/save_storage.dart';
import 'package:economic_lab/engine/reports/efficiency_report.dart';
import 'package:economic_lab/engine/simulation.dart';
import 'package:economic_lab/features/reports/view/analytics_page.dart';
import 'package:economic_lab/features/reports/view/desktop_analytics_workspace.dart';
import 'package:economic_lab/features/reports/view/efficiency_page.dart';
import 'package:economic_lab/features/reports/view/reports_page.dart';
import 'package:economic_lab/features/scenarios/view/scenario_analysis_page.dart';
import 'package:economic_lab/features/simulation/bloc/simulation_bloc.dart';
import 'package:flutter/material.dart' hide Simulation;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('D10: Desktop Analytics Workspace, Comparison & Export', () {
    test(
      'ReportExporter builds Markdown, CSV and saves files to directory',
      () async {
        final sim = Simulation.fromPreset(seed: 42, registerEvents: false);
        sim.runDays(65);
        final ent = sim.enterprise;
        expect(ent.monthlyReports.length, greaterThanOrEqualTo(2));

        final prev = ent.monthlyReports[0];
        final cur = ent.monthlyReports[1];
        final eff = buildEfficiencyReport(
          enterprise: ent,
          monthlyReportIndex: 1,
        );

        final md = ReportExporter.buildMarkdownReport(
          enterpriseName: ent.preset.enterpriseName,
          periodLabel: 'Февраль 2026',
          asOfLabel: 'На 28.02.2026',
          pnl: cur.incomeStatement,
          margin: cur.marginalStatement,
          cashFlow: cur.cashFlowStatement,
          balance: cur.balanceSheet,
          efficiency: eff,
          prevPeriodLabel: 'Январь 2026',
          prevPnl: prev.incomeStatement,
          prevMargin: prev.marginalStatement,
          prevCashFlow: prev.cashFlowStatement,
          prevBalance: prev.balanceSheet,
        );
        expect(md, contains('# Финансовый отчёт'));
        expect(md, contains('Отчёт о прибылях и убытках'));
        expect(md, contains('Маржинальный анализ (CVP)'));
        expect(md, contains('К1 (текущая ликвидность)'));
        expect(md, contains('Δ %'));

        final csv = ReportExporter.buildCsvReport(
          enterpriseName: ent.preset.enterpriseName,
          periodLabel: 'Февраль 2026',
          asOfLabel: 'На 28.02.2026',
          pnl: cur.incomeStatement,
          margin: cur.marginalStatement,
          cashFlow: cur.cashFlowStatement,
          balance: cur.balanceSheet,
          efficiency: eff,
          prevPeriodLabel: 'Январь 2026',
          prevPnl: prev.incomeStatement,
          prevMargin: prev.marginalStatement,
          prevCashFlow: prev.cashFlowStatement,
          prevBalance: prev.balanceSheet,
        );
        expect(csv.startsWith('\uFEFF'), isTrue);
        expect(csv, contains('ОПиУ;Выручка без НДС;'));
        expect(csv, contains('РБ;К1 (тек. ликв. >= 1,50);'));

        final tmpDir = Directory.systemTemp.createTempSync('econ_lab_export_');
        addTearDown(() {
          if (tmpDir.existsSync()) {
            tmpDir.deleteSync(recursive: true);
          }
        });

        final mdFile = await ReportExporter.exportToFile(
          format: ReportExportFormat.markdown,
          enterpriseName: ent.preset.enterpriseName,
          periodLabel: 'Февраль 2026',
          asOfLabel: 'На 28.02.2026',
          pnl: cur.incomeStatement,
          margin: cur.marginalStatement,
          cashFlow: cur.cashFlowStatement,
          balance: cur.balanceSheet,
          efficiency: eff,
          directoryOverride: tmpDir,
        );
        expect(mdFile.existsSync(), isTrue);
        expect(mdFile.readAsStringSync(), contains('# Финансовый отчёт'));
      },
    );

    testWidgets(
      '1440x900 DesktopAnalyticsWorkspace shows 9 tabs, period comparison, row drilldown & RB metrics',
      (tester) async {
        tester.view.physicalSize = const Size(1440, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final sim = Simulation.fromPreset(seed: 42, registerEvents: false);
        sim.runDays(65);
        final bloc = SimulationBloc(
          initialSimulation: sim,
          saveStorage: SaveStorage(useInMemoryOnly: true),
          tickerStream: const Stream.empty(),
        );
        addTearDown(bloc.close);

        final tmpDir = Directory.systemTemp.createTempSync(
          'econ_lab_ui_export_',
        );
        addTearDown(() {
          if (tmpDir.existsSync()) {
            tmpDir.deleteSync(recursive: true);
          }
        });

        await tester.pumpWidget(
          BlocProvider<SimulationBloc>.value(
            value: bloc,
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: Scaffold(
                body: DesktopAnalyticsWorkspace(
                  exportDirectoryOverride: tmpDir,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('desktop_analytics_workspace')),
          findsOneWidget,
        );
        // Проверяем наличие 9 подвкладок
        for (var i = 0; i < 9; i++) {
          expect(find.byKey(Key('analytics_desktop_tab_$i')), findsOneWidget);
        }

        // Проверяем CVP-график и 6 нормативов РБ
        expect(find.byKey(const Key('analytics_cvp_card')), findsOneWidget);
        expect(
          find.byKey(const Key('analytics_rb_benchmarks_card')),
          findsOneWidget,
        );
        expect(find.text('ROS (продажи)'), findsOneWidget);
        expect(find.text('ROE (Дюпон)'), findsOneWidget);
        expect(find.text('Фондоотдача'), findsOneWidget);
        expect(find.text('К1 (тек. ликв.)'), findsOneWidget);
        expect(find.text('К2 (СОС)'), findsOneWidget);
        expect(find.text('К3 (обязат.)'), findsOneWidget);

        // Клик по строке отчёта открывает пояснение проводок
        await tester.tap(find.byKey(const Key('analytics_row_pnl_rev')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('analytics_row_detail_dialog')),
          findsOneWidget,
        );
        await tester.tap(find.text('Закрыть'));
        await tester.pumpAndSettle();

        // Отключаем сравнение периодов — колонка «Δ %» скрывается
        expect(find.text('Δ %'), findsOneWidget);
        await tester.tap(find.byKey(const Key('analytics_compare_toggle')));
        await tester.pumpAndSettle();
        expect(find.text('Δ %'), findsNothing);

        // Экспорт CSV через меню
        await tester.tap(find.byKey(const Key('analytics_export_btn')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Экспорт в таблицу CSV (.csv)'));
        await tester.pumpAndSettle();
        final exportedFiles = tmpDir.listSync().whereType<File>().toList();
        expect(exportedFiles.length, 1);
        expect(exportedFiles.first.path, endsWith('.csv'));

        // Проходим по оставшимся вкладкам (ДДС, Баланс, Эффективность, Зарплата, Календарь, Сценарии, История)
        for (final idx in [2, 3, 4, 5, 6, 7, 8]) {
          final tabFinder = find.byKey(Key('analytics_desktop_tab_$idx'));
          await tester.ensureVisible(tabFinder);
          await tester.pumpAndSettle();
          await tester.tap(tabFinder);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }
      },
    );

    testWidgets(
      '1440x900 standalone EfficiencyPage and ScenarioAnalysisPage use 2-column layouts',
      (tester) async {
        tester.view.physicalSize = const Size(1440, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final sim = Simulation.fromPreset(seed: 42, registerEvents: false);
        sim.runDays(35);
        final bloc = SimulationBloc(
          initialSimulation: sim,
          saveStorage: SaveStorage(useInMemoryOnly: true),
          tickerStream: const Stream.empty(),
        );
        addTearDown(bloc.close);

        await tester.pumpWidget(
          BlocProvider<SimulationBloc>.value(
            value: bloc,
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const EfficiencyPage(),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('desktop_efficiency_layout')),
          findsOneWidget,
        );

        await tester.pumpWidget(
          BlocProvider<SimulationBloc>.value(
            value: bloc,
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const ScenarioAnalysisPage(),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('desktop_scenario_analysis_layout')),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      '800x600 mobile AnalyticsPage & ReportsPage keep mobile views',
      (tester) async {
        tester.view.physicalSize = const Size(800, 600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final sim = Simulation.fromPreset(seed: 42, registerEvents: false);
        final bloc = SimulationBloc(
          initialSimulation: sim,
          saveStorage: SaveStorage(useInMemoryOnly: true),
          tickerStream: const Stream.empty(),
        );
        addTearDown(bloc.close);

        await tester.pumpWidget(
          BlocProvider<SimulationBloc>.value(
            value: bloc,
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const AnalyticsPage(),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(DesktopAnalyticsWorkspace), findsNothing);

        await tester.pumpWidget(
          BlocProvider<SimulationBloc>.value(
            value: bloc,
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const ReportsPage(),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(DesktopAnalyticsWorkspace), findsNothing);
      },
    );
  });
}
