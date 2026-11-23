import 'dart:io';

import 'package:economic_lab/app/theme/app_theme.dart';
import 'package:economic_lab/engine/calendar.dart';
import 'package:economic_lab/engine/decisions/decision.dart';
import 'package:economic_lab/engine/events/scheduled_effect_item.dart';
import 'package:economic_lab/engine/money.dart';
import 'package:economic_lab/engine/simulation.dart';
import 'package:economic_lab/features/book/cubit/book_progress_cubit.dart';
import 'package:economic_lab/features/book/view/lesson_summary_page.dart';
import 'package:economic_lab/features/reports/view/decision_detail_page.dart';
import 'package:economic_lab/features/reports/view/decision_history_page.dart';
import 'package:economic_lab/features/reports/view/reports_page.dart';
import 'package:economic_lab/features/settings/view/about_page.dart';
import 'package:economic_lab/features/settings/view/more_page.dart';
import 'package:economic_lab/features/simulation/bloc/simulation_bloc.dart';
import 'package:flutter/material.dart' hide Simulation;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

void main() {
  group('F08: UI Polish, Debug Badges Removal, and Stub Replacement', () {
    late Simulation simulation;
    late SimulationBloc simBloc;

    setUp(() {
      simulation = Simulation.fromPreset(seed: 42, registerEvents: false);
      simBloc = SimulationBloc(initialSimulation: simulation);
    });

    tearDown(() async {
      await simBloc.close();
    });
    testWidgets(
      '1) AboutPage renders project information and RB jurisdiction',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final router = GoRouter(
          initialLocation: '/more/about',
          routes: [
            GoRoute(
              path: '/more/about',
              builder: (context, state) => const AboutPage(),
            ),
            GoRoute(
              path: '/book',
              builder: (context, state) => const Scaffold(body: Text('Book')),
            ),
          ],
        );

        await tester.pumpWidget(
          MaterialApp.router(theme: AppTheme.lightTheme, routerConfig: router),
        );
        await tester.pumpAndSettle();

        expect(find.text('О проекте'), findsWidgets);
        expect(find.text('Экономическая лаборатория'), findsOneWidget);
        expect(find.text('Республика Беларусь'), findsOneWidget);
        expect(find.text('Белорусский рубль (Br)'), findsOneWidget);
        expect(find.text('1.0.0 (Release)'), findsOneWidget);
        expect(find.text('Открыть интерактивную книгу'), findsOneWidget);
      },
    );

    testWidgets(
      '2) DecisionDetailPage renders decision parameters and effect',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: const DecisionDetailPage(
              data: {
                'title': 'Изменение цены',
                'variant': 'Батон нарезной: 2,50 Br',
                'effectDescription':
                    'Спрос вырос, маржинальный доход увеличился',
                'date': SimDate(2026, 4, 15),
                'lessonId': 'L03_price_elasticity',
                'isNegative': false,
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Разбор решения'), findsOneWidget);
        expect(find.text('Изменение цены'), findsOneWidget);
        expect(find.textContaining('Батон нарезной: 2,50 Br'), findsOneWidget);
        expect(
          find.text('Спрос вырос, маржинальный доход увеличился'),
          findsOneWidget,
        );
        expect(find.text('Открыть тему в учебнике'), findsOneWidget);
      },
    );

    testWidgets(
      '3) LessonSummaryPage renders conclusions, advice and mistakes for lesson',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final router = GoRouter(
          initialLocation: '/book/lesson/summary?id=L01_cost_price',
          routes: [
            GoRoute(
              path: '/book/lesson/summary',
              builder: (context, state) {
                final id = state.uri.queryParameters['id'];
                return LessonSummaryPage(lessonId: id);
              },
            ),
          ],
        );

        await tester.pumpWidget(
          MultiBlocProvider(
            providers: [
              BlocProvider<BookProgressCubit>(
                create: (_) => BookProgressCubit(),
              ),
            ],
            child: MaterialApp.router(
              theme: AppTheme.lightTheme,
              routerConfig: router,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Итоги урока'), findsOneWidget);
        expect(find.text('Ключевые выводы'), findsOneWidget);
        expect(
          find.text('Отметить прочитанным и перейти к тесту'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      '4) DecisionHistoryPage renders human-readable Russian descriptions and event history',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        simulation.decisions.add(
          const SetPrice(
            date: SimDate(2026, 1, 5),
            productId: 'baton',
            price: Money(250),
          ),
        );
        simulation.decisions.add(
          const SetProductionPlan(
            date: SimDate(2026, 1, 6),
            productId: 'baton',
            dailyQuantity: 700,
          ),
        );
        simulation.eventsSystem.history.add(
          const EventHistoryEntry(
            dayIndex: 10,
            dateString: '2026-01-11',
            eventId: 'E01',
            choiceId: 'B',
            probabilisticSuccess: true,
            title: 'Рост цен на муку',
            explanation: 'Заключён долгосрочный контракт с фиксацией цены',
          ),
        );

        await tester.pumpWidget(
          BlocProvider<SimulationBloc>.value(
            value: simBloc,
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const DecisionHistoryPage(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('История решений'), findsOneWidget);
        expect(find.text('Изменение цены'), findsOneWidget);
        expect(find.text('План производства'), findsOneWidget);
        expect(
          find.textContaining('Событие: Рост цен на муку'),
          findsOneWidget,
        );
        expect(find.textContaining('Батон нарезной'), findsWidgets);
        expect(find.textContaining('700 шт./день'), findsOneWidget);
        expect(find.textContaining('2,50'), findsOneWidget);
      },
    );

    testWidgets(
      '5) ReportsPage AppBar title updates dynamically on tab switch',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          BlocProvider<SimulationBloc>.value(
            value: simBloc,
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const ReportsPage(initialTab: 0),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Отчёты: Прибыли и убытки'), findsWidgets);

        // Тап на вкладку Маржинальный отчёт
        await tester.tap(find.text('Маржинальный'));
        await tester.pumpAndSettle();
        expect(find.text('Отчёты: Маржинальный отчёт'), findsOneWidget);

        // Тап на вкладку Движение денег
        await tester.tap(find.text('Движение денег'));
        await tester.pumpAndSettle();
        expect(find.text('Отчёты: Движение денег'), findsOneWidget);

        // Тап на вкладку Баланс
        await tester.tap(find.text('Баланс'));
        await tester.pumpAndSettle();
        expect(find.text('Отчёты: Бухгалтерский баланс'), findsOneWidget);
      },
    );

    testWidgets('6) MorePage has no visible N11/N12 badges', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        MaterialApp(theme: AppTheme.lightTheme, home: const MorePage()),
      );
      await tester.pumpAndSettle();

      expect(find.text('N11'), findsNothing);
      expect(find.text('N12'), findsNothing);
      expect(find.text('О проекте'), findsOneWidget);
    });

    test(
      '7) Architectural purity: zero occurrences of Color(0x in lib/features/',
      () {
        final featuresDir = Directory('lib/features');
        final dartFiles = featuresDir
            .listSync(recursive: true)
            .whereType<File>()
            .where((f) => f.path.endsWith('.dart'));

        for (final file in dartFiles) {
          final content = file.readAsStringSync();
          expect(
            content.contains('Color(0x'),
            isFalse,
            reason:
                'File ${file.path} contains forbidden Color(0x...). All colors must be from AppColors.',
          );
        }
      },
    );
  });
}
