import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:economic_lab/app/theme/app_theme.dart';
import 'package:economic_lab/core/widgets/page_header.dart';

void main() {
  Widget buildHarness({required Widget child}) {
    return MaterialApp(
      theme: AppTheme.lightTheme,
      home: Scaffold(
        appBar: child is PreferredSizeWidget ? child : null,
        body: child is! PreferredSizeWidget
            ? Center(child: child)
            : const SizedBox(),
      ),
    );
  }

  group('PageHeader Tests', () {
    testWidgets('renders title and subtitle correctly', (tester) async {
      await tester.pumpWidget(
        buildHarness(
          child: const PageHeader(
            title: 'Панель предприятия',
            subtitle: 'Пекарня «Успех» · 15 апреля 2026',
          ),
        ),
      );

      expect(find.text('Панель предприятия'), findsOneWidget);
      expect(find.text('Пекарня «Успех» · 15 апреля 2026'), findsOneWidget);
    });

    testWidgets('renders back button and triggers custom onBackPressed', (
      tester,
    ) async {
      var backPressed = false;

      await tester.pumpWidget(
        buildHarness(
          child: PageHeader(
            title: 'Управление ценами',
            onBackPressed: () => backPressed = true,
          ),
        ),
      );

      final backButton = find.byTooltip('Назад');
      expect(backButton, findsOneWidget);

      await tester.tap(backButton);
      await tester.pumpAndSettle();

      expect(backPressed, isTrue);
    });

    testWidgets('hides back button when showBackButton is false', (
      tester,
    ) async {
      await tester.pumpWidget(
        buildHarness(
          child: const PageHeader(
            title: 'Главный экран',
            showBackButton: false,
          ),
        ),
      );

      expect(find.byTooltip('Назад'), findsNothing);
    });

    testWidgets('renders trailing and action widgets', (tester) async {
      await tester.pumpWidget(
        buildHarness(
          child: const PageHeader(
            title: 'Шапка с действиями',
            trailing: Icon(Icons.share, key: Key('trailing_share')),
            actions: [Icon(Icons.search, key: Key('action_search'))],
          ),
        ),
      );

      expect(find.byKey(const Key('trailing_share')), findsOneWidget);
      expect(find.byKey(const Key('action_search')), findsOneWidget);
    });

    testWidgets('provides correct preferredSize', (tester) async {
      const header = PageHeader(title: 'Заголовок');
      expect(header.preferredSize.height, equals(68.0));
    });
  });
}
