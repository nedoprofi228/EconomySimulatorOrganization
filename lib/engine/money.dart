/// Monetary amount represented as integer kopecks.
///
/// Follows Republic of Belarus currency rules (Br, 1 Br = 100 kopecks).
/// Uses pure integer arithmetic wherever possible to eliminate floating-point drift.
extension type const Money(int kopecks) {
  /// Zero amount constant.
  static const Money zero = Money(0);

  /// Creates a [Money] instance from integer kopecks.
  factory Money.fromKopecks(int kopecks) => Money(kopecks);

  /// Creates a [Money] instance from a ruble amount [byn] with half-away-from-zero rounding.
  ///
  /// Examples:
  /// - `fromByn(2.675)` -> `Money(268)`
  /// - `fromByn(1.005)` -> `Money(101)`
  /// - `fromByn(-2.675)` -> `Money(-268)`
  factory Money.fromByn(num byn) {
    // Offset slight IEEE 754 representation errors (e.g. 1.005 * 100 == 100.49999999999999)
    // to ensure exact half-away-from-zero rounding.
    final epsilon = byn.isNegative ? -1e-9 : 1e-9;
    return Money(((byn + epsilon) * 100).round());
  }

  /// Parses a string representation of money (e.g. `'2.10'`, `'2,10'`, `'-15.50'`).
  ///
  /// Throws [FormatException] if the string is not a valid number or has more than 2 decimal places.
  factory Money.parse(String input) {
    final trimmed = input.trim();
    if (trimmed.isEmpty) {
      throw const FormatException('Empty string cannot be parsed as Money');
    }

    var isNeg = false;
    var rest = trimmed;
    if (rest.startsWith('-')) {
      isNeg = true;
      rest = rest.substring(1).trimLeft();
    } else if (rest.startsWith('+')) {
      rest = rest.substring(1).trimLeft();
    }

    if (rest.isEmpty) {
      throw FormatException('Invalid Money format: "$input"');
    }

    final parts = rest.split(RegExp(r'[.,]'));
    if (parts.length > 2) {
      throw FormatException('Multiple decimal separators in "$input"');
    }

    final wholeStr = parts[0];
    if (!RegExp(r'^\d+$').hasMatch(wholeStr)) {
      throw FormatException('Invalid integer part in "$input"');
    }
    final whole = int.parse(wholeStr);

    var fractionKopecks = 0;
    if (parts.length == 2) {
      final fracStr = parts[1];
      if (fracStr.length > 2) {
        throw FormatException('More than 2 decimal places in "$input"');
      }
      if (fracStr.isNotEmpty && !RegExp(r'^\d+$').hasMatch(fracStr)) {
        throw FormatException('Invalid fractional part in "$input"');
      }
      if (fracStr.length == 1) {
        fractionKopecks = int.parse(fracStr) * 10;
      } else if (fracStr.length == 2) {
        fractionKopecks = int.parse(fracStr);
      }
    }

    final total = whole * 100 + fractionKopecks;
    return Money(isNeg ? -total : total);
  }

  /// Parses a string representation of money or returns `null` if invalid.
  static Money? tryParse(String input) {
    try {
      return Money.parse(input);
    } catch (_) {
      return null;
    }
  }

  /// Deserializes [Money] from JSON with strict type validation.
  factory Money.fromJson(Object? json) {
    if (json is int) {
      return Money(json);
    }
    throw FormatException(
      'Expected integer kopecks for Money, got ${json.runtimeType}: $json',
    );
  }

  /// Converts this amount to rubles (BYN) as a double.
  ///
  /// Example: `Money(210).toByn()` -> `2.10`.
  double toByn() => kopecks / 100.0;

  /// Serializes [Money] to an integer number of kopecks.
  int toJson() => kopecks;

  /// Returns whether this monetary amount is strictly negative.
  bool get isNegative => kopecks < 0;

  /// Returns whether this monetary amount is zero.
  bool get isZero => kopecks == 0;

  /// Returns whether this monetary amount is strictly positive.
  bool get isPositive => kopecks > 0;

  /// Returns the absolute value of this amount.
  Money abs() => Money(kopecks.abs());

  /// Addition of two monetary amounts.
  Money operator +(Money other) => Money(kopecks + other.kopecks);

