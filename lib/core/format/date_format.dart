import '../../engine/calendar.dart';

// Russian date formatting functions using pure Dart lookups.

/// Formats a [SimDate] into full Russian string: `«15 апреля 2026»`.
String formatSimDate(SimDate date) =>
    formatDate(DateTime(date.year, date.month, date.day));

/// Formats a [SimDate] into month and year: `«Апрель 2026»`.
String formatSimMonthYear(SimDate date) =>
    formatMonthYear(DateTime(date.year, date.month, date.day));

/// Formats a month number (1..12) in genitive case: `«апреля»`.
String formatMonthGenitive(int month) => _genitiveMonths[month - 1];

/// Formats a [SimDate] into short Russian string: `«15 апр.»`.
String formatSimDateShort(SimDate date) =>
    formatDateShort(DateTime(date.year, date.month, date.day));

/// Formats a date into full Russian string: `«15 апреля 2026»`.
String formatDate(DateTime date) {
  final day = date.day;
  final month = _genitiveMonths[date.month - 1];
  final year = date.year;
  return '$day $month $year';
}

/// Formats a date into short Russian string: `«15 апр.»`.
String formatDateShort(DateTime date) {
  final day = date.day;
  final month = _shortMonths[date.month - 1];
  return '$day $month';
}

/// Formats a date and 24h time: `«15 апреля 2026 · 14:30»`.
String formatDateTime(DateTime date, {String separator = ' · '}) {
  final datePart = formatDate(date);
  final hour = date.hour.toString().padLeft(2, '0');
  final minute = date.minute.toString().padLeft(2, '0');
  return '$datePart$separator$hour:$minute';
}

/// Formats capitalized nominative month and year: `«Апрель 2026»`.
String formatMonthYear(DateTime date) {
  final month = _nominativeCapitalizedMonths[date.month - 1];
  final year = date.year;
  return '$month $year';
}

/// Alias for [formatDateShort].
String formatShortDate(DateTime date) => formatDateShort(date);

/// Alias for [formatMonthYear].
String formatMonth(DateTime date) => formatMonthYear(date);

const List<String> _genitiveMonths = <String>[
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

const List<String> _nominativeCapitalizedMonths = <String>[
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

/// Formats a [SimDate] into short Russian weekday (`Пн`..`Вс`).
String formatSimWeekdayShort(SimDate date) {
  final dt = DateTime(date.year, date.month, date.day);
  return _shortWeekdays[dt.weekday - 1];
}

/// Formats a [SimDate] with weekday: `«15 апреля 2026 · Ср»`.
String formatSimDateWithWeekday(SimDate date) =>
    '${formatSimDate(date)} · ${formatSimWeekdayShort(date)}';

const List<String> _shortWeekdays = <String>[
  'Пн',
  'Вт',
  'Ср',
  'Чт',
  'Пт',
  'Сб',
  'Вс',
];

const List<String> _shortMonths = <String>[
  'янв.',
  'февр.',
  'мар.',
  'апр.',
  'мая',
  'июн.',
  'июл.',
  'авг.',
  'сент.',
  'окт.',
  'нояб.',
  'дек.',
];
