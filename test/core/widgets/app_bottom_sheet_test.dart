import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:economic_lab/app/theme/app_theme.dart';
import 'package:economic_lab/core/widgets/app_bottom_sheet.dart';

void main() {
  Widget buildTriggerHarness({
    required Future<void> Function(BuildContext context) onTrigger,
  }) {
    return MaterialApp(
      theme: AppTheme.lightTheme,
      home: Scaffold(
        body: Builder(
          builder: (context) => ElevatedButton(
            key: const Key('trigger_sheet_btn'),
            onPressed: () => onTrigger(context),
            child: const Text('Open Sheet'),
          ),
        ),
      ),
    );
  }

  group('AppBottomSheet Tests', () {
    testWidgets(
      'opens modal bottom sheet and displays title, subtitle, and body',
      (tester) async {
        await tester.pumpWidget(
          buildTriggerHarness(
            onTrigger: (context) async {
              await AppBottomSheet.show<void>(
                context: context,
                title: 'Нанять сотрудника',
                subtitle: 'Пекарня «Успех»',
                child: const Text('Форма найма сотрудника'),
              );
            },
          ),
        );

        await tester.tap(find.byKey(const Key('trigger_sheet_btn')));
        await tester.pumpAndSettle();

        expect(find.byType(AppBottomSheet), findsOneWidget);
        expect(find.text('Нанять сотрудника'), findsOneWidget);
        expect(find.text('Пекарня «Успех»'), findsOneWidget);
        expect(find.text('Форма найма сотрудника'), findsOneWidget);
      },
    );

    testWidgets('triggers onPrimaryAction when primary button is tapped', (
      tester,
    ) async {
      var confirmed = false;

      await tester.pumpWidget(
        buildTriggerHarness(
          onTrigger: (context) async {
            await AppBottomSheet.show<void>(
              context: context,
              title: 'Действие',
              primaryActionLabel: 'Подтвердить',
              onPrimaryAction: () {
                confirmed = true;
                Navigator.of(context).pop();
              },
              child: const Text('Контент'),
            );
          },
        ),
      );

      await tester.tap(find.byKey(const Key('trigger_sheet_btn')));
      await tester.pumpAndSettle();

      expect(find.text('Подтвердить'), findsOneWidget);
      await tester.tap(find.text('Подтвердить'));
      await tester.pumpAndSettle();

      expect(confirmed, isTrue);
      expect(find.byType(AppBottomSheet), findsNothing);
    });

    testWidgets('closes bottom sheet on secondary action button tap', (
      tester,
    ) async {
      await tester.pumpWidget(
        buildTriggerHarness(
          onTrigger: (context) async {
            await AppBottomSheet.show<void>(
              context: context,
              title: 'Отменяемое окно',
              child: const Text('Контент'),
            );
          },
        ),
      );

      await tester.tap(find.byKey(const Key('trigger_sheet_btn')));
      await tester.pumpAndSettle();

      expect(find.text('Отмена'), findsOneWidget);
      await tester.tap(find.text('Отмена'));
      await tester.pumpAndSettle();

      expect(find.byType(AppBottomSheet), findsNothing);
    });

    testWidgets('renders close button and closes on tap', (tester) async {
      await tester.pumpWidget(
        buildTriggerHarness(
          onTrigger: (context) async {
            await AppBottomSheet.show<void>(
              context: context,
              title: 'Окно с крестиком',
              showCloseButton: true,
              child: const Text('Контент'),
            );
          },
        ),
      );

      await tester.tap(find.byKey(const Key('trigger_sheet_btn')));
      await tester.pumpAndSettle();

      final closeButton = find.byIcon(Icons.close_rounded);
      expect(closeButton, findsOneWidget);

      await tester.tap(closeButton);
      await tester.pumpAndSettle();

      expect(find.byType(AppBottomSheet), findsNothing);
    });

    testWidgets(
      'displays loading indicator when isPrimaryActionLoading is true',
      (tester) async {
        await tester.pumpWidget(
          buildTriggerHarness(
            onTrigger: (context) async {
              await AppBottomSheet.show<void>(
                context: context,
                title: 'Загрузка',
                primaryActionLabel: 'Сохранить',
                isPrimaryActionLoading: true,
                child: const Text('Контент'),
              );
            },
          ),
        );

        await tester.tap(find.byKey(const Key('trigger_sheet_btn')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        expect(find.byType(CircularProgressIndicator), findsOneWidget);
      },
    );
  });
}
