import 'package:flutter/material.dart' hide Simulation;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:economic_lab/app/theme/app_theme.dart';
import 'package:economic_lab/core/storage/save_storage.dart';
import 'package:economic_lab/engine/decisions/decision.dart';
import 'package:economic_lab/engine/simulation.dart';
import 'package:economic_lab/features/management/view/management_page.dart';
import 'package:economic_lab/features/management/widgets/fire_employee_sheet.dart';
import 'package:economic_lab/features/management/widgets/hire_sheet.dart';
import 'package:economic_lab/features/management/widgets/order_sheet.dart';
import 'package:economic_lab/features/management/widgets/purchases_tab.dart';
import 'package:economic_lab/features/management/widgets/staff_tab.dart';
import 'package:economic_lab/features/simulation/bloc/simulation_bloc.dart';

void main() {
  late Simulation simulation;
  late SimulationBloc simulationBloc;

  setUp(() {
    simulation = Simulation.fromPreset(seed: 42);
    simulationBloc = SimulationBloc(
      saveStorage: SaveStorage(useInMemoryOnly: true),
      tickerStream: const Stream.empty(),
      initialSimulation: simulation,
    );
  });

  tearDown(() {
    simulationBloc.close();
  });

  Widget buildTestableWidget({int initialTab = 2}) {
    return BlocProvider<SimulationBloc>.value(
      value: simulationBloc,
      child: MaterialApp(
        theme: AppTheme.lightTheme,
        home: ManagementPage(initialTab: initialTab),
      ),
    );
  }

  group('PurchasesTab & OrderSheet Tests (T36, N05, N21)', () {
    testWidgets(
      'PurchasesTab renders materials table, auto-order switch, and suppliers',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(buildTestableWidget(initialTab: 2));
        await tester.pumpAndSettle();

        expect(find.byType(PurchasesTab), findsOneWidget);
        expect(find.text('Автозаказ'), findsOneWidget);
        expect(find.text('При достижении точки заказа'), findsOneWidget);
        expect(find.text('Материалы'), findsOneWidget);
        expect(find.text('Поставщики'), findsOneWidget);

        // Verify materials are listed
        expect(find.text('Мука пшеничная в/с, кг'), findsOneWidget);
        expect(find.text('Масло сливочное 82,5%, кг'), findsOneWidget);

        // Verify suppliers are listed
        expect(find.text('Мука (Мелькомбинат)'), findsOneWidget);
        expect(find.text('Масло (Маслозавод)'), findsOneWidget);

        // Verify bottom button
        final orderBtn = find.byKey(const Key('order_material_button'));
        await tester.ensureVisible(orderBtn);
        expect(orderBtn, findsOneWidget);
      },
    );

    testWidgets(
      'Toggling auto-order updates draft state and enables apply button',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(buildTestableWidget(initialTab: 2));
        await tester.pumpAndSettle();

        // Find Switch
        final switchFinder = find.byType(Switch);
        expect(switchFinder, findsOneWidget);

        // Initially auto-order is enabled in preset
        final initialVal = simulation.enterprise.isAutoOrderEnabled;

        // Toggle switch
        await tester.tap(switchFinder);
        await tester.pumpAndSettle();

        // 'Применить со следующего дня' should now be active
        final applyButton = tester.widget<ElevatedButton>(
          find.widgetWithText(ElevatedButton, 'Применить со следующего дня'),
        );
        expect(applyButton.onPressed, isNotNull);

        // Tap apply
        await tester.tap(
          find.widgetWithText(ElevatedButton, 'Применить со следующего дня'),
        );
        await tester.pumpAndSettle();

        // Check decision queue
        expect(
          simulation.pendingDecisions.any(
            (d) => d is ToggleAutoOrder && d.isEnabled == !initialVal,
          ),
          isTrue,
        );
      },
    );

    testWidgets('OrderSheet opens and submits OrderMaterial decision', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(buildTestableWidget(initialTab: 2));
      await tester.pumpAndSettle();

      // Ensure button is visible and tap 'Оформить заказ' button on PurchasesTab
      final openBtn = find.byKey(const Key('order_material_button'));
      await tester.ensureVisible(openBtn);
      await tester.tap(openBtn);
      await tester.pumpAndSettle();

      expect(find.byType(OrderSheet), findsOneWidget);
      expect(find.text('Новый заказ'), findsOneWidget);
      expect(find.text('Сумма заказа'), findsOneWidget);
      expect(find.text('Стоимость без НДС'), findsOneWidget);
      expect(find.text('Итого к оплате'), findsOneWidget);

      // Tap 'Оформить заказ' primary action inside sheet
      final submitFinder = find.descendant(
        of: find.byType(OrderSheet),
        matching: find.widgetWithText(FilledButton, 'Оформить заказ'),
      );
      expect(submitFinder, findsOneWidget);
      await tester.tap(submitFinder);
      await tester.pumpAndSettle();

      // OrderSheet should be dismissed
      expect(find.byType(OrderSheet), findsNothing);

      // Pending decisions must contain OrderMaterial
      expect(
        simulation.pendingDecisions.any(
          (d) => d is OrderMaterial && d.materialId == 'flour',
        ),
        isTrue,
      );
    });
  });

  group('StaffTab, HireSheet & FireEmployeeSheet Tests (T36, N06, N20)', () {
    testWidgets(
      'StaffTab renders positions, staff count, FOT + contributions, and action buttons',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(buildTestableWidget(initialTab: 3));
        await tester.pumpAndSettle();

        expect(find.byType(StaffTab), findsOneWidget);
        expect(find.text('Штат'), findsOneWidget);
        expect(find.text('8 сотрудников'), findsOneWidget);
        expect(find.text('Стоимость персонала'), findsOneWidget);
        expect(find.text('Взносы нанимателя · 34,6%'), findsOneWidget);
        expect(find.text('ФОТ + взносы'), findsOneWidget);

        // Check positions
        expect(find.text('Пекарь'), findsOneWidget);
        expect(find.text('Продавец-кассир'), findsOneWidget);
        expect(find.text('Технолог-управляющий'), findsOneWidget);
        expect(find.text('Уборщик (0,5 ставки)'), findsOneWidget);

        // Buttons
        final hireBtn = find.byKey(const Key('hire_staff_button'));
        final fireBtn = find.byKey(const Key('fire_staff_button'));
        await tester.ensureVisible(hireBtn);
        expect(fireBtn, findsOneWidget);
        expect(hireBtn, findsOneWidget);
      },
    );

    testWidgets(
      'HireSheet opens, displays baker utilization forecast, and submits HireEmployee',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(buildTestableWidget(initialTab: 3));
        await tester.pumpAndSettle();

        // Ensure button is visible and tap 'Нанять'
        final hireBtn = find.byKey(const Key('hire_staff_button'));
        await tester.ensureVisible(hireBtn);
        await tester.tap(hireBtn);
        await tester.pumpAndSettle();

        expect(find.byType(HireSheet), findsOneWidget);
        expect(find.text('Нанять сотрудника'), findsOneWidget);
        expect(find.text('Полная стоимость'), findsOneWidget);
        expect(find.text('Эффект за 30 дней'), findsOneWidget);

        // Baker utilization shows 79% -> 63% matching mockup N20
        expect(find.text('79% → 63%'), findsOneWidget);
        expect(find.text('68% → 68%'), findsOneWidget);

        // Tap submit 'Нанять' in AppBottomSheet footer
        final submitFinder = find.descendant(
          of: find.byType(HireSheet),
          matching: find.widgetWithText(FilledButton, 'Нанять'),
        );
        expect(submitFinder, findsOneWidget);
        await tester.tap(submitFinder);
        await tester.pumpAndSettle();

        // Sheet dismissed
        expect(find.byType(HireSheet), findsNothing);

        // Decision submitted
        expect(
          simulation.pendingDecisions.any(
            (d) => d is HireEmployee && d.position == 'Пекарь',
          ),
          isTrue,
        );
      },
    );

    testWidgets(
      'FireEmployeeSheet opens, selects employee, and submits FireEmployee',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(buildTestableWidget(initialTab: 3));
        await tester.pumpAndSettle();

        // Ensure button is visible and tap 'Уволить'
        final fireBtn = find.byKey(const Key('fire_staff_button'));
        await tester.ensureVisible(fireBtn);
        await tester.tap(fireBtn);
        await tester.pumpAndSettle();

        expect(find.byType(FireEmployeeSheet), findsOneWidget);
        expect(find.text('Уволить сотрудника'), findsOneWidget);
        expect(find.text('Экономия затрат предприятия'), findsOneWidget);

        // Tap confirm 'Уволить' in AppBottomSheet footer
        final confirmFinder = find.descendant(
          of: find.byType(FireEmployeeSheet),
          matching: find.widgetWithText(FilledButton, 'Уволить'),
        );
        expect(confirmFinder, findsOneWidget);
        await tester.tap(confirmFinder);
        await tester.pumpAndSettle();

        // Sheet dismissed
        expect(find.byType(FireEmployeeSheet), findsNothing);

        // Decision submitted
        expect(
          simulation.pendingDecisions.any(
            (d) => d is FireEmployee && d.employeeId == 'пекарь_1',
          ),
          isTrue,
        );
      },
    );
  });
}
