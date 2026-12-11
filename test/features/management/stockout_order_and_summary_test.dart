import 'package:economic_lab/app/theme/app_theme.dart';
import 'package:economic_lab/core/storage/save_storage.dart';
import 'package:economic_lab/engine/decisions/decision.dart';
import 'package:economic_lab/engine/model/supply_rule.dart';
import 'package:economic_lab/engine/presets/bakery_preset.dart';
import 'package:economic_lab/engine/presets/furniture_preset.dart';
import 'package:economic_lab/engine/presets/textile_preset.dart';
import 'package:economic_lab/engine/reports/bakery_pipeline.dart';
import 'package:economic_lab/engine/reports/business_pulse.dart';
import 'package:economic_lab/engine/reports/supply_forecast.dart';
import 'package:economic_lab/engine/settings/sim_settings.dart';
import 'package:economic_lab/engine/simulation.dart';
import 'package:economic_lab/features/management/view/management_page.dart';
import 'package:economic_lab/features/management/widgets/order_sheet.dart';
import 'package:economic_lab/features/management/widgets/supply_rule_sheet.dart';
import 'package:economic_lab/features/simulation/bloc/simulation_bloc.dart';
import 'package:flutter/material.dart' hide Simulation;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Raw material ordering, stockout banner & summaries', () {
    test(
      'buildSupplyForecast & buildBakeryPipeline immediately reflect pending OrderMaterial and SetSupplyRule',
      () {
        final sim = Simulation.fromPreset(seed: 42);
        sim.enterprise.isAutoOrderEnabled = false;

        final before = buildSupplyForecast(
          enterprise: sim.enterprise,
          pendingDecisions: sim.pendingDecisions,
        );
        final butterBefore = before.firstWhere((f) => f.materialId == 'butter');
        expect(butterBefore.hasStockoutRisk, isTrue);
        expect(butterBefore.onOrderQty, 0.0);

        // Оформляем заказ масла с запасом на 14 дней
        sim.submitDecision(
          OrderMaterial(
            date: sim.currentDate,
            materialId: 'butter',
            quantity: 200.0,
          ),
        );

        final afterOrder = buildSupplyForecast(
          enterprise: sim.enterprise,
          pendingDecisions: sim.pendingDecisions,
        );
        final butterAfter = afterOrder.firstWhere(
          (f) => f.materialId == 'butter',
        );
        expect(butterAfter.onOrderQty, 200.0);
        expect(butterAfter.nearestDeliveryDate, isNotNull);
        expect(butterAfter.hasStockoutRisk, isFalse);

        // Оформляем правило Авто ROP на упаковку — просадка по упаковке уходит сразу
        sim.submitDecision(
          SetSupplyRule(
            date: sim.currentDate,
            rule: const SupplyRule(
              materialId: 'packaging',
              mode: SupplyMode.autoRop,
              safetyDays: 2,
              targetDays: 7,
            ),
          ),
        );
        final afterRule = buildSupplyForecast(
          enterprise: sim.enterprise,
          pendingDecisions: sim.pendingDecisions,
        );
        final packAfter = afterRule.firstWhere(
          (f) => f.materialId == 'packaging',
        );
        expect(packAfter.hasStockoutRisk, isFalse);

        // Конвейер «Сырьё» также учитывает pendingDecisions
        final pipe = buildBakeryPipeline(
          sim.enterprise,
          pendingDecisions: sim.pendingDecisions,
        );
        expect(pipe.supply.id, 'supply');
      },
    );

    testWidgets(
      'Clicking stockout banner «Заказать» button immediately updates Заказы в пути, table badge and calendar',
      (tester) async {
        tester.view.physicalSize = const Size(1440, 1000);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final sim = Simulation.fromPreset(seed: 42);
        sim.enterprise.isAutoOrderEnabled = false;
        final bloc = SimulationBloc(
          saveStorage: SaveStorage(useInMemoryOnly: true),
          tickerStream: const Stream.empty(),
          initialSimulation: sim,
        );
        addTearDown(bloc.close);

        await tester.pumpWidget(
          BlocProvider<SimulationBloc>.value(
            value: bloc,
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const ManagementPage(initialTab: 2),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // До заказа: активных доставок нет и горит баннер ближайшей просадки по Маслу
        expect(find.text('Сейчас активных доставок нет'), findsOneWidget);
        expect(
          find.textContaining('Ближайшая просадка: Масло'),
          findsOneWidget,
        );

        // Нажимаем кнопку «Заказать» прямо в красном баннере просадки
        final bannerBtn = find.byKey(const Key('stockout_banner_order_btn'));
        expect(bannerBtn, findsOneWidget);
        await tester.tap(bannerBtn);
        await tester.pumpAndSettle();

        expect(find.byType(OrderSheet), findsOneWidget);
        expect(find.text('Маслозавод'), findsOneWidget);

        // Выбираем партию на 14 дней и оформляем заказ
        await tester.tap(find.byKey(const Key('order_preset_14d')));
        await tester.pumpAndSettle();

        final confirmBtn = find.descendant(
          of: find.byType(OrderSheet),
          matching: find.widgetWithText(FilledButton, 'Оформить заказ'),
        );
        await tester.tap(confirmBtn);
        await tester.pumpAndSettle();

        // Модалка закрылась, заказ МГНОВЕННО появился в «Заказы в пути»
        expect(find.byType(OrderSheet), findsNothing);
        expect(find.text('Сейчас активных доставок нет'), findsNothing);
        expect(find.byKey(const Key('queued_order_butter')), findsOneWidget);

        // Баннер ближайшей просадки больше НЕ ругается на Масло (просадка по Маслу закрыта!)
        expect(find.textContaining('Ближайшая просадка: Масло'), findsNothing);
      },
    );

    testWidgets(
      'Furniture & Textile show proper Russian material/supplier names, USN tax label, and SupplyRuleSheet -> OrderSheet works',
      (tester) async {
        tester.view.physicalSize = const Size(1440, 1000);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final baseSettings = SimSettings.defaults();
        final usnSettings = baseSettings.copyWith(
          tax: baseSettings.tax.copyWith(taxSystem: 'usn'),
        );
        final sim = Simulation.fromPreset(
          preset: FurniturePreset.create(),
          settings: usnSettings,
          seed: 42,
        );
        sim.enterprise.isAutoOrderEnabled = false;
        final bloc = SimulationBloc(
          saveStorage: SaveStorage(useInMemoryOnly: true),
          tickerStream: const Stream.empty(),
          initialSimulation: sim,
        );
        addTearDown(bloc.close);

        await tester.pumpWidget(
          BlocProvider<SimulationBloc>.value(
            value: bloc,
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const ManagementPage(initialTab: 2),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Нет сырых английских ID в календаре просадки
        expect(find.text('ldsp'), findsNothing);
        expect(find.text('pine_wood'), findsNothing);
        expect(find.text('ЛДСП'), findsWidgets);
        expect(find.text('Массив сосны'), findsWidgets);

        // Открываем SupplyRuleSheet по ЛДСП и переходим в OrderSheet через кнопку «Сделать разовый заказ сейчас»
        await tester.tap(find.text('ЛДСП').first);
        await tester.pumpAndSettle();
        expect(find.byType(SupplyRuleSheet), findsOneWidget);
        expect(find.text('Плитный комбинат'), findsOneWidget);

        final quickOrderInRule = find.text('Сделать разовый заказ сейчас');
        await tester.ensureVisible(quickOrderInRule);
        await tester.tap(quickOrderInRule);
        await tester.pumpAndSettle();

        expect(find.byType(OrderSheet), findsOneWidget);
        expect(find.text('Плитный комбинат'), findsOneWidget);
        expect(find.text('НДС (УСН · включён в стоимость)'), findsOneWidget);

        // Проверяем также Швейное предприятие в buildSupplyForecast
        final textileSim = Simulation.fromPreset(
          preset: TextilePreset.create(),
          seed: 42,
        );
        textileSim.enterprise.isAutoOrderEnabled = false;
        final textileForecasts = buildSupplyForecast(
          enterprise: textileSim.enterprise,
        );
        expect(textileForecasts.length, 5);
        expect(
          textileForecasts.every((f) => f.dailyMarginAtRisk.kopecks >= 0),
          isTrue,
        );
      },
    );

    test(
      'With auto-order ON at default plan, Bakery, Furniture and Textile produce zero false supply warnings over 30 days',
      () {
        for (final preset in [
          BakeryPreset.defaultPreset(),
          FurniturePreset.create(),
          TextilePreset.create(),
        ]) {
          final sim = Simulation.fromPreset(
            preset: preset,
            settings: SimSettings.realistic(),
            seed: 42,
            registerEvents: false,
          );
          for (var d = 0; d <= 30; d++) {
            final forecasts = buildSupplyForecast(
              enterprise: sim.enterprise,
              horizonDays: 14,
              pendingDecisions: sim.pendingDecisions,
            );
            final pipe = buildBakeryPipeline(
              sim.enterprise,
              pendingDecisions: sim.pendingDecisions,
            );
            final pulse = buildBusinessPulse(
              sim.enterprise,
              pipeline: pipe,
              pendingDecisions: sim.pendingDecisions,
            );

            expect(
              forecasts.every((f) => !f.hasStockoutRisk),
              isTrue,
              reason: '${preset.industry} day $d false stockout',
            );
            expect(
              pipe.supply.status,
              PipelineStageStatus.ok,
              reason: '${preset.industry} day $d false supply warning',
            );
            expect(
              pulse.any(
                (s) => s.actionRoute == '/simulator/management/purchases',
              ),
              isFalse,
              reason: '${preset.industry} day $d false pulse supply alert',
            );
            if (d < 30) sim.step();
          }
        }
      },
    );

    test(
      'Exact-zero end stock (stock == dailyConsumption) is not flagged as a stockout',
      () {
        final sim = Simulation.fromPreset(seed: 42);
        sim.enterprise.isAutoOrderEnabled = false;
        var exactButterDaily = 0.0;
        for (final p in sim.enterprise.preset.products) {
          final plan =
              sim.enterprise.productionPlan[p.id] ?? p.dailyProductionPlan;
          exactButterDaily +=
              plan *
              (sim.enterprise.preset.consumptionNorms[p.id]?['butter'] ?? 0.0);
        }
        sim.enterprise.materialStock['butter'] = exactButterDaily;
        sim.enterprise.orderMaterial(materialId: 'butter', quantity: 40.0);

        final forecasts = buildSupplyForecast(
          enterprise: sim.enterprise,
          horizonDays: 3,
        );
        final butter = forecasts.firstWhere((f) => f.materialId == 'butter');
        expect(butter.days[0].projectedStockEnd, 0.0);
        expect(butter.days[0].health, isNot(SupplyDayHealth.stockout));
        expect(butter.hasStockoutRisk, isFalse);
      },
    );
  });
}
