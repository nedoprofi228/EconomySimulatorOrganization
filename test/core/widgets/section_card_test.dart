import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:economic_lab/app/theme/app_theme.dart';
import 'package:economic_lab/core/widgets/section_card.dart';

void main() {
  Widget buildHarness({required Widget child}) {
    return MaterialApp(
      theme: AppTheme.lightTheme,
      home: Scaffold(body: Center(child: child)),
    );
  }

  group('SectionCard Tests', () {
    testWidgets('renders title and child widget', (tester) async {
      await tester.pumpWidget(
        buildHarness(
          child: const SectionCard(
            title: 'Параметры выпечки',
            child: Text('Содержимое секции'),
          ),
        ),
      );

      expect(find.text('Параметры выпечки'), findsOneWidget);
      expect(find.text('Содержимое секции'), findsOneWidget);
    });

    testWidgets('renders subtitle, leading, and trailing widgets', (
      tester,
    ) async {
      var actionTapped = false;

      await tester.pumpWidget(
        buildHarness(
          child: SectionCard(
            title: 'Заголовок секции',
            subtitle: 'Подзаголовок с деталями',
            leading: const Icon(Icons.star, key: Key('leading_icon')),
            trailing: TextButton(
              onPressed: () => actionTapped = true,
              child: const Text('Действие'),
            ),
            child: const Text('Тело'),
          ),
        ),
      );

      expect(find.text('Заголовок секции'), findsOneWidget);
      expect(find.text('Подзаголовок с деталями'), findsOneWidget);
      expect(find.byKey(const Key('leading_icon')), findsOneWidget);
      expect(find.text('Действие'), findsOneWidget);

      await tester.tap(find.text('Действие'));
      await tester.pumpAndSettle();
      expect(actionTapped, isTrue);
    });

    testWidgets('renders divider when divider is true', (tester) async {
      await tester.pumpWidget(
        buildHarness(
          child: const SectionCard(
            title: 'Секция с линией',
            divider: true,
            child: Text('Тело'),
          ),
        ),
      );

      expect(find.byType(Divider), findsOneWidget);
    });

    testWidgets('renders caption when provided', (tester) async {
      await tester.pumpWidget(
        buildHarness(
          child: const SectionCard(
            title: 'Секция с дисклеймером',
            caption: 'Оценка модели, не гарантия',
            child: Text('Тело'),
          ),
        ),
      );

      expect(find.text('Оценка модели, не гарантия'), findsOneWidget);
    });
  });
}
