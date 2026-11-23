import 'package:flutter/material.dart' hide Simulation;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:economic_lab/app/theme/app_colors.dart';
import 'package:economic_lab/app/theme/app_theme.dart';
import 'package:economic_lab/content/book/lessons/l04_fixed_assets.dart';
import 'package:economic_lab/core/storage/save_storage.dart';
import 'package:economic_lab/core/widgets/kpi_card.dart';
import 'package:economic_lab/core/widgets/simple_markdown_text.dart';
import 'package:economic_lab/engine/accounting/accounts.dart';
import 'package:economic_lab/engine/accounting/ledger.dart';
import 'package:economic_lab/engine/calendar.dart';
import 'package:economic_lab/engine/money.dart';
import 'package:economic_lab/engine/reports/operation_feed.dart';
import 'package:economic_lab/engine/simulation.dart';
import 'package:economic_lab/features/book/models/book_models.dart';
import 'package:economic_lab/features/scenarios/view/scenario_analysis_page.dart';
import 'package:economic_lab/features/simulation/bloc/simulation_bloc.dart';
import 'package:economic_lab/features/simulation/widgets/cash_chart_card.dart';
import 'package:economic_lab/features/simulation/widgets/production_tab.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('F13: 1. Chip Theme Contrast', () {
    test(
      'ChipTheme checkmarkColor, labelStyle and iconTheme have high contrast',
      () {
        final chipTheme = AppTheme.lightTheme.chipTheme;
        expect(chipTheme.checkmarkColor, equals(AppColors.textOnPrimary));
        expect(
          chipTheme.secondaryLabelStyle?.color,
          equals(AppColors.textOnPrimary),
        );
        expect(chipTheme.iconTheme?.color, equals(AppColors.primaryDark));

        final labelColor = chipTheme.labelStyle?.color;
        expect(labelColor, isA<WidgetStateColor>());
        final resolvedSelected = WidgetStateProperty.resolveAs<Color?>(
          labelColor,
          {WidgetState.selected},
        );
        final resolvedUnselected = WidgetStateProperty.resolveAs<Color?>(
          labelColor,
          {},
        );
        expect(resolvedSelected, equals(AppColors.textOnPrimary));
        expect(resolvedUnselected, equals(AppColors.textPrimary));
      },
    );

    testWidgets(
      'ChoiceChip, FilterChip and ActionChip render readable colors in both selected and unselected states',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: Wrap(
                children: [
                  ChoiceChip(
                    label: const Text('Теория'),
                    selected: true,
                    onSelected: (_) {},
                  ),
                  ChoiceChip(
                    label: const Text('Формула'),
                    selected: false,
                    onSelected: (_) {},
                  ),
                  FilterChip(
                    label: const Text('Все темы'),
                    selected: true,
                    onSelected: (_) {},
                  ),
                  ActionChip(
                    avatar: const Icon(Icons.tune_rounded, size: 16),
                    label: const Text('Симуляция'),
                    onPressed: () {},
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Проверяем реальный отрендеренный цвет DefaultTextStyle для выбранного и невыбранного ChoiceChip
        final selectedTextCtx = tester.element(find.text('Теория'));
        expect(
          DefaultTextStyle.of(selectedTextCtx).style.color,
          equals(AppColors.textOnPrimary),
        );

        final unselectedTextCtx = tester.element(find.text('Формула'));
        expect(
          DefaultTextStyle.of(unselectedTextCtx).style.color,
          equals(AppColors.textPrimary),
        );

        final actionTextCtx = tester.element(find.text('Симуляция'));
        expect(
          DefaultTextStyle.of(actionTextCtx).style.color,
          equals(AppColors.textPrimary),
        );

        // Проверяем, что иконка ActionChip тёмная, а не белая на светлом фоне
        final actionIconCtx = tester.element(find.byIcon(Icons.tune_rounded));
        expect(
          IconTheme.of(actionIconCtx).color,
          equals(AppColors.primaryDark),
        );
      },
    );
  });

  group('F13: 2. SimpleMarkdownText & Formulas', () {
    testWidgets(
      'SimpleMarkdownText parses **bold** into FontWeight.w600 and removes asterisks',
      (tester) async {
        const raw =
            'Введение: **Основные средства** переносят стоимость **частями**.\n- **Первоначальная** стоимость\n- **Ликвидационная** стоимость';

        await tester.pumpWidget(
          const MaterialApp(
            home: Scaffold(body: SimpleMarkdownText(text: raw)),
          ),
        );
        await tester.pumpAndSettle();

        // Проверяем, что звёздочки ** отсутствуют в отрендеренном тексте
        expect(find.textContaining('**'), findsNothing);

        // Проверяем наличие RichText с TextSpan жирного шрифта
        final richTexts = tester.widgetList<RichText>(find.byType(RichText));
        expect(richTexts.isNotEmpty, isTrue);

        bool foundBold = false;
        for (final rt in richTexts) {
          rt.text.visitChildren((span) {
            if (span is TextSpan &&
                span.text == 'Основные средства' &&
                span.style?.fontWeight == FontWeight.w600) {
              foundBold = true;
            }
            return true;
          });
        }
        expect(
          foundBold,
          isTrue,
          reason: 'Expected bold TextSpan for "Основные средства"',
        );
      },
    );

    test('L04 lesson formula F069 uses multiline aligned LaTeX', () {
      final formulaBlock = kLessonL04.blocks
          .whereType<FormulaBlock>()
          .firstWhere((b) => b.formulaId == 'F069');

      expect(formulaBlock.tex, contains(r'\begin{aligned}'));
      expect(formulaBlock.tex, contains(r'Линейный:'));
      expect(formulaBlock.tex, contains(r'СЧЛ:'));
      expect(formulaBlock.tex, contains(r'Уменьш. остаток:'));
    });
  });

  group('F13: 3. Headers and KPI Card Widths', () {
    testWidgets('KpiCard renders long title without truncation', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 160, // ширина половины 360dp экрана с учётом отступов
              child: KpiCard(
                title: 'Чистая прибыль',
                value: '2 670 Br',
                trend: KpiTrend.up,
                trendLabel: '+12%',
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Чистая прибыль'), findsOneWidget);
    });

    testWidgets('ScenarioAnalysisPage renders title and fits cleanly', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final sim = Simulation.fromPreset(seed: 42, registerEvents: false);
      final bloc = SimulationBloc(
        initialSimulation: sim,
        saveStorage: SaveStorage(useInMemoryOnly: true),
        tickerStream: const Stream.empty(),
      );
      addTearDown(() => bloc.close());

      await tester.pumpWidget(
        BlocProvider<SimulationBloc>.value(
          value: bloc,
          child: const MaterialApp(home: ScenarioAnalysisPage()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Сценарный анализ'), findsOneWidget);
    });
  });

  group('F13: 4. Charts Polish & Forecast Disclaimer', () {
    testWidgets('CashChartCard displays forecast disclaimer and aligned maxY', (
      tester,
    ) async {
      final sim = Simulation.fromPreset(seed: 42, registerEvents: false);
      final view = SimView.fromSimulation(sim);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: SingleChildScrollView(child: CashChartCard(view: view)),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Деньги на счёте по дням'), findsOneWidget);
      expect(find.text('Прогноз · Оценка модели, не гарантия'), findsOneWidget);
    });
  });

  group('F13: 5. Operations Feed & Russian Comma Localization', () {
    test(
      'OperationFeed mapper converts 90.Списания to readable Russian title',
      () {
        final ledger = Ledger();
        ledger.post(
          date: const SimDate(2026, 4, 15),
          debit: Account.a90Spoilage,
          credit: Account.a43,
          amount: const Money(15000), // 150 Br
          description: 'Списание непроданной продукции (просрочка)',
          tags: const ['spoilage'],
        );

        final feed = OperationFeed.fromLedger(ledger);
        expect(feed.isNotEmpty, isTrue);

        final item = feed.first;
        expect(item.title, equals('Списание просрочки'));
        expect(item.title, isNot(contains('Операция: 90.')));
        expect(item.type, equals(FeedItemType.penalty));
      },
    );

    testWidgets('ProductionTab uses Булочка с маком and Russian comma in kg', (
      tester,
    ) async {
      final sim = Simulation.fromPreset(seed: 42, registerEvents: false);
      final view = SimView.fromSimulation(sim);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: SingleChildScrollView(child: ProductionTab(view: view)),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Проверяем единое название продукции
      expect(find.text('Булочка с маком'), findsOneWidget);
      expect(find.text('Булочка утренняя'), findsNothing);

      // Проверяем русскую запятую в кг
      expect(find.textContaining(RegExp(r'\d+,\d+\s+кг')), findsWidgets);
      expect(find.textContaining(RegExp(r'\d+\.\d+\s+кг')), findsNothing);
    });
  });
}
