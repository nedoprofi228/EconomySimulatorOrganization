import 'dart:io';

import 'package:economic_lab/app/theme/app_theme.dart';
import 'package:economic_lab/core/export/report_exporter.dart';
import 'package:economic_lab/core/storage/save_storage.dart';
import 'package:economic_lab/engine/accounting/accounts.dart';
import 'package:economic_lab/engine/accounting/statements.dart';
import 'package:economic_lab/engine/calendar.dart';
import 'package:economic_lab/engine/money.dart';
import 'package:economic_lab/engine/presets/enterprises_catalog.dart';
import 'package:economic_lab/engine/presets/furniture_preset.dart';
import 'package:economic_lab/engine/presets/textile_preset.dart';
import 'package:economic_lab/engine/reports/efficiency_report.dart';
import 'package:economic_lab/engine/settings/sim_settings.dart';
import 'package:economic_lab/engine/simulation.dart';
import 'package:economic_lab/features/cases/view/cases_launcher_page.dart';
import 'package:economic_lab/features/new_game/cubit/new_game_cubit.dart';
import 'package:economic_lab/features/new_game/view/choose_business_page.dart';
import 'package:economic_lab/features/new_game/view/game_setup_page.dart';
import 'package:economic_lab/features/settings/view/settings_page.dart';
import 'package:economic_lab/features/simulation/bloc/simulation_bloc.dart';
import 'package:flutter/material.dart' hide Simulation;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Stage 2 Engine: Furniture & Textile enterprises', () {
    test(
      'FurniturePreset balances at 210 000 Br, runs 62 days with 0 spoilage, positive profit, and JSON round-trip',
      () {
        final preset = FurniturePreset.create();
        final sim = Simulation.fromPreset(
          preset: preset,
          settings: SimSettings.defaults(),
          seed: 42,
          registerEvents: true,
        );

        final bs0 = generateBalanceSheet(
          sim.enterprise.ledger,
          asOf: sim.currentDate,
        );
        expect(bs0.isBalanced, isTrue);
        expect(bs0.totalAssets, const Money(21000000));

        for (var i = 0; i < 62; i++) {
          sim.step();
          if (sim.pendingEvent != null) {
            sim.eventsSystem.selectChoice(
              enterprise: sim.enterprise,
              eventId: sim.pendingEvent!.id,
              choiceId: sim.pendingEvent!.choices.first.id,
              dayIndex: sim.dayIndex,
              seed: sim.seed,
            );
          }
          sim.enterprise.assertInvariants();
        }

        expect(sim.enterprise.monthlyReports.length, greaterThanOrEqualTo(2));
        expect(sim.enterprise.monthlyReports.first.totalSpoiled, 0);
        expect(
          sim.enterprise.monthlyReports.first.incomeStatement.netProfit >
              Money.zero,
          isTrue,
        );

        // JSON round-trip сохраняет presetId и отрасль
        final restored = Simulation.fromJson(sim.toJson());
        expect(restored.enterprise.preset.presetId, FurniturePreset.presetId);
        expect(restored.enterprise.preset.industry, 'furniture');
        restored.enterprise.assertInvariants();
      },
    );

    test(
      'TextilePreset balances at 165 000 Br, runs 62 days with 0 spoilage, positive profit, and JSON round-trip',
      () {
        final preset = TextilePreset.create();
        final sim = Simulation.fromPreset(
          preset: preset,
          settings: SimSettings.defaults(),
          seed: 42,
          registerEvents: true,
        );

        final bs0 = generateBalanceSheet(
          sim.enterprise.ledger,
          asOf: sim.currentDate,
        );
        expect(bs0.isBalanced, isTrue);
        expect(bs0.totalAssets, const Money(16500000));

        for (var i = 0; i < 62; i++) {
          sim.step();
          if (sim.pendingEvent != null) {
            sim.eventsSystem.selectChoice(
              enterprise: sim.enterprise,
              eventId: sim.pendingEvent!.id,
              choiceId: sim.pendingEvent!.choices.first.id,
              dayIndex: sim.dayIndex,
              seed: sim.seed,
            );
          }
          sim.enterprise.assertInvariants();
        }

        expect(sim.enterprise.monthlyReports.length, greaterThanOrEqualTo(2));
        expect(sim.enterprise.monthlyReports.first.totalSpoiled, 0);
        expect(
          sim.enterprise.monthlyReports.first.incomeStatement.netProfit >
              Money.zero,
          isTrue,
        );

        final restored = Simulation.fromJson(sim.toJson());
        expect(restored.enterprise.preset.presetId, TextilePreset.presetId);
        expect(restored.enterprise.preset.industry, 'textile');
        restored.enterprise.assertInvariants();
      },
    );

    test(
      'USN 6% tax system charges 0 VAT and accrues exact 6% of Q1 revenue, paid on Apr 22',
      () {
        final base = SimSettings.defaults();
        final usnSettings = base.copyWith(
          tax: base.tax.copyWith(taxSystem: 'usn', usnRateBp: 600),
        );
        final sim = Simulation.fromPreset(
          settings: usnSettings,
          seed: 42,
          registerEvents: false,
        );

        // Прогон всего 1-го квартала (янв 31 + фев 28 + мар 31 = 90 дней)
        for (var i = 0; i < 90; i++) {
          sim.step();
          sim.enterprise.assertInvariants();
        }

        // НДС не начислялся и не выделялся на сч. 18
        expect(
          sim.enterprise.ledger.getBalance(Account.a68Vat).credit,
          Money.zero,
        );
        expect(sim.enterprise.ledger.getBalance(Account.a18).debit, Money.zero);

        final q1Pnl = generateIncomeStatement(
          sim.enterprise.ledger,
          from: const SimDate(2026, 1, 1),
          to: const SimDate(2026, 3, 31),
        );
        final expectedUsnTax = q1Pnl.revenueNet.percentBp(600);
        expect(expectedUsnTax > Money.zero, isTrue);
        expect(sim.enterprise.incomeTaxPayableForClosedPeriod, expectedUsnTax);

        // Доходим до 22 апреля — налог УСН оплачен
        while (sim.currentDate.month == 4 && sim.currentDate.day <= 22) {
          sim.step();
          sim.enterprise.assertInvariants();
        }
        expect(sim.enterprise.incomeTaxPayableForClosedPeriod, Money.zero);
      },
    );
  });

  group('Stage 2 Export: PDF report generation', () {
    test(
      'ReportExporter exports valid PDF file with Cyrillic content',
      () async {
        final sim = Simulation.fromPreset(
          preset: FurniturePreset.create(),
          settings: SimSettings.defaults(),
          seed: 42,
          registerEvents: false,
        );
        sim.runDays(31);
        final report = sim.enterprise.monthlyReports.first;
        final eff = buildEfficiencyReport(
          enterprise: sim.enterprise,
          monthlyReportIndex: 0,
        );

        final tmpDir = Directory.systemTemp.createTempSync(
          'econ_lab_pdf_test_',
        );
        addTearDown(() {
          if (tmpDir.existsSync()) tmpDir.deleteSync(recursive: true);
        });

        final file = await ReportExporter.exportToFile(
          format: ReportExportFormat.pdf,
          enterpriseName: sim.enterprise.preset.enterpriseName,
          periodLabel: 'Январь 2026',
          asOfLabel: '31 января 2026',
          pnl: report.incomeStatement,
          margin: report.marginalStatement,
          cashFlow: report.cashFlowStatement,
          balance: report.balanceSheet,
          efficiency: eff,
          directoryOverride: tmpDir,
        );

        expect(file.existsSync(), isTrue);
        expect(file.path.endsWith('.pdf'), isTrue);
        final bytes = file.readAsBytesSync();
        expect(bytes.length, greaterThan(1500));
        // Проверка сигнатуры PDF (%PDF-)
        expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
      },
    );
  });

  group('Stage 2 UI: ChooseBusiness, GameSetup, Sandbox & Settings USN', () {
    testWidgets(
      'ChooseBusinessPage unlocks Furniture and Textile and GameSetupPage shows their products',
      (tester) async {
        final cubit = NewGameCubit();
        addTearDown(cubit.close);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: ChooseBusinessPage(cubit: cubit),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Скоро'), findsNothing);
        expect(find.text('Мебельная фабрика'), findsOneWidget);
        expect(find.text('Швейное предприятие'), findsOneWidget);

        await tester.tap(find.text('Мебельная фабрика'));
        await tester.pumpAndSettle();
        expect(cubit.state.selectedBusinessId, 'furniture');

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: GameSetupPage(cubit: cubit),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Стол обеденный'), findsOneWidget);
        expect(find.text('Шкаф-купе 2-дв.'), findsOneWidget);
        expect(find.text('Стул деревянный'), findsOneWidget);
      },
    );

    testWidgets(
      'CasesLauncherPage Sandbox launches Textile Enterprise with USN tax system',
      (tester) async {
        tester.view.physicalSize = const Size(1360, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final simBloc = SimulationBloc(
          saveStorage: SaveStorage(useInMemoryOnly: true),
          tickerStream: const Stream.empty(),
        );
        addTearDown(simBloc.close);

        await tester.pumpWidget(
          BlocProvider.value(
            value: simBloc,
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const CasesLauncherPage(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('cases_mode_sandbox')));
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('sandbox_business_textile')));
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('sandbox_tax_usn')));
        await tester.pumpAndSettle();

        final launchBtn = find.byKey(const Key('launch_sandbox_btn'));
        await tester.ensureVisible(launchBtn);
        await tester.tap(launchBtn);
        await tester.pumpAndSettle();

        expect(simBloc.simulation, isNotNull);
        expect(
          simBloc.simulation!.enterprise.preset.presetId,
          EnterprisesCatalog.presetById('textile').presetId,
        );
        expect(simBloc.simulation!.enterprise.settings.tax.isUsn, isTrue);
      },
    );

    testWidgets('SettingsPage switches between ОСН and УСН', (tester) async {
      final storage = SaveStorage(useInMemoryOnly: true);
      final simBloc = SimulationBloc(
        saveStorage: storage,
        tickerStream: const Stream.empty(),
      );
      addTearDown(simBloc.close);

      await tester.pumpWidget(
        BlocProvider.value(
          value: simBloc,
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const SettingsPage(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Секция «Налоги» открыта по умолчанию
      expect(find.text('Налоговый режим'), findsOneWidget);
      await tester.tap(find.text('УСН'));
      await tester.pumpAndSettle();

      expect(find.text('Ставка УСН (от выручки)'), findsOneWidget);
      final saved = await storage.loadSettings();
      expect((saved?['tax'] as Map<String, dynamic>?)?['taxSystem'], 'usn');
    });
  });
}
