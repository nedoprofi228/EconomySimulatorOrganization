import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:economic_lab/app/theme/app_theme.dart';
import 'package:economic_lab/core/widgets/empty_state.dart';

void main() {
  Widget buildHarness({required Widget child}) {
    return MaterialApp(
      theme: AppTheme.lightTheme,
      home: Scaffold(body: Center(child: child)),
    );
  }

  group('EmptyState Tests', () {
    testWidgets('renders icon, title, and description', (tester) async {
      await tester.pumpWidget(
        buildHarness(
          child: const EmptyState(
            title: 'Нет активных заказов',
            description: 'Оформите заказ сырья у поставщика',
            icon: Icons.inbox_outlined,
          ),
        ),
      );

      expect(find.byIcon(Icons.inbox_outlined), findsOneWidget);
      expect(find.text('Нет активных заказов'), findsOneWidget);
      expect(find.text('Оформите заказ сырья у поставщика'), findsOneWidget);
    });

    testWidgets('renders action button and triggers onAction callback', (
      tester,
    ) async {
      var actionTriggered = false;

      await tester.pumpWidget(
        buildHarness(
          child: EmptyState(
            title: 'Пустой список',
            actionLabel: 'Создать заказ',
            onAction: () => actionTriggered = true,
          ),
        ),
      );

      expect(find.text('Создать заказ'), findsOneWidget);
      await tester.tap(find.text('Создать заказ'));
      await tester.pumpAndSettle();

      expect(actionTriggered, isTrue);
    });

    testWidgets('renders without action button cleanly', (tester) async {
      await tester.pumpWidget(
        buildHarness(
          child: const EmptyState(title: 'Ничего не найдено', compact: true),
        ),
      );

      expect(find.text('Ничего не найдено'), findsOneWidget);
      expect(find.byType(FilledButton), findsNothing);
    });
  });
}
