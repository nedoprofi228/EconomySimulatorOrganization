import 'dart:async';

import 'package:economic_lab/app/app.dart';
import 'package:economic_lab/app/router.dart';
import 'package:economic_lab/app/ui_scale.dart';
import 'package:economic_lab/core/format/money_format.dart';
import 'package:economic_lab/core/storage/save_storage.dart';
import 'package:economic_lab/engine/money.dart';
import 'package:economic_lab/engine/presets/furniture_preset.dart';
import 'package:economic_lab/engine/presets/textile_preset.dart';
import 'package:economic_lab/features/book/cubit/book_progress_cubit.dart';
import 'package:economic_lab/features/simulation/bloc/simulation_bloc.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Multi-enterprise selection & desktop responsiveness E2E', () {
    testWidgets(
      'Sandbox Furniture Factory launches at 1920x1080, steps days, and opens all 6 management tabs cleanly',
      (tester) async {
        tester.view.devicePixelRatio = 1.0;
        tester.view.physicalSize = const Size(1920, 1080);
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final storage = SaveStorage(useInMemoryOnly: true);
        final simBloc = SimulationBloc(
          saveStorage: storage,
          tickerStream: const Stream<Duration>.empty(),
        );
        final bookCubit = BookProgressCubit(saveStorage: storage);
        final scaleCtrl = UiScaleController();
        final router = createAppRouter(initialLocation: AppRoutePaths.home);
        addTearDown(() async {
          await simBloc.close();
          await bookCubit.close();
          scaleCtrl.dispose();
          router.dispose();
        });

        await tester.pumpWidget(
          EconomicLabApp(
            router: router,
            simulationBloc: simBloc,
            bookProgressCubit: bookCubit,
            saveStorage: storage,
            uiScaleController: scaleCtrl,
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('cases_mode_sandbox')));
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('sandbox_business_furniture')));
        await tester.pumpAndSettle();

        final launchBtn = find.byKey(const Key('launch_sandbox_btn'));
        await tester.ensureVisible(launchBtn);
        await tester.tap(launchBtn);
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('desktop_dashboard_view')), findsOneWidget);
        expect(
          simBloc.simulation?.enterprise.preset.presetId,
          FurniturePreset.presetId,
        );
        expect(find.text('Мебельная фабрика'), findsOneWidget);
        expect(find.text('Конвейер производства · Сегодня'), findsOneWidget);

        // Step 5 days via TopCommandBar
        for (var i = 0; i < 5; i++) {
          await tester.tap(find.byKey(const Key('top_bar_step_day')));
          await tester.pumpAndSettle();
        }
        expect(simBloc.simulation?.dayIndex, 5);

        // Open Management and verify all 6 tabs render cleanly
        await tester.tap(
          find.byKey(const Key('desktop_dashboard_management_btn')),
        );
        await tester.pumpAndSettle();

        for (var i = 0; i < 6; i++) {
          await tester.tap(find.byKey(Key('mgmt_desktop_tab_$i')));
          await tester.pumpAndSettle();
        }

        // Verify Prices tab preserves Furniture price scale (420 Br, not clamped to 15 Br)
        await tester.tap(find.byKey(const Key('mgmt_desktop_tab_1')));
        await tester.pumpAndSettle();
        expect(
          find.text(formatMoney(const Money(42000), showKopecks: false)),
          findsWidgets,
        );
      },
    );

    testWidgets(
      'ChooseBusinessPage -> Furniture Factory -> GameSetupPage keeps live cubit, adjusts price, and starts simulation',
      (tester) async {
        tester.view.devicePixelRatio = 1.0;
        tester.view.physicalSize = const Size(1360, 840);
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final storage = SaveStorage(useInMemoryOnly: true);
        final simBloc = SimulationBloc(
          saveStorage: storage,
          tickerStream: const Stream<Duration>.empty(),
        );
        final bookCubit = BookProgressCubit(saveStorage: storage);
        final scaleCtrl = UiScaleController(initialManualScale: 1.0);
        final router = createAppRouter(
          initialLocation: AppRoutePaths.chooseBusiness,
        );
        addTearDown(() async {
          await simBloc.close();
          await bookCubit.close();
          scaleCtrl.dispose();
          router.dispose();
        });

        await tester.pumpWidget(
          EconomicLabApp(
            router: router,
            simulationBloc: simBloc,
            bookProgressCubit: bookCubit,
            saveStorage: storage,
            uiScaleController: scaleCtrl,
          ),
        );
        await tester.pumpAndSettle();

        // Select Furniture Factory and proceed to GameSetupPage
        await tester.tap(find.text('Мебельная фабрика'));
        await tester.pumpAndSettle();

        final continueBtn = find.byKey(
          const Key('choose_business_continue_button'),
        );
        await tester.ensureVisible(continueBtn);
        await tester.tap(continueBtn);
        await tester.pumpAndSettle();

        // Confirm GameSetupPage shows Furniture products with a live NewGameCubit
        expect(find.text('Стол обеденный'), findsOneWidget);
        expect(
          find.text(formatMoney(const Money(42000), showKopecks: false)),
          findsOneWidget,
        );

        // Increase price by +5 Br (must NOT throw StateError on closed cubit!)
        final addIcons = find.byIcon(Icons.add_circle_outline);
        await tester.ensureVisible(addIcons.first);
        await tester.tap(addIcons.first);
        await tester.pumpAndSettle();
        expect(
          find.text(formatMoney(const Money(42500), showKopecks: false)),
          findsOneWidget,
        );

        // Scroll to Start button and launch
        final listViews = find.byType(ListView);
        await tester.drag(listViews.last, const Offset(0, -600));
        await tester.pumpAndSettle();

        final startBtn = find.byKey(const Key('game_setup_start_button'));
        await tester.ensureVisible(startBtn);
        await tester.tap(startBtn);
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('desktop_dashboard_view')), findsOneWidget);
        expect(
          simBloc.simulation?.enterprise.preset.presetId,
          FurniturePreset.presetId,
        );
        expect(
          simBloc.simulation?.enterprise.retailPrices['table_oak'],
          const Money(42500),
        );
      },
    );

    testWidgets(
      'Sandbox Textile Enterprise launches and sub-day ticks do not spam revision',
      (tester) async {
        tester.view.devicePixelRatio = 1.0;
        tester.view.physicalSize = const Size(1360, 840);
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final tickController = StreamController<Duration>.broadcast();
        final storage = SaveStorage(useInMemoryOnly: true);
        final simBloc = SimulationBloc(
          saveStorage: storage,
          tickerStream: tickController.stream,
        );
        final bookCubit = BookProgressCubit(saveStorage: storage);
        final scaleCtrl = UiScaleController(initialManualScale: 1.0);
        final router = createAppRouter(initialLocation: AppRoutePaths.cases);
        addTearDown(() async {
          await tickController.close();
          await simBloc.close();
          await bookCubit.close();
          scaleCtrl.dispose();
          router.dispose();
        });

        await tester.pumpWidget(
          EconomicLabApp(
            router: router,
            simulationBloc: simBloc,
            bookProgressCubit: bookCubit,
            saveStorage: storage,
            uiScaleController: scaleCtrl,
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('cases_mode_sandbox')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('sandbox_business_textile')));
        await tester.pumpAndSettle();

        final launchBtn = find.byKey(const Key('launch_sandbox_btn'));
        await tester.ensureVisible(launchBtn);
        await tester.tap(launchBtn);
        await tester.pumpAndSettle();

        expect(
          simBloc.simulation?.enterprise.preset.presetId,
          TextilePreset.presetId,
        );
        expect(find.text('Швейное предприятие'), findsOneWidget);

        final revBeforeTicks = simBloc.state.revision;
        // Fire 10 sub-day 50ms ticks (total 0.5s < 5s dayDuration)
        for (var i = 0; i < 10; i++) {
          tickController.add(const Duration(milliseconds: 50));
          await tester.pump();
        }
        await tester.pump();

        // Sub-day progress updated without bumping revision / triggering disk reload storms
        expect(simBloc.state.view!.dayProgress, greaterThan(0.0));
        expect(simBloc.state.revision, revBeforeTicks);
      },
    );
  });
}
