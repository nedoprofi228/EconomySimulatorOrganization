import 'effect.dart';

/// Элемент очереди отложенных эффектов (EVENTS.md §1.1, §1.2).
class ScheduledEffectItem {
  final String sourceEventId;
  final String sourceChoiceId;
  final int targetDayIndex;
  final Effect effect;
  final double? probability;
  final String? noteOnFailure;

  const ScheduledEffectItem({
    required this.sourceEventId,
    required this.sourceChoiceId,
    required this.targetDayIndex,
    required this.effect,
    this.probability,
    this.noteOnFailure,
  });

  Map<String, dynamic> toJson() => {
    'sourceEventId': sourceEventId,
    'sourceChoiceId': sourceChoiceId,
    'targetDayIndex': targetDayIndex,
    'effect': effect.toJson(),
    if (probability != null) 'probability': probability,
    if (noteOnFailure != null) 'noteOnFailure': noteOnFailure,
  };

  factory ScheduledEffectItem.fromJson(Map<String, dynamic> json) =>
      ScheduledEffectItem(
        sourceEventId: json['sourceEventId'] as String,
        sourceChoiceId: json['sourceChoiceId'] as String,
        targetDayIndex: json['targetDayIndex'] as int,
        effect: Effect.fromJson(json['effect'] as Map<String, dynamic>),
        probability: (json['probability'] as num?)?.toDouble(),
        noteOnFailure: json['noteOnFailure'] as String?,
      );
}

/// Запись в истории принятых решений по событиям (§1.3).
class EventHistoryEntry {
  final int dayIndex;
  final String dateString;
  final String eventId;
  final String choiceId;
  final bool? probabilisticSuccess;
  final String title;
  final String explanation;

  const EventHistoryEntry({
    required this.dayIndex,
    required this.dateString,
    required this.eventId,
    required this.choiceId,
    this.probabilisticSuccess,
    required this.title,
    required this.explanation,
  });

  Map<String, dynamic> toJson() => {
    'dayIndex': dayIndex,
    'dateString': dateString,
    'eventId': eventId,
    'choiceId': choiceId,
    if (probabilisticSuccess != null)
      'probabilisticSuccess': probabilisticSuccess,
    'title': title,
    'explanation': explanation,
  };

  factory EventHistoryEntry.fromJson(Map<String, dynamic> json) =>
      EventHistoryEntry(
        dayIndex: json['dayIndex'] as int,
        dateString: json['dateString'] as String,
        eventId: json['eventId'] as String,
        choiceId: json['choiceId'] as String,
        probabilisticSuccess: json['probabilisticSuccess'] as bool?,
        title: json['title'] as String,
        explanation: json['explanation'] as String,
      );
}
