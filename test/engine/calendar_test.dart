import 'package:flutter_test/flutter_test.dart';
import 'package:economic_lab/engine/calendar.dart';

void main() {
  group('SimDate - Basic construction and properties', () {
    test('creates SimDate with year, month, day', () {
      const d = SimDate(2026, 1, 1);
      expect(d.year, 2026);
      expect(d.month, 1);
      expect(d.day, 1);
      expect(d.quarter, 1);
      expect(d.dayOfWeek, 4); // 2026-01-01 was Thursday (4)
    });

    test('daysInMonth and leap year handling', () {
      expect(const SimDate(2026, 1, 1).daysInMonth, 31);
      expect(const SimDate(2026, 2, 1).daysInMonth, 28);
      expect(const SimDate(2026, 4, 1).daysInMonth, 30);

      // Leap years
      expect(const SimDate(2024, 2, 1).daysInMonth, 29);
      expect(const SimDate(2028, 2, 1).daysInMonth, 29);
      expect(const SimDate(2000, 2, 1).daysInMonth, 29);
      expect(const SimDate(1900, 2, 1).daysInMonth, 28);
    });

    test('isLastDayOfMonth correctly identifies month ends', () {
      expect(const SimDate(2026, 1, 30).isLastDayOfMonth, isFalse);
      expect(const SimDate(2026, 1, 31).isLastDayOfMonth, isTrue);
      expect(const SimDate(2026, 2, 28).isLastDayOfMonth, isTrue);
      expect(const SimDate(2028, 2, 28).isLastDayOfMonth, isFalse);
      expect(const SimDate(2028, 2, 29).isLastDayOfMonth, isTrue);
      expect(const SimDate(2026, 4, 30).isLastDayOfMonth, isTrue);
    });

    test('quarter calculation', () {
      expect(const SimDate(2026, 1, 15).quarter, 1);
      expect(const SimDate(2026, 3, 31).quarter, 1);
      expect(const SimDate(2026, 4, 1).quarter, 2);
      expect(const SimDate(2026, 6, 30).quarter, 2);
      expect(const SimDate(2026, 7, 1).quarter, 3);
      expect(const SimDate(2026, 9, 30).quarter, 3);
      expect(const SimDate(2026, 10, 1).quarter, 4);
      expect(const SimDate(2026, 12, 31).quarter, 4);
    });
  });

  group('SimDate - Arithmetic and Day Index', () {
    test('addDays across months and year boundaries', () {
      const d1 = SimDate(2026, 1, 30);
      expect(d1.addDays(1), const SimDate(2026, 1, 31));
      expect(d1.addDays(2), const SimDate(2026, 2, 1));
      expect(d1.addDays(32), const SimDate(2026, 3, 3));

      const yearEnd = SimDate(2026, 12, 31);
      expect(yearEnd.addDays(1), const SimDate(2027, 1, 1));
      expect(yearEnd.addDays(-1), const SimDate(2026, 12, 30));

      const leapFeb = SimDate(2028, 2, 28);
      expect(leapFeb.addDays(1), const SimDate(2028, 2, 29));
      expect(leapFeb.addDays(2), const SimDate(2028, 3, 1));
    });

    test('dayIndex from start date (default 2026-01-01)', () {
      const start = SimDate(2026, 1, 1);
      expect(start.dayIndex, 0);

      expect(const SimDate(2026, 1, 2).dayIndex, 1);
      expect(const SimDate(2026, 1, 31).dayIndex, 30);
      expect(const SimDate(2026, 2, 1).dayIndex, 31);
      expect(
        const SimDate(2027, 1, 1).dayIndex,
        365,
      ); // 2026 is non-leap (365 days)
    });

    test('fromDayIndex round-trips with dayIndex', () {
      for (var i = 0; i <= 800; i += 17) {
        final d = SimDate.fromDayIndex(i);
        expect(d.dayIndex, i);
      }
    });

    test('comparisons and equality', () {
      const d1 = SimDate(2026, 1, 1);
      const d2 = SimDate(2026, 1, 2);
      const d3 = SimDate(2026, 2, 1);
      const d4 = SimDate(2027, 1, 1);

      expect(d1 < d2, isTrue);
      expect(d2 < d3, isTrue);
      expect(d3 < d4, isTrue);
      expect(d1.compareTo(d1), 0);
      expect(d2 > d1, isTrue);
      expect(d1 <= const SimDate(2026, 1, 1), isTrue);
      expect(d1 == const SimDate(2026, 1, 1), isTrue);
    });
  });

  group('SimDate - Holidays and Pre-holidays of Republic of Belarus', () {
    test(
      'Radunitsa calculation for 2026 is April 21 and for 2027 is May 11',
      () {
        expect(SimDate.radunitsa(2026), const SimDate(2026, 4, 21));
        expect(SimDate.radunitsa(2027), const SimDate(2027, 5, 11));
      },
    );

    test('identifies all 10 state holidays of Republic of Belarus', () {
      expect(const SimDate(2026, 1, 1).isHoliday, isTrue); // New Year
      expect(const SimDate(2026, 1, 2).isHoliday, isTrue); // New Year
      expect(const SimDate(2026, 1, 7).isHoliday, isTrue); // Orthodox Christmas
      expect(const SimDate(2026, 3, 8).isHoliday, isTrue); // Women's Day
      expect(const SimDate(2026, 4, 21).isHoliday, isTrue); // Radunitsa 2026
      expect(const SimDate(2026, 5, 1).isHoliday, isTrue); // Labor Day
      expect(const SimDate(2026, 5, 9).isHoliday, isTrue); // Victory Day
      expect(const SimDate(2026, 7, 3).isHoliday, isTrue); // Independence Day
      expect(
        const SimDate(2026, 11, 7).isHoliday,
        isTrue,
      ); // October Revolution Day
      expect(
        const SimDate(2026, 12, 25).isHoliday,
        isTrue,
      ); // Catholic Christmas

      // Normal days are not holidays
      expect(const SimDate(2026, 1, 3).isHoliday, isFalse);
      expect(const SimDate(2026, 4, 20).isHoliday, isFalse);
      expect(const SimDate(2026, 6, 15).isHoliday, isFalse);
    });

    test(
      'identifies pre-holiday demand bump dates according to ECONOMIC_MODEL §7',
      () {
        // 31.12, 6.01, 7.03, Радуница (и накануне Радуницы), 30.04, 8.05, 2.07, 6.11, 24.12
        expect(const SimDate(2026, 12, 31).isPreHoliday, isTrue);
        expect(const SimDate(2026, 1, 6).isPreHoliday, isTrue);
        expect(const SimDate(2026, 3, 7).isPreHoliday, isTrue);
        expect(
          const SimDate(2026, 4, 20).isPreHoliday,
          isTrue,
        ); // Day before Radunitsa
        expect(
          const SimDate(2026, 4, 21).isPreHoliday,
          isTrue,
        ); // Radunitsa itself per §7 list
        expect(const SimDate(2026, 4, 30).isPreHoliday, isTrue);
        expect(const SimDate(2026, 5, 8).isPreHoliday, isTrue);
        expect(const SimDate(2026, 7, 2).isPreHoliday, isTrue);
        expect(const SimDate(2026, 11, 6).isPreHoliday, isTrue);
        expect(const SimDate(2026, 12, 24).isPreHoliday, isTrue);

        // Ordinary day
        expect(const SimDate(2026, 5, 15).isPreHoliday, isFalse);
      },
    );
  });

  group('SimDate - Serialization', () {
    test('toJson and fromJson work with string format YYYY-MM-DD', () {
      const d = SimDate(2026, 4, 21);
      final json = d.toJson();
      expect(json, '2026-04-21');
      expect(SimDate.fromJson(json), d);
    });

    test('parse and tryParse', () {
      expect(SimDate.parse('2026-04-21'), const SimDate(2026, 4, 21));
      expect(SimDate.tryParse('invalid'), isNull);
    });
  });
}
