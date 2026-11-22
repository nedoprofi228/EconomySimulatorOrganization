import 'package:economic_lab/app/theme/app_theme.dart';
import 'package:economic_lab/core/storage/save_storage.dart';
import 'package:economic_lab/engine/model/obligation.dart';
import 'package:economic_lab/engine/simulation.dart';
import 'package:economic_lab/features/simulation/bloc/simulation_bloc.dart';
import 'package:economic_lab/features/simulation/view/notifications_page.dart';
import 'package:economic_lab/features/simulation/view/simulation_page.dart';
import 'package:flutter/material.dart' hide Simulation;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Widget buildTestApp({required SimulationBloc simulationBloc, Widget? home}) {
    return MaterialApp(
      theme: AppTheme.lightTheme,
      home: BlocProvider<SimulationBloc>.value(
        value: simulationBloc,
        child: home ?? const SimulationPage(),
      ),
    );
  }

  group('T31: SimulationPage (Business Dashboard) Widget Tests', () {
    testWidgets(
      'renders all components on Overview tab: header, time card, KPI, chart, feed',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final sim = Simulation.fromPreset(seed: 42);
        final bloc = SimulationBloc(
          saveStorage: SaveStorage(useInMemoryOnly: true),
          tickerStream: const Stream.empty(),
          initialSimulation: sim,
        );
        addTearDown(bloc.close);

        await tester.pumpWidget(buildTestApp(simulationBloc: bloc));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));

        // Шапка
        expect(find.text('Панель предприятия'), findsOneWidget);
        expect(find.text('Пекарня «Успех»'), findsOneWidget);

        // Карточка времени
        expect(find.textContaining('2026'), findsWidgets);
        expect(find.text('Продолжить'), findsOneWidget);
        expect(find.text('До события'), findsOneWidget);
        expect(find.text('До конца месяца'), findsOneWidget);

        // Вкладки
        expect(find.text('Обзор'), findsOneWidget);
        expect(find.text('Производство'), findsOneWidget);
        expect(find.text('Финансы'), findsOneWidget);

        // KPI карточки
        expect(find.text('Деньги на счёте'), findsOneWidget);
        expect(find.text('Выручка без НДС'), findsOneWidget);
        expect(find.text('Чистая прибыль'), findsOneWidget);
        expect(find.text('Платежи на 7 дней'), findsOneWidget);

        // График и лента
        expect(find.text('Деньги на счёте по дням'), findsOneWidget);
        expect(find.text('Лента операций'), findsOneWidget);

        // Нижняя кнопка
        expect(find.text('Управление предприятием'), findsOneWidget);
      },
    );

    testWidgets(
      'switching to Production and Finance tabs displays detailed sections',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final sim = Simulation.fromPreset(seed: 42);
        final bloc = SimulationBloc(
          saveStorage: SaveStorage(useInMemoryOnly: true),
          tickerStream: const Stream.empty(),
          initialSimulation: sim,
        );
        addTearDown(bloc.close);

        await tester.pumpWidget(buildTestApp(simulationBloc: bloc));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));

        // Переключаемся на вкладку «Производство»
        await tester.tap(find.text('Производство'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));

        expect(find.text('Суточный выпуск и продажи'), findsOneWidget);
        expect(find.text('Батон классический'), findsOneWidget);
        expect(find.text('Булочка утренняя'), findsOneWidget);
        expect(find.text('Круассан'), findsOneWidget);
        expect(find.text('Склад сырья и материалов (сч. 10)'), findsOneWidget);
        expect(find.text('Состояние оборудования'), findsOneWidget);
        expect(find.text('Печь ротационная'), findsOneWidget);

        // Переключаемся на вкладку «Финансы»
        await tester.tap(find.text('Финансы'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));

        expect(find.text('Денежные средства'), findsOneWidget);
        expect(find.text('Расчётный счёт в банке (сч. 51)'), findsOneWidget);
        expect(
          find.text('Кредит на открытие бизнеса (сч. 67)'),
          findsOneWidget,
        );
        expect(
          find.text('Расчёты по налогам и сборам (сч. 68, 69)'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'crisis mode displays red alert banner, disabled time controls, and red anticrisis button',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final sim = Simulation.fromPreset(seed: 42);
        // Устанавливаем критический уровень кризиса (N14)
        sim.enterprise.crisisLevel = CrisisLevel.critical;

        final bloc = SimulationBloc(
          saveStorage: SaveStorage(useInMemoryOnly: true),
          tickerStream: const Stream.empty(),
          initialSimulation: sim,
        );
        addTearDown(bloc.close);

        await tester.pumpWidget(buildTestApp(simulationBloc: bloc));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));

        // Статус «Кризис» и подсказка
        expect(find.text('Кризис'), findsOneWidget);
        expect(
          find.text('Сначала выберите антикризисные меры'),
          findsOneWidget,
        );

        // Баннер опасности
        expect(
          find.text(
            'Критическое состояние: просрочены обязательства, начисляется пеня!',
          ),
          findsOneWidget,
        );
        expect(
          find.text(
            'Просрочены обязательные платежи. Начисляется ежедневная пеня.',
          ),
          findsOneWidget,
        );

        // Красная кнопка «Антикризисные меры»
        expect(find.text('Антикризисные меры'), findsOneWidget);
      },
    );

    testWidgets(
      'NotificationsPage renders filter chips and notification cards (N13)',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final sim = Simulation.fromPreset(seed: 42);
        final bloc = SimulationBloc(
          saveStorage: SaveStorage(useInMemoryOnly: true),
          tickerStream: const Stream.empty(),
          initialSimulation: sim,
        );
        addTearDown(bloc.close);

        await tester.pumpWidget(
          buildTestApp(simulationBloc: bloc, home: const NotificationsPage()),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));

        expect(find.text('Уведомления'), findsOneWidget);
        expect(find.text('Все'), findsOneWidget);
        expect(find.text('Предупреждения'), findsOneWidget);
        expect(find.text('События'), findsOneWidget);
        expect(find.text('Последствия'), findsOneWidget);
        expect(find.text('Платежи'), findsOneWidget);

        // Карточки
        expect(find.text('Возможен кассовый разрыв'), findsOneWidget);
        expect(find.text('Подорожание муки'), findsOneWidget);
        expect(find.text('Аванс сотрудникам'), findsOneWidget);

        // Фильтрация: переключаемся на «Предупреждения»
        await tester.tap(find.text('Предупреждения'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));

        expect(find.text('Возможен кассовый разрыв'), findsOneWidget);
        expect(find.text('Аванс сотрудникам'), findsNothing);
      },
    );
  });
}
