/// Результат вычисления формулы: значение либо причина неопределённости.
///
/// В экономических расчётах деление на ноль, отрицательный знаменатель
/// или невыполнение граничных условий (например, P <= v) не должны
/// приводить к исключению или возврату нуля. Вместо этого возвращается
/// [FormulaUndefined] с понятным описанием причины.
sealed class FormulaResult<T> {
  const FormulaResult();

  /// Успешный результат с вычисленным значением.
  const factory FormulaResult.value(T value) = FormulaValue<T>;

  /// Неопределённый результат с описанием экономической причины.
  const factory FormulaResult.undefined(String reason) = FormulaUndefined<T>;

  /// Определён ли результат.
  bool get isDefined;

  /// Не определён ли результат.
  bool get isUndefined;

  /// Возвращает значение, если результат определён, иначе null.
  T? get valueOrNull;

  /// Возвращает значение, если результат определён, иначе бросает [StateError].
  T get valueOrThrow;

  /// Преобразует значение функцией [transform], если результат определён.
  FormulaResult<R> map<R>(R Function(T value) transform);
}

/// Успешное значение формулы.
final class FormulaValue<T> extends FormulaResult<T> {
  final T value;

  const FormulaValue(this.value);

  @override
  bool get isDefined => true;

  @override
  bool get isUndefined => false;

  @override
  T? get valueOrNull => value;

  @override
  T get valueOrThrow => value;

  @override
  FormulaResult<R> map<R>(R Function(T value) transform) =>
      FormulaValue<R>(transform(value));

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FormulaValue<T> &&
          runtimeType == other.runtimeType &&
          value == other.value;

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() => 'FormulaValue($value)';
}

/// Неопределённый результат формулы с указанием причины.
final class FormulaUndefined<T> extends FormulaResult<T> {
  final String reason;

  const FormulaUndefined(this.reason);

  @override
  bool get isDefined => false;

  @override
  bool get isUndefined => true;

  @override
  T? get valueOrNull => null;

  @override
  T get valueOrThrow =>
      throw StateError('Formula result is undefined: $reason');

  @override
  FormulaResult<R> map<R>(R Function(T value) transform) =>
      FormulaUndefined<R>(reason);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FormulaUndefined<T> &&
          runtimeType == other.runtimeType &&
          reason == other.reason;

  @override
  int get hashCode => reason.hashCode;

  @override
  String toString() => 'FormulaUndefined($reason)';
}
