import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/format/money_format.dart';
import '../../../core/storage/save_storage.dart';
import '../../../engine/cases/cases_catalog.dart';
import '../../../engine/crisis/anticrisis_applier.dart';
import '../../../engine/decisions/decision.dart';
import '../../../engine/events/catalog/events_catalog.dart';
import '../../../engine/events/catalog/industry_events_catalog.dart';
import '../../../engine/events/catalog/realistic_events_catalog.dart';
import '../../../engine/formulas/time_scale.dart';
import '../../../engine/model/obligation.dart';
import '../../../engine/presets/bakery_preset.dart';
import '../../../engine/settings/sim_settings.dart';
import '../../../engine/simulation.dart';
import 'simulation_event.dart';
import 'simulation_state.dart';

export 'simulation_event.dart';
export 'simulation_state.dart';

/// BLoC симулятора предприятия — единственный владелец экземпляра [Simulation] (ARCHITECTURE.md §4).
class SimulationBloc extends Bloc<SimulationEvent, SimulationState> {
  final SaveStorage _saveStorage;
  final Stream<Duration>? _customTicker;

  Simulation? _simulation;
  StreamSubscription<Duration>? _tickerSub;

  double _accumulatedVirtualDays = 0.0;
  double _dayProgress = 0.0;
  bool _isAutosaveEnabled = true;
  bool _isProcessingTick = false;

  SimulationBloc({
    SaveStorage? saveStorage,
    Stream<Duration>? tickerStream,
    Simulation? initialSimulation,
  }) : _saveStorage = saveStorage ?? SaveStorage(),
       _customTicker = tickerStream,
       super(
         initialSimulation != null
             ? SimulationState(
                 status: SimulationStatus.paused,
                 speed: 1,
                 lastSpeed: 1,
                 view: SimView.fromSimulation(initialSimulation),
                 revision: 1,
               )
             : const SimulationState(),
       ) {
    if (initialSimulation != null) {
      _simulation = initialSimulation;
      defaultCurrencySymbol =
          initialSimulation.enterprise.settings.currency.symbol;
    }

    on<GameStarted>(_onGameStarted);
    on<GameLoaded>(_onGameLoaded);
    on<ManualSaveRequested>(_onManualSaveRequested);
    on<SaveDeleted>(_onSaveDeleted);
    on<ProgressResetRequested>(_onProgressResetRequested);
    on<AutosaveToggled>(_onAutosaveToggled);
    on<PauseToggled>(_onPauseToggled);
    on<SpeedChanged>(_onSpeedChanged);
    on<RunToNextEventRequested>(_onRunToNextEventRequested);
    on<RunToMonthEndRequested>(_onRunToMonthEndRequested);
    on<StepOneDayRequested>(_onStepOneDayRequested);
    on<DecisionSubmitted>(_onDecisionSubmitted);
    on<EventChoiceSelected>(_onEventChoiceSelected);
    on<ReplayFromMonthRequested>(_onReplayFromMonthRequested);
    on<ApplyAnticrisisMeasures>(_onApplyAnticrisisMeasures);
    on<AppLifecyclePaused>(_onAppLifecyclePaused);
    on<CaseStarted>(_onCaseStarted);
    on<ExitCaseToSandboxRequested>(_onExitCaseToSandboxRequested);
    on<Ticked>(_onTicked);

    _startTicker();
  }

  /// Текущий экземпляр симуляции (для чтения отчётов и инспекции).
  Simulation? get simulation => _simulation;

  /// Хранилище сохранений и настроек.
  SaveStorage get saveStorage => _saveStorage;

  /// Включено ли автосохранение.
  bool get isAutosaveEnabled => state.isAutosaveEnabled;

  void _startTicker() {
    _tickerSub?.cancel();
    final stream =
        _customTicker ??
        Stream.periodic(
          const Duration(milliseconds: 50),
          (count) => const Duration(milliseconds: 50),
        );
    _tickerSub = stream.listen((elapsed) {
      add(Ticked(elapsed));
    });
  }

  Future<void> _onGameStarted(
    GameStarted event,
    Emitter<SimulationState> emit,
  ) async {
    _accumulatedVirtualDays = 0.0;
    _dayProgress = 0.0;

    _simulation = Simulation.fromPreset(
      preset: event.preset ?? BakeryPreset.defaultPreset(),
      settings: event.settings ?? SimSettings.defaults(),
      seed: event.seed,
      registerEvents: event.registerEvents,
    );
    defaultCurrencySymbol = _simulation!.enterprise.settings.currency.symbol;

    emit(
      SimulationState(
        status: SimulationStatus.running,
        speed: 1,
        lastSpeed: 1,
        view: SimView.fromSimulation(_simulation!),
        revision: state.revision + 1,
      ),
    );
  }

