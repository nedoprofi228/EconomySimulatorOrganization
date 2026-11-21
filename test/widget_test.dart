import 'package:economic_lab/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('App renders empty screen with title', (tester) async {
    await tester.pumpWidget(const EconomicLabApp());

    expect(find.text('Экономическая лаборатория'), findsWidgets);
  });
}
