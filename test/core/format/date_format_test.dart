import 'package:economic_lab/core/format/date_format.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('dateFormat', () {
    test('formatDate formats all 12 months in genitive case correctly', () {
      final expectedMonths = <String>[
        'января',
        'февраля',
        'марта',
        'апреля',
        'мая',
        'июня',
        'июля',
        'августа',
        'сентября',
        'октября',
        'ноября',
        'декабря',
      ];

      for (var month = 1; month <= 12; month++) {
        final date = DateTime(2026, month, 15);
        expect(
          formatDate(date),
          equals('15 ${expectedMonths[month - 1]} 2026'),
        );
      }
    });

    test('formatDate does not pad single-digit days with leading zero', () {
      expect(formatDate(DateTime(2026, 1, 1)), equals('1 января 2026'));
      expect(formatDate(DateTime(2026, 5, 9)), equals('9 мая 2026'));
      expect(formatDate(DateTime(2024, 2, 29)), equals('29 февраля 2024'));
    });

    test('formatDateShort formats date with abbreviated month and dot', () {
      expect(formatDateShort(DateTime(2026, 4, 15)), equals('15 апр.'));
      expect(formatDateShort(DateTime(2024, 2, 29)), equals('29 февр.'));
      expect(formatDateShort(DateTime(2026, 1, 1)), equals('1 янв.'));
      expect(formatDateShort(DateTime(2026, 5, 9)), equals('9 мая'));
      expect(formatDateShort(DateTime(2026, 12, 31)), equals('31 дек.'));

      // Alias
      expect(formatShortDate(DateTime(2026, 4, 15)), equals('15 апр.'));
    });

    test('formatDateTime formats date and 24h time with separator', () {
      expect(
        formatDateTime(DateTime(2026, 4, 15, 14, 30)),
        equals('15 апреля 2026 · 14:30'),
      );
      expect(
        formatDateTime(DateTime(2026, 1, 1, 0, 0)),
        equals('1 января 2026 · 00:00'),
      );
      expect(
        formatDateTime(DateTime(2026, 5, 9, 9, 5)),
        equals('9 мая 2026 · 09:05'),
      );
      expect(
        formatDateTime(DateTime(2026, 4, 15, 14, 30), separator: ', '),
        equals('15 апреля 2026, 14:30'),
      );
    });

    test('formatMonthYear formats capitalized month and year', () {
      final expectedNominative = <String>[
        'Январь',
        'Февраль',
        'Март',
        'Апрель',
        'Май',
        'Июнь',
        'Июль',
        'Август',
        'Сентябрь',
        'Октябрь',
        'Ноябрь',
        'Декабрь',
      ];

      for (var month = 1; month <= 12; month++) {
        final date = DateTime(2026, month, 1);
        expect(
          formatMonthYear(date),
          equals('${expectedNominative[month - 1]} 2026'),
        );
      }

      // Alias
      expect(formatMonth(DateTime(2026, 4, 15)), equals('Апрель 2026'));
    });
  });
}