  Future<void> _onCaseStarted(
    CaseStarted event,
    Emitter<SimulationState> emit,
  ) async {
    _accumulatedVirtualDays = 0.0;
    _dayProgress = 0.0;

    _simulation = createSimulationForCase(
      event.caseDefinition,
      difficulty: event.difficulty,
      seed: event.seed,
      baseSettings: event.baseSettings,
    );
    defaultCurrencySymbol = _simulation!.enterprise.settings.currency.symbol;

    emit(
      SimulationState(
        status: SimulationStatus.running,
        speed: 1,
        lastSpeed: 1,
        view: SimView.fromSimulation(_simulation!),
        revision: state.revision + 1,
      ),
    );
  }

  void _onExitCaseToSandboxRequested(
    ExitCaseToSandboxRequested event,
    Emitter<SimulationState> emit,
  ) {
    if (_simulation == null) return;
    _simulation!.enterprise.activeCaseId = null;
    emit(
      state.copyWith(
        view: SimView.fromSimulation(_simulation!, dayProgress: _dayProgress),
        revision: state.revision + 1,
      ),
    );
  }

  Future<void> _onGameLoaded(
    GameLoaded event,
    Emitter<SimulationState> emit,
  ) async {
    final save = await _saveStorage.loadGame(event.slot);
    if (save == null) return;

    _simulation = Simulation.fromJson(
      save.state,
      eventDefinitions: [
        ...EventsCatalog.all,
        ...IndustryEventsCatalog.all,
        if ((save.state['enterprise']?['settings']?['realism']?['realisticWearAndEvents']
                as bool?) ??
            false)
          ...RealisticEventsCatalog.all,
      ],
    );
    defaultCurrencySymbol = _simulation!.enterprise.settings.currency.symbol;
    _accumulatedVirtualDays = 0.0;
    _dayProgress = 0.0;

    final initialStatus = _simulation!.pendingEvent != null
        ? SimulationStatus.awaitingDecision
        : SimulationStatus.paused;

    emit(
      SimulationState(
        status: initialStatus,
        speed: save.speed,
        lastSpeed: save.speed,
        view: SimView.fromSimulation(_simulation!),
        revision: state.revision + 1,
        activeSlot: event.slot,
      ),
    );
  }

  Future<void> _onManualSaveRequested(
    ManualSaveRequested event,
    Emitter<SimulationState> emit,
  ) async {
    if (_simulation == null) return;
    final save = SimulationSave(
      presetId: _simulation!.enterprise.preset.presetId,
      seed: _simulation!.seed,
      createdAt: DateTime.now().toIso8601String(),
      virtualDate: _simulation!.currentDate.toString(),
      speed: state.speed,
      state: _simulation!.toJson(),
      decisions: _simulation!.decisions.map((d) => d.toJson()).toList(),
      monthlySnapshots: _simulation!.monthlySnapshots,
      pendingEvent: _simulation!.pendingEvent?.toJson(),
      title: event.title ?? _simulation!.enterprise.preset.enterpriseName,
      activeCaseId: _simulation!.enterprise.activeCaseId,
    );
    await _saveStorage.saveGame(event.slot, save);
    emit(state.copyWith(revision: state.revision + 1, activeSlot: event.slot));
  }

  Future<void> _onSaveDeleted(
    SaveDeleted event,
    Emitter<SimulationState> emit,
  ) async {
    await _saveStorage.deleteSave(event.slot);
    if (state.activeSlot == event.slot) {
      emit(
        SimulationState(
          status: state.status,
          speed: state.speed,
          lastSpeed: state.lastSpeed,
          view: state.view,
          revision: state.revision + 1,
          targetMode: state.targetMode,
          activeSlot: null,
          isAutosaveEnabled: state.isAutosaveEnabled,
        ),
      );
      return;
    }
    emit(state.copyWith(revision: state.revision + 1));
  }