  /// Subtraction of two monetary amounts.
  Money operator -(Money other) => Money(kopecks - other.kopecks);

  /// Unary negation.
  Money operator -() => Money(-kopecks);

  /// Scalar integer multiplication.
  Money operator *(int factor) => Money(kopecks * factor);

  /// Compares this amount to [other].
  int compareTo(Money other) => kopecks.compareTo(other.kopecks);

  /// Relational comparison operators.
  bool operator <(Money other) => kopecks < other.kopecks;
  bool operator <=(Money other) => kopecks <= other.kopecks;
  bool operator >(Money other) => kopecks > other.kopecks;
  bool operator >=(Money other) => kopecks >= other.kopecks;

  /// Multiplies by a dimensionless [rate] (e.g. elasticity, seasonal factor) with half-away-from-zero rounding.
  Money multiplyRate(double rate) {
    return Money((kopecks * rate).round());
  }

  /// Calculates a percentage specified in basis points [bp] (1% = 100 bp, 10% = 1000 bp, 34.6% = 3460 bp).
  ///
  /// Uses pure integer arithmetic with half-away-from-zero symmetric rounding: `round(-x) == -round(x)`.
  Money percentBp(int bp) {
    final prod = kopecks * bp;
    if (prod >= 0) {
      return Money((prod + 5000) ~/ 10000);
    } else {
      return Money(-((-prod + 5000) ~/ 10000));
    }
  }

  /// Extracts VAT from a gross amount (including VAT) for rate [rateBp] in basis points.
  ///
  /// Formula: `gross * rateBp / (10000 + rateBp)` with symmetric half-away-from-zero rounding.
  Money vatFromGross(int rateBp) {
    if (rateBp <= 0 || kopecks == 0) return Money.zero;
    final d = 10000 + rateBp;
    final n = kopecks * rateBp;
    if (n >= 0) {
      return Money((2 * n + d) ~/ (2 * d));
    } else {
      final posN = -n;
      return Money(-((2 * posN + d) ~/ (2 * d)));
    }
  }

  /// Returns the net amount (excluding VAT) from a gross amount.
  ///
  /// Strictly guaranteed: `netFromGross(rate) + vatFromGross(rate) == this`.
  Money netFromGross(int rateBp) => this - vatFromGross(rateBp);

  /// Calculates VAT on top of a net amount (excluding VAT) for rate [rateBp] in basis points.
  Money vatOnNet(int rateBp) => percentBp(rateBp);

  /// Distributes this amount among [weights] using the largest remainder method (Hare-Niemeyer).
  ///
  /// Guarantees that the sum of allocated parts strictly equals the original amount.
  /// For ties in fractional remainders, earlier indices receive remainder kopecks first.
  List<Money> allocate(List<int> weights) {
    if (weights.isEmpty) {
      throw ArgumentError('Weights list cannot be empty');
    }
    var totalWeight = 0;
    for (final w in weights) {
      if (w < 0) {
        throw ArgumentError('Weights cannot be negative: $w');
      }
      totalWeight += w;
    }
    if (totalWeight <= 0) {
      throw ArgumentError('Total weight must be positive, got $totalWeight');
    }

    if (kopecks == 0) {
      return List<Money>.filled(weights.length, Money.zero);
    }

    final isNeg = kopecks < 0;
    final absKop = kopecks.abs();

    final quotients = List<int>.filled(weights.length, 0);
    final remainders = List<int>.filled(weights.length, 0);
    var allocatedSum = 0;

    for (var i = 0; i < weights.length; i++) {
      final product = absKop * weights[i];
      quotients[i] = product ~/ totalWeight;
      remainders[i] = product % totalWeight;
      allocatedSum += quotients[i];
    }

    final remainderToDistribute = absKop - allocatedSum;

    final indices = List<int>.generate(weights.length, (i) => i);
    indices.sort((a, b) {
      final cmp = remainders[b].compareTo(remainders[a]);
      if (cmp != 0) return cmp;
      return a.compareTo(b);
    });

    for (var i = 0; i < remainderToDistribute; i++) {
      quotients[indices[i]] += 1;
    }

    return quotients.map((q) => Money(isNeg ? -q : q)).toList(growable: false);
  }
}
