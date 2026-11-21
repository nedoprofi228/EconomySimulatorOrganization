import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:economic_lab/app/theme/app_theme.dart';
import 'package:economic_lab/core/widgets/chip_tabs.dart';

void main() {
  Widget buildHarness({required Widget child}) {
    return MaterialApp(
      theme: AppTheme.lightTheme,
      home: Scaffold(body: Center(child: child)),
    );
  }

  group('ChipTabs Tests', () {
    final testItems = ['Все', 'Сырьё', 'Товары', 'Персонал'];

    testWidgets('renders all tab items', (tester) async {
      await tester.pumpWidget(
        buildHarness(
          child: ChipTabs(
            items: testItems,
            selectedIndex: 0,
            onSelected: (_) {},
          ),
        ),
      );

      for (final item in testItems) {
        expect(find.text(item), findsOneWidget);
      }
    });

    testWidgets('invokes onSelected when inactive chip is tapped', (
      tester,
    ) async {
      int? selectedIndex;

      await tester.pumpWidget(
        buildHarness(
          child: ChipTabs(
            items: testItems,
            selectedIndex: 0,
            onSelected: (idx) => selectedIndex = idx,
          ),
        ),
      );

      await tester.tap(find.text('Товары'));
      await tester.pumpAndSettle();

      expect(selectedIndex, equals(2));
    });

    testWidgets('supports custom labelBuilder', (tester) async {
      await tester.pumpWidget(
        buildHarness(
          child: ChipTabs(
            items: testItems,
            selectedIndex: 1,
            labelBuilder: (item) => 'Кат: $item',
            onSelected: (_) {},
          ),
        ),
      );

      expect(find.text('Кат: Сырьё'), findsOneWidget);
    });

    testWidgets('returns shrink when items is empty', (tester) async {
      await tester.pumpWidget(
        buildHarness(
          child: ChipTabs(
            items: const [],
            selectedIndex: 0,
            onSelected: (_) {},
          ),
        ),
      );

      expect(find.byType(SingleChildScrollView), findsNothing);
    });
  });
}
