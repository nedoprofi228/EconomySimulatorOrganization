import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:economic_lab/app/theme/app_theme.dart';
import 'package:economic_lab/core/widgets/stepper_field.dart';

void main() {
  Widget buildHarness({required Widget child}) {
    return MaterialApp(
      theme: AppTheme.lightTheme,
      home: Scaffold(body: Center(child: child)),
    );
  }

  group('StepperField Tests', () {
    testWidgets('renders label, formatted value, and unit', (tester) async {
      await tester.pumpWidget(
        buildHarness(
          child: StepperField(
            label: 'Цена батона',
            value: 2.50,
            step: 0.10,
            unit: 'Br',
            onChanged: (_) {},
          ),
        ),
      );

      expect(find.text('Цена батона'), findsOneWidget);
      expect(find.text('2,50\u00A0Br'), findsOneWidget);
      expect(find.byIcon(Icons.remove_rounded), findsOneWidget);
      expect(find.byIcon(Icons.add_rounded), findsOneWidget);
    });

    testWidgets('increments value on plus button tap', (tester) async {
      num? updatedVal;

      await tester.pumpWidget(
        buildHarness(
          child: StepperField(
            value: 2.50,
            step: 0.10,
            min: 1.00,
            max: 5.00,
            onChanged: (val) => updatedVal = val,
          ),
        ),
      );

      await tester.tap(find.byIcon(Icons.add_rounded));
      await tester.pumpAndSettle();

      expect(updatedVal, equals(2.60));
    });

    testWidgets('decrements value on minus button tap', (tester) async {
      num? updatedVal;

      await tester.pumpWidget(
        buildHarness(
          child: StepperField(
            value: 2.50,
            step: 0.10,
            min: 1.00,
            max: 5.00,
            onChanged: (val) => updatedVal = val,
          ),
        ),
      );

      await tester.tap(find.byIcon(Icons.remove_rounded));
      await tester.pumpAndSettle();

      expect(updatedVal, equals(2.40));
    });

    testWidgets('disables minus button when value <= min', (tester) async {
      num? updatedVal;

      await tester.pumpWidget(
        buildHarness(
          child: StepperField(
            value: 1.00,
            step: 0.10,
            min: 1.00,
            max: 5.00,
            onChanged: (val) => updatedVal = val,
          ),
        ),
      );

      await tester.tap(find.byIcon(Icons.remove_rounded));
      await tester.pumpAndSettle();

      expect(updatedVal, isNull);
    });

    testWidgets('disables plus button when value >= max', (tester) async {
      num? updatedVal;

      await tester.pumpWidget(
        buildHarness(
          child: StepperField(
            value: 5.00,
            step: 0.10,
            min: 1.00,
            max: 5.00,
            onChanged: (val) => updatedVal = val,
          ),
        ),
      );

      await tester.tap(find.byIcon(Icons.add_rounded));
      await tester.pumpAndSettle();

      expect(updatedVal, isNull);
    });

    testWidgets('supports integer values and custom formatter', (tester) async {
      await tester.pumpWidget(
        buildHarness(
          child: StepperField(
            value: 4,
            step: 1,
            formatter: (v) => '$v мастера',
            onChanged: (_) {},
          ),
        ),
      );

      expect(find.text('4 мастера'), findsOneWidget);
    });
  });
}
