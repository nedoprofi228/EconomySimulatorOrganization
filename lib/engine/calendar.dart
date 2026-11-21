/// Virtual calendar date representation and Republic of Belarus state holiday rules.
///
/// Complies with `AGENTS.md §5` (pure Dart, virtual calendar, deterministic).
class SimDate implements Comparable<SimDate> {
  /// Year (e.g. 2026).
  final int year;

  /// Month (1..12).
  final int month;

  /// Day of month (1..31).
  final int day;

  /// Default simulation start date (1 January 2026).
  static const SimDate defaultStart = SimDate(2026, 1, 1);

  /// Creates a validated immutable [SimDate].
  const SimDate(this.year, this.month, this.day)
    : assert(month >= 1 && month <= 12, 'Month must be between 1 and 12'),
      assert(day >= 1 && day <= 31, 'Day must be between 1 and 31');

  /// Creates a [SimDate] from [dayIndex] relative to [startDate] (defaults to 2026-01-01).
  factory SimDate.fromDayIndex(
    int dayIndex, {
    SimDate startDate = defaultStart,
  }) {
    return _fromRataDie(startDate._rataDie + dayIndex);
  }

  /// Parses an ISO-8601 date string `'YYYY-MM-DD'` or `'YYYY/MM/DD'`.
  factory SimDate.parse(String input) {
    final trimmed = input.trim();
    final parts = trimmed.split(RegExp(r'[-/]'));
    if (parts.length != 3) {
      throw FormatException('Invalid SimDate format: "$input"');
    }
    final y = int.parse(parts[0]);
    final m = int.parse(parts[1]);
    final d = int.parse(parts[2]);
    return SimDate(y, m, d);
  }

  /// Tries to parse a string into [SimDate] or returns `null` if invalid.
  static SimDate? tryParse(String input) {
    try {
      return SimDate.parse(input);
    } catch (_) {
      return null;
    }
  }

  /// Deserializes [SimDate] from JSON.
  factory SimDate.fromJson(Object? json) {
    if (json is String) {
      return SimDate.parse(json);
    }
    if (json is Map<String, dynamic>) {
      return SimDate(
        json['year'] as int,
        json['month'] as int,
        json['day'] as int,
      );
    }
    throw FormatException(
      'Expected String or Map for SimDate, got ${json.runtimeType}: $json',
    );
  }

  /// Serializes [SimDate] to ISO string `'YYYY-MM-DD'`.
  String toJson() => toString();

  /// Whether [year] is a leap year in the Gregorian calendar.
  static bool isLeapYear(int year) {
    return ((year % 4 == 0) && (year % 100 != 0)) || (year % 400 == 0);
  }

  /// Number of days in [month] of [year].
  static int _daysInMonth(int year, int month) {
    switch (month) {
      case 1:
      case 3:
      case 5:
      case 7:
      case 8:
      case 10:
      case 12:
        return 31;
      case 4:
      case 6:
      case 9:
      case 11:
        return 30;
      case 2:
        return isLeapYear(year) ? 29 : 28;
      default:
        throw ArgumentError('Invalid month: $month');
    }
  }

  /// Number of days in the current month.
  int get daysInMonth => _daysInMonth(year, month);

  /// Whether this date is the last day of its month.
  bool get isLastDayOfMonth => day == daysInMonth;

  /// Calendar quarter (1..4).
  int get quarter => ((month - 1) ~/ 3) + 1;

  /// Day of week according to ISO-8601: 1 = Monday ... 7 = Sunday.
  int get dayOfWeek {
    var y = year;
    if (month < 3) y -= 1;
    // Tomohiko Sakamoto's algorithm
    const t = [0, 3, 2, 5, 0, 3, 5, 1, 4, 6, 2, 4];
    final w = (y + y ~/ 4 - y ~/ 100 + y ~/ 400 + t[month - 1] + day) % 7;
    return w == 0 ? 7 : w;
  }

  /// Serial day number (Rata Die) from an arbitrary epoch.
  int get _rataDie {
    var y = year;
    var m = month;
    if (m <= 2) {
      y -= 1;
      m += 12;
    }
    final era = y ~/ 400;
    final yoe = y - era * 400;
    final doy = (153 * (m + 1)) ~/ 5 + day - 123;
    final doe = yoe * 365 + yoe ~/ 4 - yoe ~/ 100 + doy;
    return era * 146097 + doe;
  }