  Future<void> _onProgressResetRequested(
    ProgressResetRequested event,
    Emitter<SimulationState> emit,
  ) async {
    _simulation = null;
    _accumulatedVirtualDays = 0.0;
    _dayProgress = 0.0;
    _isAutosaveEnabled = true;
    defaultCurrencySymbol = SimSettings.defaults().currency.symbol;

    await _saveStorage.resetAllProgress();

    emit(
      SimulationState(
        status: SimulationStatus.idle,
        speed: 1,
        lastSpeed: 1,
        view: null,
        revision: state.revision + 1,
        targetMode: null,
        activeSlot: null,
        isAutosaveEnabled: true,
      ),
    );
  }

  Future<void> _onAutosaveToggled(
    AutosaveToggled event,
    Emitter<SimulationState> emit,
  ) async {
    _isAutosaveEnabled = event.enabled;
    emit(
      state.copyWith(
        isAutosaveEnabled: event.enabled,
        revision: state.revision + 1,
      ),
    );
    final currentSettings = await _saveStorage.loadSettings() ?? {};
    final updated = Map<String, dynamic>.from(currentSettings);
    updated['isAutosaveEnabled'] = event.enabled;
    await _saveStorage.saveSettings(updated);
  }

  Future<void> _onPauseToggled(
    PauseToggled event,
    Emitter<SimulationState> emit,
  ) async {
    if (_simulation == null) return;

    if (state.status == SimulationStatus.running) {
      emit(
        state.copyWith(
          status: SimulationStatus.paused,
          lastSpeed: state.speed,
          targetMode: () => null,
          revision: state.revision + 1,
        ),
      );
      await _autosave();
    } else if (state.status == SimulationStatus.paused) {
      emit(
        state.copyWith(
          status: SimulationStatus.running,
          speed: state.lastSpeed > 0 ? state.lastSpeed : 1,
          revision: state.revision + 1,
        ),
      );
    }
  }

  void _onSpeedChanged(SpeedChanged event, Emitter<SimulationState> emit) {
    const validSpeeds = [1, 2, 4, 8, 16, 32, 64];
    if (!validSpeeds.contains(event.speed)) return;

    if (state.status == SimulationStatus.running) {
      emit(
        state.copyWith(
          speed: event.speed,
          lastSpeed: event.speed,
          revision: state.revision + 1,
        ),
      );
    } else {
      emit(
        state.copyWith(lastSpeed: event.speed, revision: state.revision + 1),
      );
    }
  }

  void _onRunToNextEventRequested(
    RunToNextEventRequested event,
    Emitter<SimulationState> emit,
  ) {
    if (_simulation == null) return;
    emit(
      state.copyWith(
        status: SimulationStatus.running,
        targetMode: () => 'nextEvent',
        revision: state.revision + 1,
      ),
    );
  }

  void _onRunToMonthEndRequested(
    RunToMonthEndRequested event,
    Emitter<SimulationState> emit,
  ) {
    if (_simulation == null) return;
    emit(
      state.copyWith(
        status: SimulationStatus.running,
        targetMode: () => 'monthEnd',
        revision: state.revision + 1,
      ),
    );
  }

  Future<void> _onStepOneDayRequested(
    StepOneDayRequested event,
    Emitter<SimulationState> emit,
  ) async {
    if (_isProcessingTick ||
        _simulation == null ||
        state.status == SimulationStatus.awaitingDecision ||
        state.status == SimulationStatus.collapsed ||
        _simulation!.pendingEvent != null) {
      return;
    }

    _isProcessingTick = true;
    try {
      _accumulatedVirtualDays = 0.0;
      _dayProgress = 0.0;

      final outcome = _runSingleStepAndCheck(
        targetMode: null,
        pauseOnStepEnd: true,
      );

      emit(
        state.copyWith(
          status: outcome.status,
          targetMode: () => null,
          view: SimView.fromSimulation(_simulation!, dayProgress: 0.0),
          revision: state.revision + 1,
        ),
      );

      if (outcome.needsAutosave) {
        await _autosave();
      }
    } finally {
      _isProcessingTick = false;
    }
  }

  void _onDecisionSubmitted(
    DecisionSubmitted event,
    Emitter<SimulationState> emit,
  ) {
    if (_simulation == null) return;
    if (event.decision is BuyEquipment ||
        event.decision is ExpandPremises ||
        event.decision is OpenBranch) {
      _simulation!.applyDecisionNow(event.decision);
    } else {
      _simulation!.submitDecision(event.decision);
    }
    if (event.decision is ChangeSetting) {
      final cs = event.decision as ChangeSetting;
      if (cs.path == 'currency.symbol') {
        defaultCurrencySymbol = cs.value.toString();
      }
    }
    emit(
      state.copyWith(
        view: SimView.fromSimulation(_simulation!, dayProgress: _dayProgress),
        revision: state.revision + 1,
      ),
    );
  }

