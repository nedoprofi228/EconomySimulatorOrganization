import 'package:economic_lab/engine/formulas/result.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('FormulaResult', () {
    test('FormulaValue correctly represents defined value', () {
      const result = FormulaResult<int>.value(42);

      expect(result.isDefined, isTrue);
      expect(result.isUndefined, isFalse);
      expect(result.valueOrNull, equals(42));
      expect(result.valueOrThrow, equals(42));
      expect(result.toString(), equals('FormulaValue(42)'));
      expect(result, equals(const FormulaValue<int>(42)));
      expect(result.hashCode, equals(const FormulaValue<int>(42).hashCode));
    });

    test('FormulaUndefined correctly represents undefined with reason', () {
      const result = FormulaResult<int>.undefined('Division by zero');

      expect(result.isDefined, isFalse);
      expect(result.isUndefined, isTrue);
      expect(result.valueOrNull, isNull);
      expect(
        () => result.valueOrThrow,
        throwsA(
          isA<StateError>().having(
            (e) => e.message,
            'message',
            contains('Division by zero'),
          ),
        ),
      );
      expect(result.toString(), equals('FormulaUndefined(Division by zero)'));
      expect(result, equals(const FormulaUndefined<int>('Division by zero')));
      expect(
        result.hashCode,
        equals(const FormulaUndefined<int>('Division by zero').hashCode),
      );
    });

    test('map transforms value if defined', () {
      const defined = FormulaResult<int>.value(10);
      final mapped = defined.map((val) => 'Number: $val');

      expect(mapped.isDefined, isTrue);
      expect(mapped.valueOrNull, equals('Number: 10'));
    });

    test('map preserves undefined reason', () {
      const undefined = FormulaResult<int>.undefined('Error reason');
      final mapped = undefined.map((val) => 'Number: $val');

      expect(mapped.isUndefined, isTrue);
      expect(
        (mapped as FormulaUndefined<String>).reason,
        equals('Error reason'),
      );
    });

    test('pattern matching with sealed class works exhaustively', () {
      const FormulaResult<double> res1 = FormulaResult.value(3.14);
      final val1 = switch (res1) {
        FormulaValue(:final value) => value,
        FormulaUndefined() => 0.0,
      };
      expect(val1, equals(3.14));

      const FormulaResult<double> res2 = FormulaResult.undefined('no data');
      final val2 = switch (res2) {
        FormulaValue(:final value) => value,
        FormulaUndefined(:final reason) => reason == 'no data' ? -1.0 : 0.0,
      };
      expect(val2, equals(-1.0));
    });
  });
}
