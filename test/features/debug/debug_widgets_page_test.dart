import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:economic_lab/app/router.dart';
import 'package:economic_lab/app/theme/app_theme.dart';
import 'package:economic_lab/core/widgets/widgets.dart';
import 'package:economic_lab/features/debug/view/debug_widgets_page.dart';

void main() {
  group('DebugWidgetsPage & Route Tests (T03)', () {
    testWidgets(
      'route /debug/widgets is registered and renders DebugWidgetsPage',
      (tester) async {
        final router = createAppRouter(
          initialLocation: AppRoutePaths.debugWidgets,
        );

        await tester.pumpWidget(
          MaterialApp.router(theme: AppTheme.lightTheme, routerConfig: router),
        );
        await tester.pumpAndSettle();

        expect(find.byType(DebugWidgetsPage), findsOneWidget);
        expect(find.text('Витрина виджетов'), findsOneWidget);
      },
    );

    testWidgets('renders all 11 component sections on showcase screen', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 5000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(theme: AppTheme.lightTheme, home: const DebugWidgetsPage()),
      );
      await tester.pumpAndSettle();

      expect(find.byType(PageHeader), findsWidgets);
      expect(find.byType(KpiCard), findsWidgets);
      expect(find.byType(SectionCard), findsWidgets);
      expect(find.byType(ChipTabs), findsOneWidget);
      expect(find.byType(SegmentedTabs), findsOneWidget);
      expect(find.byType(StatusBanner), findsWidgets);
      expect(find.byType(ForecastBadge), findsWidgets);
      expect(find.byType(ValueRow), findsWidgets);
      expect(find.byType(MoneyText), findsWidgets);
      expect(find.byType(StepperField), findsWidgets);
      expect(find.byKey(const Key('open_bottom_sheet_button')), findsOneWidget);
    });

    testWidgets('stepper field is interactive and updates display', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 5000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(theme: AppTheme.lightTheme, home: const DebugWidgetsPage()),
      );
      await tester.pumpAndSettle();

      expect(find.text('2,50\u00A0Br'), findsOneWidget);

      final priceStepper = find.byKey(const Key('showcase_stepper_price'));
      final plusButton = find.descendant(
        of: priceStepper,
        matching: find.byIcon(Icons.add_rounded),
      );

      await tester.tap(plusButton);
      await tester.pumpAndSettle();

      expect(find.text('2,60\u00A0Br'), findsOneWidget);
    });

    testWidgets('chip tabs and segmented tabs update active selections', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 5000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(theme: AppTheme.lightTheme, home: const DebugWidgetsPage()),
      );
      await tester.pumpAndSettle();

      expect(find.text('Выбран чип: Все'), findsOneWidget);
      await tester.tap(find.text('Сырьё'));
      await tester.pumpAndSettle();
      expect(find.text('Выбран чип: Сырьё'), findsOneWidget);

      expect(find.text('Выбран сегмент: ОПиУ'), findsOneWidget);
      await tester.tap(find.text('Баланс'));
      await tester.pumpAndSettle();
      expect(find.text('Выбран сегмент: Баланс'), findsOneWidget);
    });

    testWidgets(
      'bottom sheet trigger button opens sheet on showcase and can be dismissed',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 5000);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: const DebugWidgetsPage(),
          ),
        );
        await tester.pumpAndSettle();

        final openBtn = find.byKey(const Key('open_bottom_sheet_button'));
        await tester.ensureVisible(openBtn);
        await tester.tap(openBtn);
        await tester.pumpAndSettle();

        expect(find.byType(AppBottomSheet), findsOneWidget);
        expect(find.text('Нанять сотрудника'), findsOneWidget);
        expect(find.text('+ Нанять'), findsOneWidget);

        await tester.tap(find.text('Отмена'));
        await tester.pumpAndSettle();

        expect(find.byType(AppBottomSheet), findsNothing);
      },
    );

    testWidgets(
      'showcase page scrolls cleanly on mobile screen without overflow',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2340);
        tester.view.devicePixelRatio = 3.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: const DebugWidgetsPage(),
          ),
        );
        await tester.pumpAndSettle();

        // Scroll through the entire page
        await tester.drag(find.byType(ListView), const Offset(0, -600));
        await tester.pumpAndSettle();

        await tester.drag(find.byType(ListView), const Offset(0, -600));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'showcase renders cleanly with 1.5x accessibility text scaling',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2340);
        tester.view.devicePixelRatio = 3.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(1.5)),
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const DebugWidgetsPage(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'quick navigation button from MorePage navigates to /debug/widgets',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2340);
        tester.view.devicePixelRatio = 3.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final router = createAppRouter(initialLocation: AppRoutePaths.more);

        await tester.pumpWidget(
          MaterialApp.router(theme: AppTheme.lightTheme, routerConfig: router),
        );
        await tester.pumpAndSettle();

        final debugButton = find.byKey(
          const Key('more_page_debug_widgets_button'),
        );
        await tester.drag(find.byType(ListView), const Offset(0, -300));
        await tester.pumpAndSettle();

        await tester.tap(debugButton);
        await tester.pumpAndSettle();

        expect(find.byType(DebugWidgetsPage), findsOneWidget);
      },
    );
  });
}
