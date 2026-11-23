/// Вариант выбора в игровом событии (EVENTS.md).
class GameEventChoice {
  final String id;
  final String text;
  final String? description;
  final String? costHint;
  final String? risk;
  final String? explanation;
  final bool isEnabled;

  const GameEventChoice({
    required this.id,
    required this.text,
    this.description,
    this.costHint,
    this.risk,
    this.explanation,
    this.isEnabled = true,
  });

  /// Псевдоним для текста заголовка.
  String get title => text;

  Map<String, dynamic> toJson() => {
    'id': id,
    'text': text,
    if (description != null) 'description': description,
    if (costHint != null) 'costHint': costHint,
    if (risk != null) 'risk': risk,
    if (explanation != null) 'explanation': explanation,
    'isEnabled': isEnabled,
  };

  factory GameEventChoice.fromJson(Map<String, dynamic> json) {
    return GameEventChoice(
      id: json['id'] as String,
      text: json['text'] as String,
      description: json['description'] as String?,
      costHint: json['costHint'] as String?,
      risk: json['risk'] as String?,
      explanation: json['explanation'] as String?,
      isEnabled: json['isEnabled'] as bool? ?? true,
    );
  }
}

/// Игровое событие симулятора (EVENTS.md, ARCHITECTURE.md §5).
class GameEvent {
  final String id;
  final String title;
  final String description;
  final List<GameEventChoice> choices;
  final String? category;
  final String? lessonId;
  final String? severity;
  final Map<String, String>? keyFigures;
  final String? defaultChoiceId;
  final bool pauseRequired;

  const GameEvent({
    required this.id,
    required this.title,
    required this.description,
    this.choices = const [],
    this.category,
    this.lessonId,
    this.severity,
    this.keyFigures,
    this.defaultChoiceId,
    this.pauseRequired = true,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'description': description,
    'choices': choices.map((c) => c.toJson()).toList(),
    if (category != null) 'category': category,
    if (lessonId != null) 'lessonId': lessonId,
    if (severity != null) 'severity': severity,
    if (keyFigures != null) 'keyFigures': keyFigures,
    if (defaultChoiceId != null) 'defaultChoiceId': defaultChoiceId,
    'pauseRequired': pauseRequired,
  };

  factory GameEvent.fromJson(Map<String, dynamic> json) {
    return GameEvent(
      id: json['id'] as String,
      title: json['title'] as String,
      description: json['description'] as String,
      choices: (json['choices'] as List<dynamic>? ?? const [])
          .map((c) => GameEventChoice.fromJson(c as Map<String, dynamic>))
          .toList(),
      category: json['category'] as String?,
      lessonId: json['lessonId'] as String?,
      severity: json['severity'] as String?,
      keyFigures: (json['keyFigures'] as Map<String, dynamic>?)?.map(
        (k, v) => MapEntry(k, v.toString()),
      ),
      defaultChoiceId: json['defaultChoiceId'] as String?,
      pauseRequired: json['pauseRequired'] as bool? ?? true,
    );
  }
}
