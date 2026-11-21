import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:economic_lab/app/theme/app_theme.dart';
import 'package:economic_lab/core/widgets/segmented_tabs.dart';

void main() {
  Widget buildHarness({required Widget child}) {
    return MaterialApp(
      theme: AppTheme.lightTheme,
      home: Scaffold(body: Center(child: child)),
    );
  }

  group('SegmentedTabs Tests', () {
    final segments = ['ОПиУ', 'ДДС', 'Баланс'];

    testWidgets('renders all segment options', (tester) async {
      await tester.pumpWidget(
        buildHarness(
          child: SegmentedTabs(
            items: segments,
            selectedIndex: 0,
            onSelected: (_) {},
          ),
        ),
      );

      for (final segment in segments) {
        expect(find.text(segment), findsOneWidget);
      }
    });

    testWidgets('triggers onSelected when an inactive segment is tapped', (
      tester,
    ) async {
      int? selectedIndex;

      await tester.pumpWidget(
        buildHarness(
          child: SegmentedTabs(
            items: segments,
            selectedIndex: 0,
            onSelected: (idx) => selectedIndex = idx,
          ),
        ),
      );

      await tester.tap(find.text('ДДС'));
      await tester.pumpAndSettle();

      expect(selectedIndex, equals(1));
    });

    testWidgets('renders properly with expanded false', (tester) async {
      await tester.pumpWidget(
        buildHarness(
          child: SegmentedTabs(
            items: segments,
            selectedIndex: 2,
            expanded: false,
            onSelected: (_) {},
          ),
        ),
      );

      expect(find.text('Баланс'), findsOneWidget);
      expect(find.byType(Expanded), findsNothing);
    });

    testWidgets('returns shrink when items is empty', (tester) async {
      await tester.pumpWidget(
        buildHarness(
          child: SegmentedTabs(
            items: const [],
            selectedIndex: 0,
            onSelected: (_) {},
          ),
        ),
      );

      expect(find.text('ОПиУ'), findsNothing);
    });
  });
}
