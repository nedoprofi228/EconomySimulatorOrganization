import 'package:economic_lab/core/layout/breakpoints.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('isDesktopLayout returns false below 960 and true at/above 960', (
    tester,
  ) async {
    late bool result;

    Widget buildHarness(Size size) {
      return MediaQuery(
        data: MediaQueryData(size: size),
        child: Builder(
          builder: (context) {
            result = isDesktopLayout(context);
            return const SizedBox.shrink();
          },
        ),
      );
    }

    expect(kDesktopBreakpoint, 960.0);

    await tester.pumpWidget(buildHarness(const Size(800, 600)));
    expect(result, isFalse);

    await tester.pumpWidget(buildHarness(const Size(959.9, 720)));
    expect(result, isFalse);

    await tester.pumpWidget(buildHarness(const Size(960, 720)));
    expect(result, isTrue);

    await tester.pumpWidget(buildHarness(const Size(1440, 900)));
    expect(result, isTrue);
  });
}
