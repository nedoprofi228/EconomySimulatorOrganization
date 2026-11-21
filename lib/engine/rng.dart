/// Deterministic pseudo-random number generator based on PCG32 (Permuted Congruential Generator).
///
/// Implemented using 32-bit integer arithmetic chunks to ensure identical, bit-for-bit
/// reproducible sequences in both Dart VM and Web (JavaScript 53-bit integers).
/// Complies with `AGENTS.md §5` (no `dart:math.Random`, pure Dart).
class Rng {
  /// Internal 64-bit state represented as two 32-bit unsigned integers.
  int _stateHi;
  int _stateLo;

  /// Internal 64-bit sequence increment represented as two 32-bit unsigned integers.
  final int _incHi;
  final int _incLo;

  /// PCG-XSH-RR multiplier constant: 6364136223846793005 (0x5851F42D 4C957F2D).
  static const int _multHi = 0x5851F42D;
  static const int _multLo = 0x4C957F2D;

  Rng._(this._stateHi, this._stateLo, this._incHi, this._incLo);

  /// Creates a deterministic [Rng] instance for a given [seed], [day] and [stream] name.
  ///
  /// Uses a 64-bit hash combining [seed], [day], and [stream] so that different streams
  /// (e.g. `'demand'`, `'events'`, `'breakdowns'`, `'staff'`) produce independent streams
  /// on each day without cross-stream phase interference.
  factory Rng.forDay(int seed, int day, String stream) {
    // 64-bit FNV-1a hash over seed, day, and stream characters.
    var hHi = 0xCBF29CE4;
    var hLo = 0x84222325;

    void mixByte(int byte) {
      hLo ^= (byte & 0xFF);
      // Multiply (hHi, hLo) by FNV prime 0x00000100 000001B3
      // Simplified since high prime is small (0x100) and low is 0x1B3:
      final p0 = (hLo & 0xFFFF) * 0x01B3;
      final p1 = (hLo >> 16) * 0x01B3;
      final mid = (p0 >> 16) + p1;
      final newLo = ((p0 & 0xFFFF) | ((mid & 0xFFFF) << 16)) & 0xFFFFFFFF;
      final carry = (mid >> 16) + (hLo << 8);
      final newHi = (carry + hHi * 0x01B3) & 0xFFFFFFFF;
      hLo = newLo;
      hHi = newHi;
    }

    // Mix seed (4 bytes)
    var s = seed;
    for (var i = 0; i < 4; i++) {
      mixByte(s & 0xFF);
      s >>= 8;
    }

    // Mix day (4 bytes)
    var d = day;
    for (var i = 0; i < 4; i++) {
      mixByte(d & 0xFF);
      d >>= 8;
    }

    // Mix stream string bytes
    for (var i = 0; i < stream.length; i++) {
      mixByte(stream.codeUnitAt(i));
    }

    // SplitMix64-style diffusion step:
    hHi = (hHi ^ (hLo >> 14)) & 0xFFFFFFFF;
    hLo = (hLo ^ (hHi >> 15)) & 0xFFFFFFFF;
    final seedLo = hLo;
    final seedHi = hHi;

    // Stream increment: must be odd
    final incLo = (hHi << 1 | 1) & 0xFFFFFFFF;
    final incHi = ((hLo << 1) | (hHi >> 31)) & 0xFFFFFFFF;

    final rng = Rng._(0, 0, incHi, incLo);
    rng._step();
    // Add initial state
    final sumLo = (rng._stateLo + seedLo) & 0xFFFFFFFF;
    final carry = (rng._stateLo + seedLo) > 0xFFFFFFFF ? 1 : 0;
    rng._stateLo = sumLo;
    rng._stateHi = (rng._stateHi + seedHi + carry) & 0xFFFFFFFF;
    rng._step();

    return rng;
  }

  /// Advances the PCG state by one step: `state = state * multiplier + inc`.
  void _step() {
    // 64-bit multiplication: (A_hi * 2^32 + A_lo) * (M_hi * 2^32 + M_lo) mod 2^64
    final a0 = _stateLo & 0xFFFF;
    final a1 = _stateLo >> 16;
    final m0 = _multLo & 0xFFFF;
    final m1 = _multLo >> 16;

    final p0 = a0 * m0;
    final p1 = a0 * m1;
    final p2 = a1 * m0;
    final p3 = a1 * m1;

    final mid = (p0 >> 16) + p1 + p2;
    final prodLo = ((p0 & 0xFFFF) | ((mid & 0xFFFF) << 16)) & 0xFFFFFFFF;
    final carryToHi = p3 + (mid >> 16);
    final prodHi =
        (carryToHi + _stateHi * _multLo + _stateLo * _multHi) & 0xFFFFFFFF;

    // Add inc:
    final newLo = (prodLo + _incLo) & 0xFFFFFFFF;
    final carry = (prodLo + _incLo) > 0xFFFFFFFF ? 1 : 0;
    final newHi = (prodHi + _incHi + carry) & 0xFFFFFFFF;

    _stateLo = newLo;
    _stateHi = newHi;
  }

  /// Generates a 32-bit pseudo-random unsigned integer.
  int _nextUint32() {
    final oldHi = _stateHi;
    final oldLo = _stateLo;

    _step();

    // xsh-rr: xorshifted = ((state >> 18) ^ state) >> 27
    final shiftedHi = oldHi >> 18;
    final shiftedLo = ((oldHi << 14) | (oldLo >> 18)) & 0xFFFFFFFF;

    final xorHi = (oldHi ^ shiftedHi) & 0xFFFFFFFF;
    final xorLo = (oldLo ^ shiftedLo) & 0xFFFFFFFF;

    final xorshifted = ((xorHi << 5) | (xorLo >> 27)) & 0xFFFFFFFF;
    final rot = (oldHi >> 27) & 31;

    if (rot == 0) {
      return xorshifted;
    }
    return ((xorshifted >> rot) | ((xorshifted << (32 - rot)) & 0xFFFFFFFF)) &
        0xFFFFFFFF;
  }

  /// Returns a uniformly distributed double value in `[0.0, 1.0)`.
  double nextDouble() {
    return _nextUint32() / 4294967296.0;
  }

  /// Returns a pseudo-random integer in `[0, max)`.
  ///
  /// Uses rejection sampling to eliminate modulo bias.
  int nextInt(int max) {
    if (max <= 0) {
      throw ArgumentError('max must be positive, got $max');
    }
    if (max == 1) return 0;

    // Rejection sampling threshold: (2^32 - (2^32 % max)) % 2^32
    final threshold = (4294967296 - (4294967296 % max)) % 4294967296;

    while (true) {
      final raw = _nextUint32();
      if (raw < threshold) {
        return raw % max;
      }
    }
  }

  /// Returns a uniformly distributed double value in `[a, b)`.
  double uniform(double a, double b) {
    return a + (b - a) * nextDouble();
  }

  /// Returns `true` with probability [p] (between `0.0` and `1.0`).
  bool chance(double p) {
    if (p <= 0.0) return false;
    if (p >= 1.0) return true;
    return nextDouble() < p;
  }
}
