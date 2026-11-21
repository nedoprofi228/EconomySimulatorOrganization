import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:economic_lab/app/theme/app_theme.dart';
import 'package:economic_lab/core/widgets/forecast_badge.dart';

void main() {
  Widget buildHarness({required Widget child}) {
    return MaterialApp(
      theme: AppTheme.lightTheme,
      home: Scaffold(body: Center(child: child)),
    );
  }

  group('ForecastBadge Tests', () {
    testWidgets('renders forecast badge with title «Прогноз»', (tester) async {
      await tester.pumpWidget(
        buildHarness(child: const ForecastBadge.forecast()),
      );

      expect(find.text('Прогноз'), findsOneWidget);
      expect(find.text('Оценка модели, не гарантия'), findsNothing);
    });

    testWidgets('renders disclaimer when showDisclaimer is true on forecast', (
      tester,
    ) async {
      await tester.pumpWidget(
        buildHarness(child: const ForecastBadge.forecast(showDisclaimer: true)),
      );

      expect(find.text('Прогноз'), findsOneWidget);
      expect(find.text('Оценка модели, не гарантия'), findsOneWidget);
    });

    testWidgets(
      'renders fact badge with title «Факт» and never shows disclaimer',
      (tester) async {
        await tester.pumpWidget(
          buildHarness(child: const ForecastBadge.fact()),
        );

        expect(find.text('Факт'), findsOneWidget);
        expect(find.text('Оценка модели, не гарантия'), findsNothing);
      },
    );

    testWidgets('supports customLabel and isCompact mode', (tester) async {
      await tester.pumpWidget(
        buildHarness(
          child: const ForecastBadge(
            type: ForecastBadgeType.forecast,
            customLabel: 'План продаж',
            isCompact: true,
          ),
        ),
      );

      expect(find.text('План продаж'), findsOneWidget);
    });
  });
}