  void _onEventChoiceSelected(
    EventChoiceSelected event,
    Emitter<SimulationState> emit,
  ) {
    if (_simulation == null) return;
    _simulation!.eventsSystem.selectChoice(
      enterprise: _simulation!.enterprise,
      eventId: event.eventId,
      choiceId: event.choiceId,
      seed: _simulation!.seed,
      dayIndex: _simulation!.enterprise.dayIndex,
    );

    final restoreSpeed =
        !event.pauseForReview &&
        _simulation!.enterprise.settings.time.restoreSpeedAfterDecision;
    final nextStatus = restoreSpeed
        ? SimulationStatus.running
        : SimulationStatus.paused;
    final nextSpeed = restoreSpeed
        ? (state.lastSpeed > 0 ? state.lastSpeed : 1)
        : state.speed;

    emit(
      state.copyWith(
        status: nextStatus,
        speed: nextSpeed,
        view: SimView.fromSimulation(_simulation!, dayProgress: _dayProgress),
        revision: state.revision + 1,
      ),
    );
  }

  void _onReplayFromMonthRequested(
    ReplayFromMonthRequested event,
    Emitter<SimulationState> emit,
  ) {
    if (_simulation == null) return;
    _simulation!.restoreFromMonthlySnapshot(event.snapshotIndex);
    _accumulatedVirtualDays = 0.0;
    _dayProgress = 0.0;
    emit(
      state.copyWith(
        status: SimulationStatus.paused,
        speed: 1,
        lastSpeed: 1,
        view: SimView.fromSimulation(_simulation!, dayProgress: _dayProgress),
        revision: state.revision + 1,
      ),
    );
  }

  void _onApplyAnticrisisMeasures(
    ApplyAnticrisisMeasures event,
    Emitter<SimulationState> emit,
  ) {
    if (_simulation == null) return;
    AnticrisisApplier.applyMeasuresToSimulation(_simulation!, event.measureIds);
    emit(
      state.copyWith(
        status: SimulationStatus.paused,
        view: SimView.fromSimulation(_simulation!, dayProgress: _dayProgress),
        revision: state.revision + 1,
      ),
    );
  }

  Future<void> _onAppLifecyclePaused(
    AppLifecyclePaused event,
    Emitter<SimulationState> emit,
  ) async {
    await _autosave();
  }

  Future<void> _onTicked(Ticked event, Emitter<SimulationState> emit) async {
    if (_isProcessingTick ||
        _simulation == null ||
        state.status != SimulationStatus.running) {
      return;
    }

    _isProcessingTick = true;
    try {
      final elapsedSeconds = event.elapsed.inMicroseconds / 1000000.0;
      final baseDaySec = _simulation!
          .enterprise
          .settings
          .time
          .dayDurationSeconds
          .toDouble();

      // F190: Прошедшее виртуальное время
      final f190 = elapsedVirtualDays(
        elapsedRealSeconds: elapsedSeconds,
        baseDaySeconds: baseDaySec,
        speedMultiplier: state.speed.toDouble(),
      );
      if (!f190.isDefined) return;

      _accumulatedVirtualDays += f190.valueOrThrow;

      // F191: Дискретные шаги симуляции
      final f191 = discreteSimulationSteps(_accumulatedVirtualDays);
      _accumulatedVirtualDays = f191.remainingVirtualDays;
      _dayProgress = _accumulatedVirtualDays.clamp(0.0, 1.0);

      final steps = f191.stepsToRun;
      var nextStatus = state.status;
      String? nextTarget = state.targetMode;
      var needsAutosave = false;

      for (var i = 0; i < steps; i++) {
        final outcome = _runSingleStepAndCheck(
          targetMode: state.targetMode,
          pauseOnStepEnd: false,
        );
        if (outcome.needsAutosave) {
          needsAutosave = true;
        }
        if (outcome.shouldBreakLoop) {
          nextStatus = outcome.status;
          nextTarget = null;
          break;
        }
      }

      // Автосохранение при переходе месяца
      if (steps > 0 &&
          _simulation!.currentDate.day == 1 &&
          _simulation!.dayIndex > 0) {
        needsAutosave = true;
      }

      // Сначала синхронно обновляем статус, чтобы последующие тики не срабатывали повторно.
      // Если новых виртуальных дней не было (steps == 0), обновляем только dayProgress
      // без пересчёта 30-дневного прогноза ДДС и без фоновых перезагрузок.
      final nextView = (steps == 0 && state.view != null)
          ? state.view!.withDayProgress(_dayProgress)
          : SimView.fromSimulation(_simulation!, dayProgress: _dayProgress);
      emit(
        state.copyWith(
          status: nextStatus,
          targetMode: () => nextTarget,
          view: nextView,
          revision: steps > 0 ? state.revision + 1 : state.revision,
        ),
      );

      if (needsAutosave) {
        await _autosave();
      }
    } finally {
      _isProcessingTick = false;
    }
  }

