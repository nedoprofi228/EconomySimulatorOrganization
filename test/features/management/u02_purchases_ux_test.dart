import 'package:flutter/material.dart' hide Simulation;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:economic_lab/app/theme/app_theme.dart';
import 'package:economic_lab/core/storage/save_storage.dart';
import 'package:economic_lab/engine/decisions/decision.dart';
import 'package:economic_lab/engine/model/supply_rule.dart';
import 'package:economic_lab/engine/simulation.dart';
import 'package:economic_lab/features/management/view/management_page.dart';
import 'package:economic_lab/features/management/widgets/order_sheet.dart';
import 'package:economic_lab/features/management/widgets/purchases_tab.dart';
import 'package:economic_lab/features/management/widgets/supply_calendar_card.dart';
import 'package:economic_lab/features/management/widgets/supply_rule_sheet.dart';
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

  group(
    'U02: PurchasesTab UX, SupplyCalendarCard, SupplyRuleSheet, and OrderSheet Tests',
    () {
      testWidgets(
        '1) Stockout warning banner appears in SupplyCalendarCard when auto-order is disabled',
        (tester) async {
          tester.view.physicalSize = const Size(1080, 2400);
          tester.view.devicePixelRatio = 2.0;
          addTearDown(() {
            tester.view.resetPhysicalSize();
            tester.view.resetDevicePixelRatio();
          });

          // Выключаем автозаказ
          simulation.enterprise.isAutoOrderEnabled = false;

          await tester.pumpWidget(buildTestableWidget(initialTab: 2));
          await tester.pumpAndSettle();

          expect(find.byType(PurchasesTab), findsOneWidget);
          expect(find.byType(SupplyCalendarCard), findsOneWidget);

          // Проверяем наличие предупреждения о выключенном автозаказе
          expect(
            find.textContaining(
              'Автозаказ выключен — настройте правила по материалам',
            ),
            findsOneWidget,
          );

          // Проверяем баннер ближайшей просадки (масло исчерпывается первым) и дату просадки упаковки
          expect(
            find.textContaining('Ближайшая просадка: Масло'),
            findsOneWidget,
          );
          expect(find.textContaining('Просадка 04.01'), findsWidgets);
          expect(find.textContaining('Риск простоя: ~'), findsOneWidget);
        },
      );

      testWidgets(
        '2) Tapping material opens SupplyRuleSheet, changing to scheduled mode submits SetSupplyRule',
        (tester) async {
          tester.view.physicalSize = const Size(1080, 2400);
          tester.view.devicePixelRatio = 2.0;
          addTearDown(() {
            tester.view.resetPhysicalSize();
            tester.view.resetDevicePixelRatio();
          });

          await tester.pumpWidget(buildTestableWidget(initialTab: 2));
          await tester.pumpAndSettle();

          // Нажимаем на строку муки в таблице материалов
          final flourRowFinder = find.text('Мука пшеничная в/с, кг');
          await tester.ensureVisible(flourRowFinder);
          await tester.tap(flourRowFinder);
          await tester.pumpAndSettle();

          // Открылся SupplyRuleSheet
          expect(find.byType(SupplyRuleSheet), findsOneWidget);
          expect(find.text('Настройка поставок'), findsOneWidget);
          expect(find.text('Режим поставки'), findsOneWidget);
          expect(find.text('По графику'), findsOneWidget);

          // Переключаем на режим «По графику»
          await tester.tap(find.text('По графику'));
          await tester.pumpAndSettle();

          expect(find.text('Интервал поставки'), findsOneWidget);

          // Нажимаем «Сохранить правило»
          final saveBtn = find.widgetWithText(
            FilledButton,
            'Сохранить правило',
          );
          expect(saveBtn, findsOneWidget);
          await tester.tap(saveBtn);
          await tester.pumpAndSettle();

          // Проверяем, что модалка закрылась
          expect(find.byType(SupplyRuleSheet), findsNothing);

          // Проверяем отправленное решение в очереди симуляции
          expect(
            simulation.pendingDecisions.any(
              (d) =>
                  d is SetSupplyRule &&
                  d.rule.materialId == 'flour' &&
                  d.rule.mode == SupplyMode.scheduled,
            ),
            isTrue,
          );
        },
      );

      testWidgets(
        '3) Active order in transit appears in «Заказы в пути» and material row shows (+X в пути)',
        (tester) async {
          tester.view.physicalSize = const Size(1080, 2400);
          tester.view.devicePixelRatio = 2.0;
          addTearDown(() {
            tester.view.resetPhysicalSize();
            tester.view.resetDevicePixelRatio();
          });

          // Оформляем заказ сахара 500 кг
          simulation.enterprise.orderMaterial(
            materialId: 'sugar',
            quantity: 500.0,
          );

          await tester.pumpWidget(buildTestableWidget(initialTab: 2));
          await tester.pumpAndSettle();

          expect(find.text('Заказы в пути'), findsOneWidget);
          expect(find.text('500 кг'), findsWidgets);
          expect(find.textContaining('(+500 в пути)'), findsOneWidget);
        },
      );

      testWidgets(
        '4) OrderSheet displays «Птицефабрика» for egg and remaining cash balance check for butter',
        (tester) async {
          tester.view.physicalSize = const Size(1080, 2400);
          tester.view.devicePixelRatio = 2.0;
          addTearDown(() {
            tester.view.resetPhysicalSize();
            tester.view.resetDevicePixelRatio();
          });

          // Тест OrderSheet напрямую с яйцом
          await tester.pumpWidget(
            BlocProvider<SimulationBloc>.value(
              value: simulationBloc,
              child: MaterialApp(
                theme: AppTheme.lightTheme,
                home: Scaffold(
                  body: OrderSheet(
                    key: const ValueKey('egg_order_sheet'),
                    simulation: simulation,
                    initialMaterialId: 'egg',
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.text('Птицефабрика'), findsOneWidget);

          // Теперь тестируем с маслом (масло имеет isPrepayment = true)
          await tester.pumpWidget(
            BlocProvider<SimulationBloc>.value(
              value: simulationBloc,
              child: MaterialApp(
                theme: AppTheme.lightTheme,
                home: Scaffold(
                  body: OrderSheet(
                    key: const ValueKey('butter_order_sheet'),
                    simulation: simulation,
                    initialMaterialId: 'butter',
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.text('Маслозавод'), findsOneWidget);
          expect(
            find.textContaining('Остаток на счёте после предоплаты:'),
            findsOneWidget,
          );
        },
      );
    },
  );
}
