import '../model/enterprise.dart';
import 'effect.dart';

/// Категория игрового события (EVENTS.md §1.2).
enum EventCategory {
  supply,
  demand,
  equipment,
  staff,
  finance,
  tariff,
  calendar,
}

/// Тип генерации события (случайное или по триггеру состояния).
enum EventKind { random, trigger }

/// Уровень важности события и приоритет в очереди (§1.1).
enum EventSeverity {
  critical, // Наивысший приоритет (поломка оборудования, крах, кассовый разрыв)
  warning, // Предупреждение (подорожание сырья, уход сотрудника, конкурент)
  opportunity, // Возможность (крупный заказ, праздничный спрос)
  info, // Информационное сообщение
}

extension EventSeverityPriority on EventSeverity {
  /// Ранг приоритета в очереди (чем меньше число, тем выше приоритет).
  int get priorityRank => switch (this) {
    EventSeverity.critical => 0,
    EventSeverity.warning => 1,
    EventSeverity.opportunity => 2,
    EventSeverity.info => 3,
  };
}

/// Уровень риска варианта решения.
enum RiskLevel { low, medium, high }

/// Описание риска для варианта решения на экране события.
class RiskInfo {
  final RiskLevel level;
  final String description;

  const RiskInfo({required this.level, required this.description});

  Map<String, dynamic> toJson() => {
    'level': level.name,
    'description': description,
  };

  factory RiskInfo.fromJson(Map<String, dynamic> json) => RiskInfo(
    level: RiskLevel.values.byName(json['level'] as String),
    description: json['description'] as String,
  );
}

/// Показатель блока «Важные цифры» на экране события (§1.2).
class KeyFigure {
  final String label;
  final String Function(Enterprise enterprise) computeValue;

  const KeyFigure({required this.label, required this.computeValue});
}

/// Отложенный эффект варианта решения (EVENTS.md §1.2).
class ScheduledEffect {
  /// Число дней задержки до применения эффекта.
  final int delayDays;

  /// Эффект, который будет применён.
  final Effect effect;

  /// Вероятность срабатывания (0.0..1.0), null если гарантированно (100%).
  final double? probability;

  /// Пояснение в случае, если вероятность не сработала.
  final String? noteOnFailure;

  const ScheduledEffect({
    required this.delayDays,
    required this.effect,
    this.probability,
    this.noteOnFailure,
  });

  Map<String, dynamic> toJson() => {
    'delayDays': delayDays,
    'effect': effect.toJson(),
    if (probability != null) 'probability': probability,
    if (noteOnFailure != null) 'noteOnFailure': noteOnFailure,
  };

  factory ScheduledEffect.fromJson(Map<String, dynamic> json) =>
      ScheduledEffect(
        delayDays: json['delayDays'] as int,
        effect: Effect.fromJson(json['effect'] as Map<String, dynamic>),
        probability: (json['probability'] as num?)?.toDouble(),
        noteOnFailure: json['noteOnFailure'] as String?,
      );
}

/// Динамический модификатор вероятности случайного события (§1.1, §1.2).
class EventProbabilityModifierDefinition {
  final String id;
  final double deltaP;
  final bool Function(Enterprise enterprise) condition;

  const EventProbabilityModifierDefinition({
    required this.id,
    required this.deltaP,
    required this.condition,
  });
}

/// Вариант решения в игровом событии (§1.2).
class EventChoice {
  final String id;
  final String title;
  final String description;
  final String? costHint;
  final List<Effect> effects;
  final List<ScheduledEffect> scheduled;
  final RiskInfo risk;
  final String explanation;

  /// Вероятность успешного исхода (0.0..1.0), null если исход детерминирован.
  final double? probability;

  /// Альтернативные эффекты при неудачном вероятностном исходе.
  final List<Effect>? fallbackEffects;

  /// Доступен ли данный вариант выбора при текущем состоянии предприятия.
  final bool Function(Enterprise enterprise)? isAvailable;

