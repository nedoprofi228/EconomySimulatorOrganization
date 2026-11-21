import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:economic_lab/app/theme/app_theme.dart';
import 'package:economic_lab/core/widgets/status_banner.dart';

void main() {
  Widget buildHarness({required Widget child}) {
    return MaterialApp(
      theme: AppTheme.lightTheme,
      home: Scaffold(body: Center(child: child)),
    );
  }

  group('StatusBanner Tests', () {
    testWidgets('renders info banner with message, title, and default icon', (
      tester,
    ) async {
      await tester.pumpWidget(
        buildHarness(
          child: const StatusBanner(
            type: StatusBannerType.info,
            title: 'Информация',
            message: 'Плановое обслуживание печи',
          ),
        ),
      );

      expect(find.text('Информация'), findsOneWidget);
      expect(find.text('Плановое обслуживание печи'), findsOneWidget);
      expect(find.byIcon(Icons.info_outline_rounded), findsOneWidget);
    });

    testWidgets('renders warning banner with warning icon', (tester) async {
      await tester.pumpWidget(
        buildHarness(
          child: const StatusBanner(
            type: StatusBannerType.warning,
            title: 'Предупреждение',
            message: 'Низкий остаток сырья',
          ),
        ),
      );

      expect(find.byIcon(Icons.warning_amber_rounded), findsOneWidget);
      expect(find.text('Низкий остаток сырья'), findsOneWidget);
    });

    testWidgets('renders danger banner with error icon', (tester) async {
      await tester.pumpWidget(
        buildHarness(
          child: const StatusBanner(
            type: StatusBannerType.danger,
            title: 'Кризис',
            message: 'Кассовый разрыв',
          ),
        ),
      );

      expect(find.byIcon(Icons.error_outline_rounded), findsOneWidget);
      expect(find.text('Кассовый разрыв'), findsOneWidget);
    });

    testWidgets('renders success banner with check icon', (tester) async {
      await tester.pumpWidget(
        buildHarness(
          child: const StatusBanner(
            type: StatusBannerType.success,
            title: 'Успех',
            message: 'Заказ оформлен',
          ),
        ),
      );

      expect(find.byIcon(Icons.check_circle_outline_rounded), findsOneWidget);
      expect(find.text('Заказ оформлен'), findsOneWidget);
    });

    testWidgets('renders action button and triggers onAction callback', (
      tester,
    ) async {
      var actionTriggered = false;

      await tester.pumpWidget(
        buildHarness(
          child: StatusBanner(
            message: 'Требуется заказ сырья',
            actionLabel: 'Заказать сейчас >',
            onAction: () => actionTriggered = true,
          ),
        ),
      );

      expect(find.text('Заказать сейчас >'), findsOneWidget);
      await tester.tap(find.text('Заказать сейчас >'));
      await tester.pumpAndSettle();

      expect(actionTriggered, isTrue);
    });

    testWidgets('renders close button and triggers onClose callback', (
      tester,
    ) async {
      var closed = false;

      await tester.pumpWidget(
        buildHarness(
          child: StatusBanner(
            message: 'Закрываемый баннер',
            onClose: () => closed = true,
          ),
        ),
      );

      final closeButton = find.byIcon(Icons.close_rounded);
      expect(closeButton, findsOneWidget);

      await tester.tap(closeButton);
      await tester.pumpAndSettle();

      expect(closed, isTrue);
    });
  });
}
