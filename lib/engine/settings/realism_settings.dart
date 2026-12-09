/// Уровень сложности и реалистичности экономической модели (§1, §3.1).
enum SimDifficulty { textbook, realistic, hard }

/// Флаги реалистичных петель обратной связи «Живого предприятия» (§3.1).
///
/// По умолчанию ([RealismSettings.textbook]) все флаги выключены, что сохраняет
/// 100% обратную совместимость с `ECONOMIC_MODEL.md` и эталонными тестами.
class RealismSettings {
  final SimDifficulty difficulty;

  /// Механика 1: холодный старт спроса (ramp-up от 0.62 до 1.0 за 75 дней).
  final bool coldStartRampUp;

  /// Механика 2: память дефицита, якорный батон и влияние санитарии на репутацию.
  final bool reputationMemory;

  /// Механика 3: роли кассиров/уборщика, усталость пекарей, брак и адаптация новичков.
  final bool activeStaffRoles;

  /// Механика 4: срок годности масла/яиц (FIFO) и санкции поставщиков.
  final bool perishableMaterials;

  /// Механика 5: погода и вечерняя уценка выпечки («после 18:00»).
  final bool weatherAndEveningDiscount;

  /// Механика 6: реальное старение ОС (ТО +0.025, +10% энергии), события E13–E17.
  final bool realisticWearAndEvents;

  /// Механика 7: вилка прогноза (±15%) вместо точного спойлера в событиях.
  final bool uncertainEventForecasts;

  /// Автоматический режим для предпраздничного плана E11 (+20% без паузы).
  final bool autoHolidayPlan;

  const RealismSettings({
    this.difficulty = SimDifficulty.textbook,
    this.coldStartRampUp = false,
    this.reputationMemory = false,
    this.activeStaffRoles = false,
    this.perishableMaterials = false,
    this.weatherAndEveningDiscount = false,
    this.realisticWearAndEvents = false,
    this.uncertainEventForecasts = false,
    this.autoHolidayPlan = false,
  });

  /// Режим «По методичке» — все механики отключены (полная совместимость с ТЗ/методичкой).
  const RealismSettings.textbook()
    : difficulty = SimDifficulty.textbook,
      coldStartRampUp = false,
      reputationMemory = false,
      activeStaffRoles = false,
      perishableMaterials = false,
      weatherAndEveningDiscount = false,
      realisticWearAndEvents = false,
      uncertainEventForecasts = false,
      autoHolidayPlan = false;

  /// Режим «Живое предприятие» — включены все 7 петель обратной связи.
  const RealismSettings.realistic()
    : difficulty = SimDifficulty.realistic,
      coldStartRampUp = true,
      reputationMemory = true,
      activeStaffRoles = true,
      perishableMaterials = true,
      weatherAndEveningDiscount = true,
      realisticWearAndEvents = true,
      uncertainEventForecasts = true,
      autoHolidayPlan = false;

  /// Режим «Жёсткий» — все механики реализма с усиленными штрафами.
  const RealismSettings.hard()
    : difficulty = SimDifficulty.hard,
      coldStartRampUp = true,
      reputationMemory = true,
      activeStaffRoles = true,
      perishableMaterials = true,
      weatherAndEveningDiscount = true,
      realisticWearAndEvents = true,
      uncertainEventForecasts = true,
      autoHolidayPlan = false;

  RealismSettings copyWith({
    SimDifficulty? difficulty,
    bool? coldStartRampUp,
    bool? reputationMemory,
    bool? activeStaffRoles,
    bool? perishableMaterials,
    bool? weatherAndEveningDiscount,
    bool? realisticWearAndEvents,
    bool? uncertainEventForecasts,
    bool? autoHolidayPlan,
  }) => RealismSettings(
    difficulty: difficulty ?? this.difficulty,
    coldStartRampUp: coldStartRampUp ?? this.coldStartRampUp,
    reputationMemory: reputationMemory ?? this.reputationMemory,
    activeStaffRoles: activeStaffRoles ?? this.activeStaffRoles,
    perishableMaterials: perishableMaterials ?? this.perishableMaterials,
    weatherAndEveningDiscount:
        weatherAndEveningDiscount ?? this.weatherAndEveningDiscount,
    realisticWearAndEvents:
        realisticWearAndEvents ?? this.realisticWearAndEvents,
    uncertainEventForecasts:
        uncertainEventForecasts ?? this.uncertainEventForecasts,
    autoHolidayPlan: autoHolidayPlan ?? this.autoHolidayPlan,
  );

  Map<String, dynamic> toJson() => {
    'difficulty': difficulty.name,
    'coldStartRampUp': coldStartRampUp,
    'reputationMemory': reputationMemory,
    'activeStaffRoles': activeStaffRoles,
    'perishableMaterials': perishableMaterials,
    'weatherAndEveningDiscount': weatherAndEveningDiscount,
    'realisticWearAndEvents': realisticWearAndEvents,
    'uncertainEventForecasts': uncertainEventForecasts,
    'autoHolidayPlan': autoHolidayPlan,
  };

  factory RealismSettings.fromJson(Map<String, dynamic> json) {
    final diffName = json['difficulty'] as String?;
    final diff = SimDifficulty.values.firstWhere(
      (d) => d.name == diffName,
      orElse: () => SimDifficulty.textbook,
    );
    return RealismSettings(
      difficulty: diff,
      coldStartRampUp: json['coldStartRampUp'] as bool? ?? false,
      reputationMemory: json['reputationMemory'] as bool? ?? false,
      activeStaffRoles: json['activeStaffRoles'] as bool? ?? false,
      perishableMaterials: json['perishableMaterials'] as bool? ?? false,
      weatherAndEveningDiscount:
          json['weatherAndEveningDiscount'] as bool? ?? false,
      realisticWearAndEvents: json['realisticWearAndEvents'] as bool? ?? false,
      uncertainEventForecasts:
          json['uncertainEventForecasts'] as bool? ?? false,
      autoHolidayPlan: json['autoHolidayPlan'] as bool? ?? false,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RealismSettings &&
          runtimeType == other.runtimeType &&
          difficulty == other.difficulty &&
          coldStartRampUp == other.coldStartRampUp &&
          reputationMemory == other.reputationMemory &&
          activeStaffRoles == other.activeStaffRoles &&
          perishableMaterials == other.perishableMaterials &&
          weatherAndEveningDiscount == other.weatherAndEveningDiscount &&
          realisticWearAndEvents == other.realisticWearAndEvents &&
          uncertainEventForecasts == other.uncertainEventForecasts &&
          autoHolidayPlan == other.autoHolidayPlan;

  @override
  int get hashCode => Object.hash(
    difficulty,
    coldStartRampUp,
    reputationMemory,
    activeStaffRoles,
    perishableMaterials,
    weatherAndEveningDiscount,
    realisticWearAndEvents,
    uncertainEventForecasts,
    autoHolidayPlan,
  );
}