  /// Reconstructs a [SimDate] from a Rata Die day number.
  static SimDate _fromRataDie(int rd) {
    final era = (rd >= 0 ? rd : rd - 146096) ~/ 146097;
    final doe = rd - era * 146097;
    final yoe = (doe - doe ~/ 1460 + doe ~/ 36524 - doe ~/ 146096) ~/ 365;
    var y = yoe + era * 400;
    final doy = doe - (365 * yoe + yoe ~/ 4 - yoe ~/ 100);
    final mp = (5 * doy + 2) ~/ 153;
    final d = doy - (153 * mp + 2) ~/ 5 + 1;
    final m = mp + (mp < 10 ? 3 : -9);
    if (m <= 2) y += 1;
    return SimDate(y, m, d);
  }

  /// Number of days elapsed since [startDate] (default 2026-01-01).
  int get dayIndex => _rataDie - defaultStart._rataDie;

  /// Returns a new [SimDate] offset by [days].
  SimDate addDays(int days) {
    if (days == 0) return this;
    return _fromRataDie(_rataDie + days);
  }

  /// Computes the date of Radunitsa (9th day after Orthodox Easter) for [year].
  ///
  /// Uses the Meeus algorithm for Julian Orthodox Easter converted to the Gregorian calendar (+13 days).
  static SimDate radunitsa(int year) {
    final a = year % 19;
    final b = year % 4;
    final c = year % 7;
    final d = (19 * a + 15) % 30;
    final e = (2 * b + 4 * c + 6 * d + 6) % 7;
    final f = d + e;

    final julianMonth = (f <= 9) ? 3 : 4;
    final julianDay = (f <= 9) ? (22 + f) : (f - 9);

    // Julian Easter + 13 days (Gregorian conversion) + 9 days (Radunitsa) = +22 days
    return SimDate(year, julianMonth, julianDay).addDays(22);
  }

  /// Whether this date is one of the 10 official state holidays of the Republic of Belarus.
  bool get isHoliday {
    // 1 & 2 January: New Year
    if (month == 1 && (day == 1 || day == 2)) return true;
    // 7 January: Orthodox Christmas
    if (month == 1 && day == 7) return true;
    // 8 March: Women's Day
    if (month == 3 && day == 8) return true;
    // 1 May: Labor Day
    if (month == 5 && day == 1) return true;
    // 9 May: Victory Day
    if (month == 5 && day == 9) return true;
    // 3 July: Independence Day
    if (month == 7 && day == 3) return true;
    // 7 November: October Revolution Day
    if (month == 11 && day == 7) return true;
    // 25 December: Catholic Christmas
    if (month == 12 && day == 25) return true;
    // Radunitsa (movable)
    if (this == radunitsa(year)) return true;

    return false;
  }

  /// Whether this date is an eve of a holiday with x1.2 demand coefficient
  /// according to `ECONOMIC_MODEL.md §7`.
  ///
  /// Dates: 31.12, 6.01, 7.03, Radunitsa (and eve of Radunitsa), 30.04, 8.05, 2.07, 6.11, 24.12.
  bool get isPreHoliday {
    if (month == 12 && day == 31) return true;
    if (month == 1 && day == 6) return true;
    if (month == 3 && day == 7) return true;
    if (month == 4 && day == 30) return true;
    if (month == 5 && day == 8) return true;
    if (month == 7 && day == 2) return true;
    if (month == 11 && day == 6) return true;
    if (month == 12 && day == 24) return true;

    final rad = radunitsa(year);
    // Listed in §7 explicitly as "Радуница" plus day before Radunitsa
    if (this == rad || this == rad.addDays(-1)) return true;

    return false;
  }

  @override
  int compareTo(SimDate other) {
    if (year != other.year) return year.compareTo(other.year);
    if (month != other.month) return month.compareTo(other.month);
    return day.compareTo(other.day);
  }

  bool operator <(SimDate other) => compareTo(other) < 0;
  bool operator <=(SimDate other) => compareTo(other) <= 0;
  bool operator >(SimDate other) => compareTo(other) > 0;
  bool operator >=(SimDate other) => compareTo(other) >= 0;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is SimDate &&
        other.year == year &&
        other.month == month &&
        other.day == day;
  }

  @override
  int get hashCode => Object.hash(year, month, day);

  @override
  String toString() {
    final m = month.toString().padLeft(2, '0');
    final d = day.toString().padLeft(2, '0');
    return '$year-$m-$d';
  }
}
