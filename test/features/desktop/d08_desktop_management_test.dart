import 'package:economic_lab/app/app.dart';
import 'package:economic_lab/app/router.dart';
import 'package:economic_lab/core/storage/save_storage.dart';
import 'package:economic_lab/engine/decisions/decision.dart';
import 'package:economic_lab/engine/settings/sim_settings.dart';
import 'package:economic_lab/engine/simulation.dart';
import 'package:economic_lab/features/book/cubit/book_progress_cubit.dart';
import 'package:economic_lab/features/simulation/bloc/simulation_bloc.dart';
import 'package:flutter/material.dart' hide Simulation;
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('D08: Desktop Management Split-View, Evening Discount & Adaptive Dialogs', () {
    void setViewport(WidgetTester tester, Size size) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
    }

    Future<SimulationBloc> pumpManagement(
      WidgetTester tester, {
      required Simulation simulation,
      Size size = const Size(1440, 900),
    }) async {
      setViewport(tester, size);
      final storage = SaveStorage(useInMemoryOnly: true);
      final bloc = SimulationBloc(
        saveStorage: storage,
        tickerStream: const Stream.empty(),
        initialSimulation: simulation,
      );
      final bookCubit = BookProgressCubit(saveStorage: storage);
      addTearDown(bloc.close);
      addTearDown(bookCubit.close);

      final router = createAppRouter(initialLocation: AppRoutePaths.management);
      await tester.pumpWidget(
        EconomicLabApp(
          router: router,
          simulationBloc: bloc,
          bookProgressCubit: bookCubit,
          saveStorage: storage,
        ),
      );
      await tester.pumpAndSettle();
      return bloc;
    }

    testWidgets(
      '1440x900 renders Split-View with pinned DesktopPreviewPanel and evening discount',
      (tester) async {
        final sim = Simulation.fromPreset(
          seed: 42,
          settings: SimSettings.realistic(),
        );
        sim.runDays(5);

        await pumpManagement(tester, simulation: sim);

        expect(
          find.byKey(const Key('desktop_management_view')),
          findsOneWidget,
        );
        expect(find.byKey(const Key('desktop_preview_panel')), findsOneWidget);
        expect(find.text('Предпросмотр последствий'), findsOneWidget);
        expect(find.text('Выручка без НДС'), findsWidgets);
        expect(find.text('Маржинальный доход'), findsOneWidget);
        expect(find.text('Чистая прибыль'), findsOneWidget);
        expect(find.text('Деньги на конец'), findsOneWidget);
        expect(find.text('Накопленная прибыль (30 дн.)'), findsOneWidget);
        expect(tester.takeException(), isNull);

        // Переходим во вкладку «Цены и спрос» и включаем вечернюю уценку −30%
        await tester.tap(find.byKey(const Key('mgmt_desktop_tab_1')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('evening_discount_card')), findsOneWidget);
        expect(find.text('Вечерняя уценка (после 18:00)'), findsOneWidget);

        await tester.ensureVisible(
          find.byKey(const Key('evening_discount_chip_30')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('evening_discount_chip_30')));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('desktop_preview_insight')),
          findsOneWidget,
        );
        await tester.tap(find.byKey(const Key('desktop_mgmt_apply_btn')));
        await tester.pumpAndSettle();

        expect(
          sim.pendingDecisions.any(
            (d) =>
                d is SetEveningDiscount &&
                (d.discountPercent - 0.30).abs() < 1e-6,
          ),
          isTrue,
        );
        // Решение подано в текущий календарный день и применяется в начале следующего дня.
        sim.step();
        sim.step();
        expect(sim.enterprise.eveningDiscountPercent, closeTo(0.30, 1e-6));
      },
    );

    testWidgets(
      'Purchases & Staff tabs show FIFO shelf life, penalty, role strip and adaptive centered Dialogs on desktop',
      (tester) async {
        final sim = Simulation.fromPreset(
          seed: 42,
          settings: SimSettings.realistic(),
        );
        sim.enterprise.supplierPrepayPenaltyUntilDay['flour'] = 40;
        sim.runDays(3);

        await pumpManagement(tester, simulation: sim);

        // Вкладка Закупки и склад
        await tester.tap(find.byKey(const Key('mgmt_desktop_tab_2')));
        await tester.pumpAndSettle();
        expect(find.textContaining('Срок 14 дн.'), findsWidgets);
        expect(find.textContaining('Срок 10 дн.'), findsWidgets);
        expect(find.textContaining('Предоплата за просрочку'), findsOneWidget);

        // Открытие OrderSheet в центрированном Dialog на ПК
        await tester.ensureVisible(
          find.byKey(const Key('order_material_button')),
        );
        await tester.tap(find.byKey(const Key('order_material_button')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('adaptive_desktop_action_dialog')),
          findsOneWidget,
        );
        await tester.tap(find.byKey(const Key('adaptive_dialog_close_btn')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('adaptive_desktop_action_dialog')),
          findsNothing,
        );

        // Вкладка Персонал и смены
        await tester.tap(find.byKey(const Key('mgmt_desktop_tab_3')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('staff_role_health_strip')),
          findsOneWidget,
        );
        expect(find.textContaining('Кассиры:'), findsOneWidget);
        expect(find.textContaining('Санитария:'), findsOneWidget);
        expect(find.textContaining('Усталость пекарей:'), findsOneWidget);

        // Открытие HireSheet в центрированном Dialog на ПК
        await tester.ensureVisible(find.byKey(const Key('hire_staff_button')));
        await tester.tap(find.byKey(const Key('hire_staff_button')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('adaptive_desktop_action_dialog')),
          findsOneWidget,
        );
        await tester.tap(find.byKey(const Key('adaptive_dialog_close_btn')));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      '800x600 keeps mobile ManagementPage and BottomSheet instead of desktop Dialog',
      (tester) async {
        final sim = Simulation.fromPreset(seed: 42);
        await pumpManagement(
          tester,
          simulation: sim,
          size: const Size(800, 600),
        );

        expect(find.byKey(const Key('desktop_management_view')), findsNothing);
        await tester.tap(find.text('Персонал'));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.byKey(const Key('hire_staff_button')));
        await tester.tap(find.byKey(const Key('hire_staff_button')));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('adaptive_desktop_action_dialog')),
          findsNothing,
        );
        expect(find.text('Нанять сотрудника'), findsOneWidget);
      },
    );
  });
}
