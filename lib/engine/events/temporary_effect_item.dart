import 'effect.dart';

/// Элемент очереди отслеживания временных эффектов для автоматического отката.
class TemporaryEffectItem {
  final int expiryDayIndex;
  final Effect revertEffect;

  const TemporaryEffectItem({
    required this.expiryDayIndex,
    required this.revertEffect,
  });

  Map<String, dynamic> toJson() => {
    'expiryDayIndex': expiryDayIndex,
    'revertEffect': revertEffect.toJson(),
  };

  factory TemporaryEffectItem.fromJson(Map<String, dynamic> json) =>
      TemporaryEffectItem(
        expiryDayIndex: json['expiryDayIndex'] as int,
        revertEffect: Effect.fromJson(
          json['revertEffect'] as Map<String, dynamic>,
        ),
      );
}
