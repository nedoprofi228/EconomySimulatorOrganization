import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:economic_lab/app/theme/app_colors.dart';
import 'package:economic_lab/app/theme/app_theme.dart';
import 'package:economic_lab/core/widgets/value_row.dart';

void main() {
  Widget buildHarness({required Widget child}) {
    return MaterialApp(
      theme: AppTheme.lightTheme,
      home: Scaffold(body: Center(child: child)),
    );
  }

  group('ValueRow Tests', () {
    testWidgets('renders simple label and value', (tester) async {
      await tester.pumpWidget(
        buildHarness(
          child: const ValueRow(
            label: 'Постоянные расходы',
            value: '4 200,00 Br',
          ),
        ),
      );

      expect(find.text('Постоянные расходы'), findsOneWidget);
      expect(find.text('4 200,00 Br'), findsOneWidget);
    });

    testWidgets('renders subtitle and leading widget', (tester) async {
      await tester.pumpWidget(
        buildHarness(
          child: const ValueRow(
            label: 'Сырьё',
            subtitle: 'Мука высшего сорта',
            leading: Icon(Icons.inventory_2_outlined, key: Key('row_leading')),
            value: '300 кг',
          ),
        ),
      );

      expect(find.text('Сырьё'), findsOneWidget);
      expect(find.text('Мука высшего сорта'), findsOneWidget);
      expect(find.byKey(const Key('row_leading')), findsOneWidget);
      expect(find.text('300 кг'), findsOneWidget);
    });

    testWidgets(
      'renders decision preview mode «было → станет» with arrow and delta',
      (tester) async {
        await tester.pumpWidget(
          buildHarness(
            child: const ValueRow(
              label: 'Цена батона',
              previousValue: '2,50 Br',
              newValue: '2,80 Br',
              delta: '+0,30 Br',
              isDeltaPositive: true,
            ),
          ),
        );

        expect(find.text('Цена батона'), findsOneWidget);
        expect(find.text('2,50 Br'), findsOneWidget);
        expect(find.byIcon(Icons.arrow_forward_rounded), findsOneWidget);
        expect(find.text('2,80 Br'), findsOneWidget);
        expect(find.text('+0,30 Br'), findsOneWidget);

        final newValueText = tester.widget<Text>(find.text('2,80 Br'));
        expect(newValueText.style?.color, equals(AppColors.primary));
      },
    );

    testWidgets('renders negative delta correctly', (tester) async {
      await tester.pumpWidget(
        buildHarness(
          child: const ValueRow(
            label: 'Остаток счёта',
            value: '8 100,00 Br',
            delta: '-900,00 Br',
            isDeltaPositive: false,
          ),
        ),
      );

      expect(find.text('-900,00 Br'), findsOneWidget);
      final deltaText = tester.widget<Text>(find.text('-900,00 Br'));
      expect(deltaText.style?.color, equals(AppColors.danger));
    });

    testWidgets('invokes onTap callback when row is clicked', (tester) async {
      var tapped = false;

      await tester.pumpWidget(
        buildHarness(
          child: ValueRow(
            label: 'Кликабельный параметр',
            value: '100 Br',
            onTap: () => tapped = true,
          ),
        ),
      );

      await tester.tap(find.text('Кликабельный параметр'));
      await tester.pumpAndSettle();

      expect(tapped, isTrue);
    });
  });
}
