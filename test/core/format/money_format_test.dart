import 'package:economic_lab/core/format/money_format.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('formatMoney', () {
    test('formats zero with and without kopecks and custom symbols', () {
      expect(formatMoney(0), equals('0,00\u00A0Br'));
      expect(formatMoney(0, showKopecks: false), equals('0\u00A0Br'));
      expect(formatMoney(0, symbol: ''), equals('0,00'));
      expect(formatMoney(0, showKopecks: false, symbol: ''), equals('0'));
      expect(formatMoney(0, symbol: 'BYN'), equals('0,00\u00A0BYN'));
    });

    test('formats small amounts and padding', () {
      expect(formatMoney(1), equals('0,01\u00A0Br'));
      expect(formatMoney(9), equals('0,09\u00A0Br'));
      expect(formatMoney(10), equals('0,10\u00A0Br'));
      expect(formatMoney(50), equals('0,50\u00A0Br'));
      expect(formatMoney(99), equals('0,99\u00A0Br'));
    });

    test('rounds small amounts when showKopecks is false', () {
      expect(formatMoney(49, showKopecks: false), equals('0\u00A0Br'));
      expect(formatMoney(50, showKopecks: false), equals('1\u00A0Br'));
      expect(formatMoney(99, showKopecks: false), equals('1\u00A0Br'));
    });

    test('formats negative values and prevents negative zero', () {
      expect(formatMoney(-125), equals('-1,25\u00A0Br'));
      expect(formatMoney(-125, showKopecks: false), equals('-1\u00A0Br'));
      expect(formatMoney(-150, showKopecks: false), equals('-2\u00A0Br'));
      // Prevent -0 Br
      expect(formatMoney(-40, showKopecks: false), equals('0\u00A0Br'));
      expect(formatMoney(-40, showKopecks: false, symbol: ''), equals('0'));
      expect(formatMoney(-100000), equals('-1\u00A0000,00\u00A0Br'));
      expect(
        formatMoney(-100000, showKopecks: false),
        equals('-1\u00A0000\u00A0Br'),
      );
    });

    test('formats 999 boundary values', () {
      expect(formatMoney(999), equals('9,99\u00A0Br'));
      expect(formatMoney(999, showKopecks: false), equals('10\u00A0Br'));
      expect(formatMoney(99900), equals('999,00\u00A0Br'));
      expect(formatMoney(99900, showKopecks: false), equals('999\u00A0Br'));
    });

    test('formats 1 000 boundary values with non-breaking space', () {
      expect(formatMoney(100000), equals('1\u00A0000,00\u00A0Br'));
      expect(
        formatMoney(100000, showKopecks: false),
        equals('1\u00A0000\u00A0Br'),
      );
    });

    test('formats 1 250 000,5 with half-up rounding', () {
      // 1 250 000 rubles and 50 kopecks = 125 000 050 kopecks
      expect(
        formatMoney(125000050, showKopecks: true),
        equals('1\u00A0250\u00A0000,50\u00A0Br'),
      );
      expect(
        formatMoney(125000050, showKopecks: false),
        equals('1\u00A0250\u00A0001\u00A0Br'),
      );
      // 49 kopecks rounds down
      expect(
        formatMoney(125000049, showKopecks: false),
        equals('1\u00A0250\u00A0000\u00A0Br'),
      );
      // Negative rounding
      expect(
        formatMoney(-125000050, showKopecks: false),
        equals('-1\u00A0250\u00A0001\u00A0Br'),
      );
    });

    test('supports custom currency symbols and empty symbol', () {
      expect(formatMoney(50000, symbol: 'BYN'), equals('500,00\u00A0BYN'));
      expect(formatMoney(50000, symbol: 'руб.'), equals('500,00\u00A0руб.'));
      expect(formatMoney(50000, symbol: ''), equals('500,00'));
    });

    test('supports kopecks alias parameter', () {
      expect(formatMoney(100, kopecks: true), equals('1,00\u00A0Br'));
      expect(formatMoney(100, kopecks: false), equals('1\u00A0Br'));
      expect(formatMoney(150, kopecks: false), equals('2\u00A0Br'));
    });

    test('formats large multi-million amounts', () {
      expect(
        formatMoney(1000000000),
        equals('10\u00A0000\u00A0000,00\u00A0Br'),
      );
      expect(
        formatMoney(1000000000, showKopecks: false),
        equals('10\u00A0000\u00A0000\u00A0Br'),
      );
    });
  });
}
