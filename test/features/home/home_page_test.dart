import 'package:economic_lab/app/router.dart';
import 'package:economic_lab/app/theme/app_theme.dart';
import 'package:economic_lab/features/home/view/home_page.dart';
import 'package:economic_lab/features/simulation/bloc/simulation_bloc.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

void main() {
  group('HomePage & FirstLaunch Tests (T32)', () {
    late SimulationBloc simBloc;

    setUp(() {
      simBloc = SimulationBloc();
    });

    tearDown(() async {
      await simBloc.close();
    });

    Widget createTestWidget({required Widget child, GoRouter? router}) {
      if (router != null) {
        return BlocProvider<SimulationBloc>.value(
          value: simBloc,
          child: MaterialApp.router(
            theme: AppTheme.lightTheme,
            routerConfig: router,
          ),
        );
      }
      return BlocProvider<SimulationBloc>.value(
        value: simBloc,
        child: MaterialApp(theme: AppTheme.lightTheme, home: child),
      );
    }

    testWidgets('Renders FirstLaunchView when simulation is idle', (
      tester,
    ) async {
      await tester.pumpWidget(createTestWidget(child: const HomePage()));
      await tester.pumpAndSettle();

      expect(find.text('Добро пожаловать!'), findsOneWidget);
      expect(
        find.text(
          'Управляйте пекарней, изучайте экономику и проверяйте решения в симуляции.',
        ),
        findsOneWidget,
      );
      expect(find.text('Как это работает'), findsOneWidget);
      expect(find.text('Выберите предприятие и условия'), findsOneWidget);
      expect(find.text('Запустите время и принимайте решения'), findsOneWidget);
      expect(
        find.text('Разбирайте последствия с формулами из книги'),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('first_launch_start_button')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('first_launch_open_book_button')),
        findsOneWidget,
      );
    });

    testWidgets('Renders HomeDashboardView when simulation is started', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      simBloc.add(const GameStarted());
      await tester.pumpWidget(createTestWidget(child: const HomePage()));
      await tester.pumpAndSettle();

      expect(find.text('Добро пожаловать!'), findsOneWidget);
      expect(
        find.text(
          'Управляйте предприятием, изучайте экономику и принимайте решения.',
        ),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('home_continue_simulation_button')),
        findsOneWidget,
      );
      expect(find.text('Ваше предприятие'), findsOneWidget);
      expect(find.text('Пекарня «Успех»'), findsOneWidget);
      expect(find.text('Деньги на счёте'), findsOneWidget);
      expect(find.text('Выручка без НДС'), findsOneWidget);
      expect(find.text('Чистая прибыль'), findsOneWidget);
      expect(find.text('Рентабельность продаж'), findsOneWidget);
      expect(find.text('Сотрудники'), findsOneWidget);
      expect(find.text('Динамика чистой прибыли'), findsOneWidget);
      expect(find.text('Экономическая\nкнига'), findsOneWidget);
      expect(find.text('Аналитика'), findsOneWidget);
    });

    testWidgets('FirstLaunch buttons trigger navigation routes', (
      tester,
    ) async {
      final router = createAppRouter(initialLocation: AppRoutePaths.home);
      await tester.pumpWidget(
        createTestWidget(child: const SizedBox(), router: router),
      );
      await tester.pumpAndSettle();

      // Tap "Начать новую симуляцию" -> navigates to /simulator/choose-business
      await tester.tap(find.byKey(const Key('first_launch_start_button')));
      await tester.pumpAndSettle();

      expect(find.text('Выбор предприятия'), findsWidgets);
      expect(find.text('Пекарня «Успех»'), findsOneWidget);
    });
  });
}
