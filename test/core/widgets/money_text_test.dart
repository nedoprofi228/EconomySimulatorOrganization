import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:economic_lab/app/theme/app_colors.dart';
import 'package:economic_lab/app/theme/app_theme.dart';
import 'package:economic_lab/core/widgets/money_text.dart';

void main() {
  Widget buildHarness({required Widget child}) {
    return MaterialApp(
      theme: AppTheme.lightTheme,
      home: Scaffold(body: Center(child: child)),
    );
  }

  group('MoneyText Tests', () {
    testWidgets('formats positive amount in kopecks correctly', (tester) async {
      await tester.pumpWidget(buildHarness(child: const MoneyText(125000000)));

      expect(find.text('1\u00A0250\u00A0000,00\u00A0Br'), findsOneWidget);
    });

    testWidgets('formats zero amount correctly', (tester) async {
      await tester.pumpWidget(buildHarness(child: const MoneyText(0)));

      expect(find.text('0,00\u00A0Br'), findsOneWidget);
    });

    testWidgets('formats negative amount correctly', (tester) async {
      await tester.pumpWidget(buildHarness(child: const MoneyText(-150000)));

      expect(find.text('-1\u00A0500,00\u00A0Br'), findsOneWidget);
    });

    testWidgets('hides kopecks when showKopecks is false', (tester) async {
      await tester.pumpWidget(
        buildHarness(child: const MoneyText(12500050, showKopecks: false)),
      );

      expect(find.text('125\u00A0001\u00A0Br'), findsOneWidget);
    });

    testWidgets('supports rubles convenience constructor', (tester) async {
      await tester.pumpWidget(buildHarness(child: MoneyText.rubles(2.50)));

      expect(find.text('2,50\u00A0Br'), findsOneWidget);
    });

    testWidgets('applies colorize logic correctly', (tester) async {
      await tester.pumpWidget(
        buildHarness(
          child: const Column(
            children: [
              MoneyText(10000, colorize: true, key: Key('positive')),
              MoneyText(-10000, colorize: true, key: Key('negative')),
            ],
          ),
        ),
      );

      final posText = tester.widget<Text>(
        find.descendant(
          of: find.byKey(const Key('positive')),
          matching: find.byType(Text),
        ),
      );
      expect(posText.style?.color, equals(AppColors.primaryDark));

      final negText = tester.widget<Text>(
        find.descendant(
          of: find.byKey(const Key('negative')),
          matching: find.byType(Text),
        ),
      );
      expect(negText.style?.color, equals(AppColors.danger));
    });

    testWidgets('supports showSign and prefix', (tester) async {
      await tester.pumpWidget(
        buildHarness(
          child: const MoneyText(50000, showSign: true, prefix: 'от '),
        ),
      );

      expect(find.text('от +500,00\u00A0Br'), findsOneWidget);
    });

    testWidgets('supports custom currency symbol', (tester) async {
      await tester.pumpWidget(
        buildHarness(child: const MoneyText(50000, symbol: 'BYN')),
      );

      expect(find.text('500,00\u00A0BYN'), findsOneWidget);
    });
  });
}
