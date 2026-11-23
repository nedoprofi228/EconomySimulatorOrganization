import '../../engine/money.dart';

/// Дефолтный символ валюты приложения.
/// Может быть изменён при загрузке или смене настроек валюты (Br / BYN / руб.).
String defaultCurrencySymbol = 'Br';

/// Formats monetary amount in [amount] (either [Money] or [int] in kopecks) to Russian locale notation.
///
/// Example: `1 250 000,00 Br`
///
/// Parameters:
/// - [amount]: Amount as [Money] or [int] kopecks.
/// - [showKopecks]: Whether to display fractional kopecks. Defaults to `true`.
///   When `false`, rounds half-up to the nearest whole ruble.
/// - [kopecks]: Alias parameter for [showKopecks] to support both naming styles.
/// - [symbol]: Currency symbol appended to the string. Defaults to [defaultCurrencySymbol].
///   If empty, no currency symbol or trailing separator is added.
String formatMoney(
  dynamic amount, {
  bool showKopecks = true,
  bool? kopecks,
  String? symbol,
}) {
  final activeSymbol = symbol ?? defaultCurrencySymbol;
  final int amountInKopecks;
  if (amount is int) {
    amountInKopecks = amount;
  } else if (amount is Money) {
    amountInKopecks = amount.kopecks;
  } else {
    throw ArgumentError.value(
      amount,
      'amount',
      'Expected Money or int kopecks, got ${amount.runtimeType}',
    );
  }

  final displayKopecks = kopecks ?? showKopecks;
  final isNegative = amountInKopecks < 0;
  final absKopecks = amountInKopecks.abs();

  if (!displayKopecks) {
    var wholeRubles = absKopecks ~/ 100;
    final remainder = absKopecks % 100;
    if (remainder >= 50) {
      wholeRubles += 1;
    }
    final formattedNumber = _formatThousands(wholeRubles);
    // Prevent negative zero: '-0 Br'
    final sign = (isNegative && wholeRubles > 0) ? '-' : '';
    if (activeSymbol.isEmpty) {
      return '$sign$formattedNumber';
    }
    return '$sign$formattedNumber\u00A0$activeSymbol';
  }

  final wholeRubles = absKopecks ~/ 100;
  final kopecksPart = (absKopecks % 100).toString().padLeft(2, '0');
  final formattedRubles = _formatThousands(wholeRubles);
  final sign = isNegative ? '-' : '';
  final formattedNumber = '$sign$formattedRubles,$kopecksPart';

  if (activeSymbol.isEmpty) {
    return formattedNumber;
  }
  return '$formattedNumber\u00A0$activeSymbol';
}

/// Formats integer digits with non-breaking spaces `\u00A0` every 3 digits from right.
String _formatThousands(int value) {
  final s = value.toString();
  if (s.length <= 3) return s;

  final buffer = StringBuffer();
  final offset = s.length % 3;
  if (offset > 0) {
    buffer.write(s.substring(0, offset));
  }
  for (var i = offset; i < s.length; i += 3) {
    if (buffer.isNotEmpty) {
      buffer.write('\u00A0');
    }
    buffer.write(s.substring(i, i + 3));
  }
  return buffer.toString();
}
