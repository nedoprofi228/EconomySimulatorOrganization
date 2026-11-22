import 'package:economic_lab/app/app.dart';
import 'package:economic_lab/app/router.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Navigation & Router Tests (T02)', () {
    testWidgets('NavigationBar switches through all 5 tabs', (tester) async {
      final router = createAppRouter();
      await tester.pumpWidget(EconomicLabApp(router: router));
      await tester.pumpAndSettle();

      // 1. Initial tab: Главная (Home)
      expect(find.text('Главная'), findsWidgets);
      expect(find.text('Добро пожаловать!'), findsOneWidget);

      // 2. Switch to Симулятор (Simulator)
      await tester.tap(find.byKey(const Key('nav_destination_simulator')));
      await tester.pumpAndSettle();
      expect(find.text('Симулятор'), findsWidgets);
      expect(find.text('Панель предприятия'), findsOneWidget);

      // 3. Switch to Книга (Book)
      await tester.tap(find.byKey(const Key('nav_destination_book')));
      await tester.pumpAndSettle();
      expect(find.text('Книга'), findsWidgets);
      expect(find.text('Экономическая библиотека и теория'), findsOneWidget);

      // 4. Switch to Аналитика (Analytics)
      await tester.tap(find.byKey(const Key('nav_destination_analytics')));
      await tester.pumpAndSettle();
      expect(find.text('Аналитика'), findsWidgets);
      expect(find.text('Финансовые отчёты и сценарный анализ'), findsOneWidget);

      // 5. Switch to Ещё (More)
      await tester.tap(find.byKey(const Key('nav_destination_more')));
      await tester.pumpAndSettle();
      expect(find.text('Ещё'), findsWidgets);
      expect(find.text('Настройки, сохранения и о проекте'), findsOneWidget);

      // Return back to Главная (Home)
      await tester.tap(find.byKey(const Key('nav_destination_home')));
      await tester.pumpAndSettle();
      expect(find.text('Главная'), findsWidgets);
      expect(find.text('Добро пожаловать!'), findsOneWidget);
    });

    testWidgets('Tab state is preserved across navigation switches', (
      tester,
    ) async {
      final router = createAppRouter();
      await tester.pumpWidget(EconomicLabApp(router: router));
      await tester.pumpAndSettle();

      // Switch to Book tab and increment counter to 3
      await tester.tap(find.byKey(const Key('nav_destination_book')));
      await tester.pumpAndSettle();
      expect(find.text('Счётчик состояния: 0'), findsOneWidget);
      await tester.tap(find.byKey(const Key('book_tab_increment_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('book_tab_increment_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('book_tab_increment_button')));
      await tester.pumpAndSettle();
      expect(find.text('Счётчик состояния: 3'), findsOneWidget);

      // Switch to More tab and increment counter to 2
      await tester.tap(find.byKey(const Key('nav_destination_more')));
      await tester.pumpAndSettle();
      expect(find.text('Счётчик состояния: 0'), findsOneWidget);
      await tester.tap(find.byKey(const Key('more_tab_increment_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('more_tab_increment_button')));
      await tester.pumpAndSettle();
      expect(find.text('Счётчик состояния: 2'), findsOneWidget);

      // Visit other tabs: Home, Simulator, Analytics
      await tester.tap(find.byKey(const Key('nav_destination_home')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('nav_destination_simulator')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('nav_destination_analytics')));
      await tester.pumpAndSettle();

      // Return to Book tab - state MUST be preserved (still 3)
      await tester.tap(find.byKey(const Key('nav_destination_book')));
      await tester.pumpAndSettle();
      expect(find.text('Счётчик состояния: 3'), findsOneWidget);

      // Return to More tab - state MUST be preserved (still 2)
      await tester.tap(find.byKey(const Key('nav_destination_more')));
      await tester.pumpAndSettle();
      expect(find.text('Счётчик состояния: 2'), findsOneWidget);
    });

    testWidgets(
      'All registered screens from docs/SCREENS.md render correctly',
      (tester) async {
        final router = createAppRouter();
        await tester.pumpWidget(EconomicLabApp(router: router));
        await tester.pumpAndSettle();

        for (final path in AppRoutePaths.allScreenPaths) {
          router.go(path);
          await tester.pumpAndSettle();
          expect(
            tester.takeException(),
            isNull,
            reason: 'Failed to render route path: $path',
          );
        }
      },
    );

    testWidgets('Specific required routes render corresponding screen stubs', (
      tester,
    ) async {
      final router = createAppRouter();
      await tester.pumpWidget(EconomicLabApp(router: router));
      await tester.pumpAndSettle();

      // /simulator/management -> 06_business_management
      router.go(AppRoutePaths.management);
      await tester.pumpAndSettle();
      expect(find.text('Управление предприятием'), findsWidgets);
      expect(find.text('06_business_management'), findsOneWidget);

      // /analytics/reports -> N02_reports
      router.go(AppRoutePaths.reports);
      await tester.pumpAndSettle();
      expect(find.text('Отчёты: Прибыли и убытки'), findsWidgets);
      expect(find.text('N02_reports'), findsOneWidget);

      // /book/lesson -> 08_lesson_theory
      router.go(AppRoutePaths.bookLesson);
      await tester.pumpAndSettle();
      expect(find.text('Себестоимость продукции'), findsWidgets);
      expect(find.text('08_lesson_theory'), findsOneWidget);

      // /crisis/collapse -> N10_financial_collapse
      router.go(AppRoutePaths.financialCollapse);
      await tester.pumpAndSettle();
      expect(find.text('Критическая неплатёжеспособность'), findsWidgets);
      expect(find.text('N10_financial_collapse'), findsOneWidget);
    });

    testWidgets('Overlay screens are presented without bottom NavigationBar', (
      tester,
    ) async {
      final router = createAppRouter();
      await tester.pumpWidget(EconomicLabApp(router: router));
      await tester.pumpAndSettle();

      // On shell route, bottom bar exists
      expect(
        find.byKey(const Key('app_bottom_navigation_bar')),
        findsOneWidget,
      );

      // Go to overlay route: /crisis/collapse
      router.go(AppRoutePaths.financialCollapse);
      await tester.pumpAndSettle();
      expect(find.text('Критическая неплатёжеспособность'), findsWidgets);
      expect(find.byKey(const Key('app_bottom_navigation_bar')), findsNothing);

      // Go to overlay route: /event
      router.go(AppRoutePaths.economicEvent);
      await tester.pumpAndSettle();
      expect(find.text('Экономическое событие'), findsWidgets);
      expect(find.byKey(const Key('app_bottom_navigation_bar')), findsNothing);
    });

    testWidgets('Convenience redirects route to designated locations', (
      tester,
    ) async {
      final router = createAppRouter();
      await tester.pumpWidget(EconomicLabApp(router: router));
      await tester.pumpAndSettle();

      router.go('/');
      await tester.pumpAndSettle();
      expect(find.text('Добро пожаловать!'), findsOneWidget);

      router.go('/settings');
      await tester.pumpAndSettle();
      expect(find.text('Параметры учебной модели'), findsOneWidget);

      router.go('/saves');
      await tester.pumpAndSettle();
      expect(find.text('Сохранения'), findsOneWidget);

      router.go('/new-game');
      await tester.pumpAndSettle();
      expect(find.text('Выбор предприятия'), findsWidgets);

      router.go('/crisis');
      await tester.pumpAndSettle();
      expect(find.text('N10_financial_collapse'), findsOneWidget);
    });

    testWidgets(
      'Mobile viewport (1080x2340 @ 3x) renders all routes without overflow',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2340);
        tester.view.devicePixelRatio = 3.0; // 360 x 780 logical pixels
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final router = createAppRouter();
        await tester.pumpWidget(EconomicLabApp(router: router));
        await tester.pumpAndSettle();

        for (final path in AppRoutePaths.allScreenPaths) {
          router.go(path);
          await tester.pumpAndSettle();
          expect(
            tester.takeException(),
            isNull,
            reason: 'RenderFlex overflow or exception on route: $path',
          );
        }
      },
    );

    testWidgets(
      'Back button navigates up through nested subroutes and closes overlays',
      (tester) async {
        final router = createAppRouter();
        await tester.pumpWidget(EconomicLabApp(router: router));
        await tester.pumpAndSettle();

        // 1. Deep nested route: /simulator/management/prices
        router.go(AppRoutePaths.managementPrices);
        await tester.pumpAndSettle();
        expect(find.text('N15_management_prices'), findsOneWidget);

        // Tap back button -> should go to /simulator/management
        await tester.tap(find.byTooltip('Назад'));
        await tester.pumpAndSettle();
        expect(find.text('06_business_management'), findsOneWidget);

        // Tap back button again -> should go to /simulator (SimulationPage)
        await tester.tap(find.byTooltip('Назад'));
        await tester.pumpAndSettle();
        expect(find.text('Панель предприятия'), findsOneWidget);

        // 2. Overlay route via push: /notifications
        router.push(AppRoutePaths.notifications);
        await tester.pumpAndSettle();
        expect(find.text('Уведомления'), findsOneWidget);

        // Tap close button on overlay -> should return to /simulator
        await tester.tap(find.byType(CloseButton));
        await tester.pumpAndSettle();
        expect(find.text('Панель предприятия'), findsOneWidget);
      },
    );

    testWidgets('Unknown route gracefully renders 404 error screen', (
      tester,
    ) async {
      final router = createAppRouter();
      await tester.pumpWidget(EconomicLabApp(router: router));
      await tester.pumpAndSettle();

      router.go('/some/unknown/deep/path');
      await tester.pumpAndSettle();

      expect(find.text('Страница не найдена'), findsWidgets);
      expect(find.text('404_not_found'), findsOneWidget);

      // Close button safely brings user to /home
      await tester.tap(find.byTooltip('Закрыть'));
      await tester.pumpAndSettle();
      expect(find.text('Добро пожаловать!'), findsOneWidget);
    });

    testWidgets(
      'Deep link launches via initialLocation initialize correct tab & stack',
      (tester) async {
        // 1. Deep link into Tab 1 (Simulator) nested subroute
        final simRouter = createAppRouter(
          initialLocation: AppRoutePaths.managementPrices,
        );
        await tester.pumpWidget(EconomicLabApp(router: simRouter));
        await tester.pumpAndSettle();

        expect(find.text('N15_management_prices'), findsOneWidget);
        final navBar = tester.widget<NavigationBar>(
          find.byKey(const Key('app_bottom_navigation_bar')),
        );
        expect(navBar.selectedIndex, 1);

        // Can navigate back in stack to management
        await tester.tap(find.byTooltip('Назад'));
        await tester.pumpAndSettle();
        expect(find.text('06_business_management'), findsOneWidget);

        // 2. Deep link into Tab 2 (Book) nested subroute
        final bookRouter = createAppRouter(
          initialLocation: AppRoutePaths.bookLessonTheory,
        );
        await tester.pumpWidget(EconomicLabApp(router: bookRouter));
        await tester.pumpAndSettle();
        expect(find.text('08_lesson_theory'), findsOneWidget);
        final bookNavBar = tester.widget<NavigationBar>(
          find.byKey(const Key('app_bottom_navigation_bar')),
        );
        expect(bookNavBar.selectedIndex, 2);

        // 3. Deep link into Tab 3 (Analytics) nested subroute
        final analyticsRouter = createAppRouter(
          initialLocation: AppRoutePaths.reportCashFlow,
        );
        await tester.pumpWidget(EconomicLabApp(router: analyticsRouter));
        await tester.pumpAndSettle();
        expect(find.text('N18_report_cashflow'), findsOneWidget);
        final analyticsNavBar = tester.widget<NavigationBar>(
          find.byKey(const Key('app_bottom_navigation_bar')),
        );
        expect(analyticsNavBar.selectedIndex, 3);

        // 4. Deep link into Tab 4 (More) nested subroute
        final moreRouter = createAppRouter(
          initialLocation: AppRoutePaths.settings,
        );
        await tester.pumpWidget(EconomicLabApp(router: moreRouter));
        await tester.pumpAndSettle();
        expect(find.text('Параметры учебной модели'), findsOneWidget);
        final moreNavBar = tester.widget<NavigationBar>(
          find.byKey(const Key('app_bottom_navigation_bar')),
        );
        expect(moreNavBar.selectedIndex, 4);

        // 5. Deep link into overlay route
        final overlayRouter = createAppRouter(
          initialLocation: AppRoutePaths.anticrisisMeasures,
        );
        await tester.pumpWidget(EconomicLabApp(router: overlayRouter));
        await tester.pumpAndSettle();
        expect(find.text('N16_anticrisis_measures'), findsOneWidget);
        expect(
          find.byKey(const Key('app_bottom_navigation_bar')),
          findsNothing,
        );
      },
    );

    testWidgets(
      'Android system back button pops subroutes and returns to Home tab',
      (tester) async {
        final router = createAppRouter();
        await tester.pumpWidget(EconomicLabApp(router: router));
        await tester.pumpAndSettle();

        // Navigate to subroute on Simulator tab
        router.go(AppRoutePaths.managementPrices);
        await tester.pumpAndSettle();
        expect(find.text('N15_management_prices'), findsOneWidget);

        // System back pops from prices to management
        final handledPricesPop = await tester.binding.handlePopRoute();
        expect(handledPricesPop, isTrue);
        await tester.pumpAndSettle();
        expect(find.text('06_business_management'), findsOneWidget);

        // System back pops from management to simulator root
        final handledMgmtPop = await tester.binding.handlePopRoute();
        expect(handledMgmtPop, isTrue);
        await tester.pumpAndSettle();
        expect(find.text('Панель предприятия'), findsOneWidget);

        // System back on Simulator root returns to Home tab
        final handledTabPop = await tester.binding.handlePopRoute();
        expect(handledTabPop, isTrue);
        await tester.pumpAndSettle();
        expect(find.text('Добро пожаловать!'), findsOneWidget);

        final navBar = tester.widget<NavigationBar>(
          find.byKey(const Key('app_bottom_navigation_bar')),
        );
        expect(navBar.selectedIndex, 0);

        // System back on Home tab root signals exit to OS
        final handledExit = await tester.binding.handlePopRoute();
        expect(handledExit, isFalse);
      },
    );

    testWidgets('System back button on Tab 0 subroute pops to Home root', (
      tester,
    ) async {
      final router = createAppRouter();
      await tester.pumpWidget(EconomicLabApp(router: router));
      await tester.pumpAndSettle();

      // Navigate to subroute on Home branch
      router.go(AppRoutePaths.firstLaunch);
      await tester.pumpAndSettle();
      expect(find.text('Как это работает'), findsOneWidget);

      // System back pops back to Home page
      final handledPop = await tester.binding.handlePopRoute();
      expect(handledPop, isTrue);
      await tester.pumpAndSettle();
      expect(find.text('Добро пожаловать!'), findsOneWidget);

      // Next system back exits
      final handledExit = await tester.binding.handlePopRoute();
      expect(handledExit, isFalse);
    });

    testWidgets(
      'System back button on 404 error and standalone overlay returns to Home',
      (tester) async {
        // 1. 404 screen system back
        final router404 = createAppRouter();
        await tester.pumpWidget(EconomicLabApp(router: router404));
        await tester.pumpAndSettle();

        router404.go('/unregistered/route/path');
        await tester.pumpAndSettle();
        expect(find.text('404_not_found'), findsOneWidget);

        final handled404 = await tester.binding.handlePopRoute();
        expect(handled404, isTrue);
        await tester.pumpAndSettle();
        expect(find.text('Добро пожаловать!'), findsOneWidget);

        // 2. Standalone deep-linked overlay system back
        final overlayRouter = createAppRouter(
          initialLocation: AppRoutePaths.economicEvent,
        );
        await tester.pumpWidget(EconomicLabApp(router: overlayRouter));
        await tester.pumpAndSettle();
        expect(find.text('04_economic_event'), findsOneWidget);

        final handledOverlay = await tester.binding.handlePopRoute();
        expect(handledOverlay, isTrue);
        await tester.pumpAndSettle();
        expect(find.text('Добро пожаловать!'), findsOneWidget);
      },
    );

    testWidgets(
      'Re-tapping active NavigationBar destination resets tab to initial route',
      (tester) async {
        final router = createAppRouter();
        await tester.pumpWidget(EconomicLabApp(router: router));
        await tester.pumpAndSettle();

        // Switch to Simulator and navigate deep
        router.go(AppRoutePaths.managementPrices);
        await tester.pumpAndSettle();
        expect(find.text('N15_management_prices'), findsOneWidget);

        // Switch away to Book
        await tester.tap(find.byKey(const Key('nav_destination_book')));
        await tester.pumpAndSettle();
        expect(find.text('07_economic_library'), findsOneWidget);

        // Switch back to Simulator (initialLocation: false) preserves nested route
        await tester.tap(find.byKey(const Key('nav_destination_simulator')));
        await tester.pumpAndSettle();
        expect(find.text('N15_management_prices'), findsOneWidget);

        // Tap Simulator AGAIN while active (initialLocation: true) resets to root
        await tester.tap(find.byKey(const Key('nav_destination_simulator')));
        await tester.pumpAndSettle();
        expect(find.text('Панель предприятия'), findsOneWidget);
      },
    );

    testWidgets(
      'Large accessibility text scale (1.5x) and narrow screen renders cleanly',
      (tester) async {
        tester.view.physicalSize = const Size(960, 1704); // 320x568 logical
        tester.view.devicePixelRatio = 3.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final router = createAppRouter();
        await tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(
              size: Size(320, 568),
              textScaler: TextScaler.linear(1.5),
            ),
            child: EconomicLabApp(router: router),
          ),
        );
        await tester.pumpAndSettle();

        // Check home page with 1.5x text scale on narrow 320px width
        expect(find.text('Добро пожаловать!'), findsOneWidget);
        expect(find.text('Экономическая лаборатория'), findsWidgets);
        expect(tester.takeException(), isNull);

        // Switch to all tabs to ensure 1.5x text scale causes no exceptions
        await tester.tap(find.byKey(const Key('nav_destination_simulator')));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        await tester.tap(find.byKey(const Key('nav_destination_book')));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        await tester.tap(find.byKey(const Key('nav_destination_analytics')));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        await tester.tap(find.byKey(const Key('nav_destination_more')));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
    );
  });
}
