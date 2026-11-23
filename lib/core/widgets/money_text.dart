import 'package:flutter/material.dart';
import '../../app/theme/app_colors.dart';
import '../../engine/money.dart';
import '../format/money_format.dart';

/// A specialized text widget for rendering monetary amounts formatted according
/// to Belarusian ruble conventions via [formatMoney].
///
/// Complies with `AGENTS.md §5` (integers in kopecks only, no double arithmetic
/// on money).
class MoneyText extends StatelessWidget {
  /// Creates a MoneyText from integer kopecks.
  const MoneyText(
    this.amountInKopecks, {
    this.showKopecks = true,
    this.kopecks,
    this.showSign = false,
    this.symbol,
    this.style,
    this.color,
    this.colorize = false,
    this.prefix,
    this.overflow = TextOverflow.ellipsis,
    this.textAlign,
    super.key,
  });

  /// Convenience constructor taking [Money].
  MoneyText.fromMoney(
    Money money, {
    Key? key,
    bool showKopecks = true,
    bool? kopecks,
    bool showSign = false,
    String? symbol,
    TextStyle? style,
    Color? color,
    bool colorize = false,
    String? prefix,
    TextOverflow overflow = TextOverflow.ellipsis,
    TextAlign? textAlign,
  }) : this(
         money.kopecks,
         key: key,
         showKopecks: showKopecks,
         kopecks: kopecks,
         showSign: showSign,
         symbol: symbol,
         style: style,
         color: color,
         colorize: colorize,
         prefix: prefix,
         overflow: overflow,
         textAlign: textAlign,
       );

  /// Convenience constructor taking rubles (e.g. 2.50) converted to kopecks.
  MoneyText.rubles(
    num rubles, {
    Key? key,
    bool showKopecks = true,
    bool? kopecks,
    bool showSign = false,
    String symbol = 'Br',
    TextStyle? style,
    Color? color,
    bool colorize = false,
    String? prefix,
    TextOverflow overflow = TextOverflow.ellipsis,
    TextAlign? textAlign,
  }) : this(
         (rubles * 100).round(),
         key: key,
         showKopecks: showKopecks,
         kopecks: kopecks,
         showSign: showSign,
         symbol: symbol,
         style: style,
         color: color,
         colorize: colorize,
         prefix: prefix,
         overflow: overflow,
         textAlign: textAlign,
       );

  /// Monetary amount in integer kopecks.
  final int amountInKopecks;

  /// Whether to display kopecks (defaults to true; false rounds to whole rubles).
  final bool showKopecks;

  /// Alias for [showKopecks] for formatMoney compatibility.
  final bool? kopecks;

  /// Whether to prepend a plus sign for positive numbers («+250,00 Br»).
  final bool showSign;

  /// Currency symbol (defaults to formatMoney's defaultCurrencySymbol).
  final String? symbol;

  /// Text style for typography.
  final TextStyle? style;

  /// Direct color override for the text.
  final Color? color;

  /// Automatically colorizes positive values green ([AppColors.primaryDark])
  /// and negative values red ([AppColors.danger]).
  final bool colorize;

  /// Optional prefix string prepended to the formatted value (e.g. «от »).
  final String? prefix;

  /// How visual overflow should be handled.
  final TextOverflow overflow;

  /// How the text should be aligned horizontally.
  final TextAlign? textAlign;

  Color? get _effectiveColor {
    if (color != null) {
      return color;
    }
    if (colorize) {
      if (amountInKopecks > 0) {
        return AppColors.primaryDark;
      }
      if (amountInKopecks < 0) {
        return AppColors.danger;
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    var formatted = formatMoney(
      amountInKopecks,
      showKopecks: showKopecks,
      kopecks: kopecks,
      symbol: symbol,
    );

    if (showSign && amountInKopecks > 0) {
      formatted = '+$formatted';
    }

    if (prefix != null) {
      formatted = '$prefix$formatted';
    }

    final ambientStyle = DefaultTextStyle.of(context).style;
    final baseStyle = style ?? ambientStyle;
    final effectiveStyle = baseStyle.copyWith(color: _effectiveColor);

    return Text(
      formatted,
      style: effectiveStyle,
      overflow: overflow,
      textAlign: textAlign,
    );
  }
}
