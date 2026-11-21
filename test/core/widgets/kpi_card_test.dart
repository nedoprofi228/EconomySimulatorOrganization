import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:economic_lab/app/theme/app_colors.dart';
import 'package:economic_lab/app/theme/app_theme.dart';
import 'package:economic_lab/core/widgets/forecast_badge.dart';
import 'package:economic_lab/core/widgets/kpi_card.dart';

void main() {
  Widget buildHarness({required Widget child}) {
    return MaterialApp(
      theme: AppTheme.lightTheme,
      home: Scaffold(body: Center(child: child)),
    );
  }

  group('KpiCard Tests', () {
    testWidgets('renders title, value, and subtitle correctly', (tester) async {
      await tester.pumpWidget(
        buildHarness(
          child: const KpiCard(
            title: 'Выручка за месяц',
            value: '1 250 000,00 Br',
            subtitle: 'Апрель 2026',
          ),
        ),
      );

      expect(find.text('Выручка за месяц'), findsOneWidget);
      expect(find.text('1 250 000,00 Br'), findsOneWidget);
      expect(find.text('Апрель 2026'), findsOneWidget);
    });

    testWidgets('renders positive trend indicator with arrow and label', (
      tester,
    ) async {
      await tester.pumpWidget(
        buildHarness(
          child: const KpiCard(
            title: 'Прибыль',
            value: '14 200,00 Br',
            trend: KpiTrend.up,
            trendLabel: '+12,5%',
            status: KpiStatus.positive,
          ),
        ),
      );

      expect(find.text('+12,5%'), findsOneWidget);
      expect(find.byIcon(Icons.trending_up_rounded), findsOneWidget);
    });

    testWidgets('renders negative trend indicator with arrow and label', (
      tester,
    ) async {
      await tester.pumpWidget(
        buildHarness(
          child: const KpiCard(
            title: 'Чистая прибыль',
            value: '-4 500,00 Br',
            trend: KpiTrend.down,
            trendLabel: '-8,3%',
            status: KpiStatus.negative,
          ),
        ),
      );

      expect(find.text('-8,3%'), findsOneWidget);
      expect(find.byIcon(Icons.trending_down_rounded), findsOneWidget);

      final valueText = tester.widget<Text>(find.text('-4 500,00 Br'));
      expect(valueText.style?.color, equals(AppColors.danger));
    });

    testWidgets('renders icon and custom iconWidget', (tester) async {
      await tester.pumpWidget(
        buildHarness(
          child: const KpiCard(
            title: 'Деньги на счёте',
            value: '18 744,00 Br',
            icon: Icons.account_balance_wallet_outlined,
          ),
        ),
      );

      expect(
        find.byIcon(Icons.account_balance_wallet_outlined),
        findsOneWidget,
      );
    });

    testWidgets('renders badge widget when provided', (tester) async {
      await tester.pumpWidget(
        buildHarness(
          child: const KpiCard(
            title: 'Ожидаемый остаток',
            value: '85 000,00 Br',
            badge: ForecastBadge.forecast(isCompact: true),
          ),
        ),
      );

      expect(find.byType(ForecastBadge), findsOneWidget);
      expect(find.text('Прогноз'), findsOneWidget);
    });

    testWidgets('invokes onTap callback when card is tapped', (tester) async {
      var tapped = false;

      await tester.pumpWidget(
        buildHarness(
          child: KpiCard(
            title: 'Кликабельный показатель',
            value: '100 Br',
            onTap: () => tapped = true,
          ),
        ),
      );

      await tester.tap(find.byType(KpiCard));
      await tester.pumpAndSettle();

      expect(tapped, isTrue);
    });

    testWidgets('handles long titles and values without overflow', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360 * 3, 640 * 3);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        buildHarness(
          child: const SizedBox(
            width: 150,
            child: KpiCard(
              title: 'Очень длинный заголовок показателя предприятия',
              value: '999 999 999,99 Br',
              subtitle: 'Очень длинный подзаголовок периода времени',
              trend: KpiTrend.up,
              trendLabel: '+999,9%',
            ),
          ),
        ),
      );

      expect(tester.takeException(), isNull);
    });
  });
}
