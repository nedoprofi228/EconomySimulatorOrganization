/// Вариант выбора в игровом событии (EVENTS.md).
class GameEventChoice {
  final String id;
  final String text;
  final String? description;

  const GameEventChoice({
    required this.id,
    required this.text,
    this.description,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'text': text,
    if (description != null) 'description': description,
  };

  factory GameEventChoice.fromJson(Map<String, dynamic> json) {
    return GameEventChoice(
      id: json['id'] as String,
      text: json['text'] as String,
      description: json['description'] as String?,
    );
  }
}

/// Игровое событие симулятора (EVENTS.md, ARCHITECTURE.md §5).
class GameEvent {
  final String id;
  final String title;
  final String description;
  final List<GameEventChoice> choices;

  const GameEvent({
    required this.id,
    required this.title,
    required this.description,
    this.choices = const [],
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'description': description,
    'choices': choices.map((c) => c.toJson()).toList(),
  };

  factory GameEvent.fromJson(Map<String, dynamic> json) {
    return GameEvent(
      id: json['id'] as String,
      title: json['title'] as String,
      description: json['description'] as String,
      choices: (json['choices'] as List<dynamic>? ?? const [])
          .map((c) => GameEventChoice.fromJson(c as Map<String, dynamic>))
          .toList(),
    );
  }
}