  const EventChoice({
    required this.id,
    required this.title,
    required this.description,
    this.costHint,
    this.effects = const [],
    this.scheduled = const [],
    required this.risk,
    required this.explanation,
    this.probability,
    this.fallbackEffects,
    this.isAvailable,
  });
}

/// Полное определение экономического события симулятора (EVENTS.md §1.2).
class EventDefinition {
  final String id;
  final EventCategory category;
  final String title;
  final String? lessonId;
  final EventKind kind;
  final EventSeverity severity;
  final int minDay;
  final double pBase;
  final List<EventProbabilityModifierDefinition> modifiers;
  final bool Function(Enterprise enterprise) condition;
  final int cooldown;
  final bool pauseRequired;
  final String descriptionTemplate;
  final List<KeyFigure> keyFigures;
  final List<EventChoice> choices;
  final String defaultChoiceId;
  final String Function(Enterprise enterprise)? descriptionBuilder;
  final bool Function(Enterprise enterprise, int dayIndex, int seed)?
  triggerCheck;

  const EventDefinition({
    required this.id,
    required this.category,
    required this.title,
    this.lessonId,
    required this.kind,
    required this.severity,
    this.minDay = 0,
    this.pBase = 0.0,
    this.modifiers = const [],
    required this.condition,
    this.cooldown = 0,
    this.pauseRequired = true,
    required this.descriptionTemplate,
    this.keyFigures = const [],
    required this.choices,
    required this.defaultChoiceId,
    this.descriptionBuilder,
    this.triggerCheck,
  });

  /// Формирует итоговый текст описания с подстановкой значений из состояния предприятия.
  String buildDescription(
    Enterprise enterprise, {
    Map<String, String>? customSubstitutions,
  }) {
    if (descriptionBuilder != null) {
      var text = descriptionBuilder!(enterprise);
      if (customSubstitutions != null) {
        customSubstitutions.forEach((key, val) {
          text = text.replaceAll('{$key}', val);
        });
      }
      return text;
    }

    var text = descriptionTemplate;

    // Автоподстановки ключевых параметров
    text = text.replaceAll('{date}', enterprise.currentDate.toString());

    // Расчёт суточного расхода муки
    var dailyFlour = 0.0;
    for (final p in enterprise.preset.products) {
      final plan = enterprise.productionPlan[p.id] ?? p.dailyProductionPlan;
      final norm = enterprise.preset.consumptionNorms[p.id]?['flour'] ?? 0.0;
      dailyFlour += plan * norm;
    }
    if (dailyFlour <= 0.0) dailyFlour = 95.4;

    final flourStock = enterprise.materialStock['flour'] ?? 0.0;
    final flourDays = (flourStock / dailyFlour).toStringAsFixed(1);
    final flourMult = enterprise.materialPriceMultipliers['flour'] ?? 1.0;
    final oldFlourPrice = (1.15 * flourMult).toStringAsFixed(2);
    final newFlourPrice = (1.15 * flourMult * 1.30).toStringAsFixed(2);

    final ovenCond =
        ((((enterprise.equipmentCondition['oven'] ??
                        enterprise.equipmentCondition['oven_deck'] ??
                        0.8)) *
                    100)
                .round())
            .toString();

    text = text.replaceAll('{old}', oldFlourPrice);
    text = text.replaceAll('{new}', newFlourPrice);
    text = text.replaceAll('{daysOfStock}', flourDays);
    text = text.replaceAll('{supplier}', 'Мелькомбинат');
    text = text.replaceAll('{material}', 'муки высшего сорта');
    text = text.replaceAll('{condition}', ovenCond);
    text = text.replaceAll('{rate}', '12');
    text = text.replaceAll('{amount}', '5 000 Br');
    text = text.replaceAll('{X}', '10 000 Br');
    text = text.replaceAll('{gap}', 'кассового разрыва');
    text = text.replaceAll('{payments}', 'обязательных платежей');

    if (customSubstitutions != null) {
      customSubstitutions.forEach((key, val) {
        text = text.replaceAll('{$key}', val);
      });
    }

    return text;
  }
}
