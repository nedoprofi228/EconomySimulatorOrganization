import '../calendar.dart';

/// Базовый класс управленческих решений (ARCHITECTURE.md §3, §5).
sealed class Decision {
  /// Календарная дата принятия решения.
  final SimDate date;

  const Decision({required this.date});

  Map<String, dynamic> toJson();

  /// Десериализует решение по полю `type`.
  static Decision fromJson(Map<String, dynamic> json) {
    final type = json['type'] as String?;
    switch (type) {
      case 'ChangeSetting':
        return ChangeSetting.fromJson(json);
      default:
        throw ArgumentError('Unknown decision type: $type');
    }
  }
}

/// Решение об изменении настройки модели во время игры (ECONOMIC_MODEL.md §10).
///
/// Записывается с датой принятия решения и вступает в силу со следующего календарного дня.
class ChangeSetting extends Decision {
  /// Точечный путь к параметру (например: 'time.dayDurationSeconds', 'tax.isVatEnabled', 'tax.incomeTaxRateBp').
  final String path;

  /// Новое значение параметра.
  final dynamic value;

  const ChangeSetting({
    required super.date,
    required this.path,
    required this.value,
  });

  @override
  Map<String, dynamic> toJson() => {
    'type': 'ChangeSetting',
    'date': date.toJson(),
    'path': path,
    'value': value,
  };

  factory ChangeSetting.fromJson(Map<String, dynamic> json) => ChangeSetting(
    date: SimDate.fromJson(json['date']),
    path: json['path'] as String,
    value: json['value'],
  );

  @override
  String toString() => 'ChangeSetting(date: $date, path: $path, value: $value)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ChangeSetting &&
          runtimeType == other.runtimeType &&
          date == other.date &&
          path == other.path &&
          value == other.value;

  @override
  int get hashCode => Object.hash(date, path, value);
}