  _StepCheckOutcome _runSingleStepAndCheck({
    required String? targetMode,
    required bool pauseOnStepEnd,
  }) {
    final prevMonth = _simulation!.currentDate.month;
    final prevCrisisLevel = _simulation!.enterprise.crisisLevel;
    _simulation!.step();
    final currMonth = _simulation!.currentDate.month;
    final currCrisisLevel = _simulation!.enterprise.crisisLevel;
    final settings = _simulation!.enterprise.settings;
    final crossedMonth = currMonth != prevMonth;

    if (currCrisisLevel == CrisisLevel.bankruptcy) {
      return const _StepCheckOutcome(
        status: SimulationStatus.collapsed,
        needsAutosave: true,
        shouldBreakLoop: true,
      );
    }

    if (_simulation!.pendingEvent != null &&
        (settings.time.pauseOnEvents || targetMode == 'nextEvent')) {
      return const _StepCheckOutcome(
        status: SimulationStatus.awaitingDecision,
        needsAutosave: true,
        shouldBreakLoop: true,
      );
    }

    if (currCrisisLevel == CrisisLevel.critical &&
        prevCrisisLevel != CrisisLevel.critical &&
        settings.time.pauseOnOverdue) {
      return const _StepCheckOutcome(
        status: SimulationStatus.paused,
        needsAutosave: true,
        shouldBreakLoop: true,
      );
    }

    if (currCrisisLevel == CrisisLevel.warning &&
        prevCrisisLevel == CrisisLevel.none &&
        settings.time.pauseOnCashGap) {
      return const _StepCheckOutcome(
        status: SimulationStatus.paused,
        needsAutosave: true,
        shouldBreakLoop: true,
      );
    }

    if (crossedMonth) {
      final activeCaseDef = CasesCatalog.findById(
        _simulation!.enterprise.activeCaseId,
      );
      if (activeCaseDef != null &&
          _simulation!.enterprise.monthlyReports.length ==
              activeCaseDef.durationMonths) {
        return const _StepCheckOutcome(
          status: SimulationStatus.paused,
          needsAutosave: true,
          shouldBreakLoop: true,
        );
      }
      if (targetMode == 'monthEnd') {
        return const _StepCheckOutcome(
          status: SimulationStatus.paused,
          needsAutosave: true,
          shouldBreakLoop: true,
        );
      }
    }

    return _StepCheckOutcome(
      status: pauseOnStepEnd
          ? SimulationStatus.paused
          : SimulationStatus.running,
      needsAutosave: crossedMonth,
      shouldBreakLoop: false,
    );
  }

  Future<void> _autosave() async {
    if (_simulation == null || !_isAutosaveEnabled) return;
    final save = SimulationSave(
      presetId: _simulation!.enterprise.preset.presetId,
      seed: _simulation!.seed,
      createdAt: DateTime.now().toIso8601String(),
      virtualDate: _simulation!.currentDate.toString(),
      speed: state.speed,
      state: _simulation!.toJson(),
      decisions: _simulation!.decisions.map((d) => d.toJson()).toList(),
      monthlySnapshots: _simulation!.monthlySnapshots,
      pendingEvent: _simulation!.pendingEvent?.toJson(),
      title: _simulation!.enterprise.preset.enterpriseName,
      activeCaseId: _simulation!.enterprise.activeCaseId,
    );
    await _saveStorage.saveGame(SaveStorage.autosaveSlot, save);
  }

  @override
  Future<void> close() async {
    _tickerSub?.cancel();
    _tickerSub = null;
    await super.close();
  }
}

class _StepCheckOutcome {
  final SimulationStatus status;
  final bool needsAutosave;
  final bool shouldBreakLoop;

  const _StepCheckOutcome({
    required this.status,
    required this.needsAutosave,
    required this.shouldBreakLoop,
  });
}
