import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:economic_lab/core/storage/save_storage.dart';
import 'package:economic_lab/engine/calendar.dart';
import 'package:economic_lab/engine/formulas/time_scale.dart';
import 'package:economic_lab/engine/model/game_event.dart';
import 'package:economic_lab/engine/model/obligation.dart';
import 'package:economic_lab/engine/money.dart';
import 'package:economic_lab/engine/simulation.dart';
import 'package:economic_lab/features/simulation/bloc/simulation_bloc.dart';
import 'package:test/test.dart';

void main() {
  group('T30: Formulas F190 & F191 (Time Scale)', () {
    test(
      'F190: elapsedVirtualDays calculates correct game days and handles errors',
      () {
        // 50 мс на базовом дне 8 сек со скоростью x8 -> 0.05 дня
        final res1 = elapsedVirtualDays(
          elapsedRealSeconds: 0.05,
          baseDaySeconds: 8.0,
          speedMultiplier: 8.0,
        );
        expect(res1.isDefined, isTrue);
        expect(res1.valueOrThrow, closeTo(0.05, 1e-9));

        // 50 мс на базовом дне 8 сек со скоростью x64 -> 0.4 дня
        final res2 = elapsedVirtualDays(
          elapsedRealSeconds: 0.05,
          baseDaySeconds: 8.0,
          speedMultiplier: 64.0,
        );
        expect(res2.isDefined, isTrue);
        expect(res2.valueOrThrow, closeTo(0.40, 1e-9));

        // Ошибочные аргументы -> undefined
        expect(
          elapsedVirtualDays(
            elapsedRealSeconds: 0.05,
            baseDaySeconds: 0.0,
            speedMultiplier: 1.0,
          ).isDefined,
          isFalse,
        );
        expect(
          elapsedVirtualDays(
            elapsedRealSeconds: -0.05,
            baseDaySeconds: 8.0,
            speedMultiplier: 1.0,
          ).isDefined,
          isFalse,
        );
      },
    );

    test('F191: discreteSimulationSteps splits steps and remainder', () {
      final s1 = discreteSimulationSteps(0.75);
      expect(s1.stepsToRun, equals(0));
      expect(s1.remainingVirtualDays, closeTo(0.75, 1e-9));

      final s2 = discreteSimulationSteps(2.45);
      expect(s2.stepsToRun, equals(2));
      expect(s2.remainingVirtualDays, closeTo(0.45, 1e-9));
    });
  });

  group('T30: SaveStorage', () {
    test('saveGame, loadGame, hasSave, deleteSave, listSlots', () async {
      final storage = SaveStorage(useInMemoryOnly: true);

      expect(await storage.hasSave('slot_1'), isFalse);
      expect(await storage.loadGame('slot_1'), isNull);

      final save = const SimulationSave(
        presetId: 'bakery_default',
        seed: 42,
        createdAt: '2026-01-01T00:00:00Z',
        virtualDate: '2026-01-01',
        speed: 8,
        state: {'test': 123},
      );

      await storage.saveGame('slot_1', save);
      expect(await storage.hasSave('slot_1'), isTrue);

      final loaded = await storage.loadGame('slot_1');
      expect(loaded, isNotNull);
      expect(loaded!.presetId, equals('bakery_default'));
      expect(loaded.speed, equals(8));
      expect(loaded.state['test'], equals(123));

      final slots = await storage.listSlots();
      expect(slots, contains('slot_1'));

      await storage.deleteSave('slot_1');
      expect(await storage.hasSave('slot_1'), isFalse);
    });
  });

  group('T30: SimulationBloc', () {
    test('Initial state without simulation is idle', () {
      final bloc = SimulationBloc(
        saveStorage: SaveStorage(useInMemoryOnly: true),
        tickerStream: const Stream.empty(),
      );
      expect(bloc.state.status, equals(SimulationStatus.idle));
      expect(bloc.simulation, isNull);
      bloc.close();
    });

    blocTest<SimulationBloc, SimulationState>(
      'GameStarted initializes simulation and transitions to running',
      build: () => SimulationBloc(
        saveStorage: SaveStorage(useInMemoryOnly: true),
        tickerStream: const Stream.empty(),
      ),
      act: (bloc) => bloc.add(const GameStarted(seed: 42)),
      expect: () => [
        predicate<SimulationState>((state) {
          return state.status == SimulationStatus.running &&
              state.speed == 1 &&
              state.view != null &&
              state.view!.date == const SimDate(2026, 1, 1);
        }),
      ],
    );

    blocTest<SimulationBloc, SimulationState>(
      'PauseToggled pauses and resumes simulation with autosave',
      build: () => SimulationBloc(
        saveStorage: SaveStorage(useInMemoryOnly: true),
        tickerStream: const Stream.empty(),
        initialSimulation: Simulation.fromPreset(seed: 42),
      ),
      act: (bloc) async {
        bloc.add(const PauseToggled()); // resume
        await Future<void>.delayed(Duration.zero);
        bloc.add(const PauseToggled()); // pause
      },
      expect: () => [
        predicate<SimulationState>((s) => s.status == SimulationStatus.running),
        predicate<SimulationState>((s) => s.status == SimulationStatus.paused),
      ],
    );

    test(
      'Criterion 1: N ticks at x64 == 8N ticks at x8 yields identical stateHash',
      () async {
        final ticker64 = StreamController<Duration>();
        final ticker8 = StreamController<Duration>();

        final bloc64 = SimulationBloc(
          saveStorage: SaveStorage(useInMemoryOnly: true),
          tickerStream: ticker64.stream,
        );
        final bloc8 = SimulationBloc(
          saveStorage: SaveStorage(useInMemoryOnly: true),
          tickerStream: ticker8.stream,
        );

        bloc64.add(const GameStarted(seed: 100));
        bloc8.add(const GameStarted(seed: 100));
        await Future<void>.delayed(const Duration(milliseconds: 10));

        bloc64.add(const SpeedChanged(64));
        bloc8.add(const SpeedChanged(8));
        await Future<void>.delayed(const Duration(milliseconds: 10));

        // N = 5 тиков по 50 мс на скорости x64
        // 5 * (0.05 / 8) * 64 = 2.0 виртуальных дня (ровно 2 шага)
        const nTicks = 5;
        for (var i = 0; i < nTicks; i++) {
          ticker64.add(const Duration(milliseconds: 50));
          await Future<void>.delayed(const Duration(milliseconds: 5));
        }

        // 8N = 40 тиков по 50 мс на скорости x8
        // 40 * (0.05 / 8) * 8 = 2.0 виртуальных дня (ровно 2 шага)
        for (var i = 0; i < nTicks * 8; i++) {
          ticker8.add(const Duration(milliseconds: 50));
          await Future<void>.delayed(const Duration(milliseconds: 1));
        }

        expect(
          bloc64.simulation!.currentDate,
          equals(bloc8.simulation!.currentDate),
        );
        expect(bloc64.simulation!.dayIndex, equals(bloc8.simulation!.dayIndex));
        expect(
          bloc64.simulation!.stateHash(),
          equals(bloc8.simulation!.stateHash()),
        );

        await ticker64.close();
        await ticker8.close();
        await bloc64.close();
        await bloc8.close();
      },
    );

    test(
      'Criterion 2: Pause on event in the middle of a batch of steps',
      () async {
        final ticker = StreamController<Duration>();
        final bloc = SimulationBloc(
          saveStorage: SaveStorage(useInMemoryOnly: true),
          tickerStream: ticker.stream,
        );

        bloc.add(const GameStarted(seed: 42, registerEvents: false));
        await Future<void>.delayed(const Duration(milliseconds: 10));

        // Устанавливаем скорость x64 (1 тик = 0.4 дня)
        bloc.add(const SpeedChanged(64));
        await Future<void>.delayed(const Duration(milliseconds: 10));

        // Добавим ожидающее событие после первого шага симуляции
        // На шаге 1 симуляция должна остановиться посреди пачки и перейти в awaitingDecision
        bloc.simulation!.eventsSystem.pendingEvent = const GameEvent(
          id: 'ev_test_fire',
          title: 'Учебная тревога',
          description: 'Проверка готовности пекарни',
        );

        // Тик на 3 дня (3 / 0.4 * 50ms)
        ticker.add(
          const Duration(milliseconds: 500),
        ); // Накопит достаточно для нескольких шагов
        await Future<void>.delayed(const Duration(milliseconds: 30));

        // Симуляция должна остановиться в статусе awaitingDecision
        expect(bloc.state.status, equals(SimulationStatus.awaitingDecision));
        expect(bloc.state.view!.activeEvent, isNotNull);
        expect(bloc.state.view!.activeEvent!.id, equals('ev_test_fire'));

        await ticker.close();
        await bloc.close();
      },
    );

    test('RunToMonthEndRequested stops on the 1st of next month', () async {
      final ticker = StreamController<Duration>();
      final bloc = SimulationBloc(
        saveStorage: SaveStorage(useInMemoryOnly: true),
        tickerStream: ticker.stream,
      );

      bloc.add(const GameStarted(seed: 42, registerEvents: false));
      await Future<void>.delayed(const Duration(milliseconds: 10));

      bloc.add(const SpeedChanged(64));
      bloc.add(const RunToMonthEndRequested());
      await Future<void>.delayed(const Duration(milliseconds: 10));

      // Тикаем, пока не достигнет конца месяца (31 день января)
      for (var i = 0; i < 100; i++) {
        if (bloc.state.status == SimulationStatus.paused) break;
        ticker.add(const Duration(milliseconds: 50));
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }

      expect(bloc.state.status, equals(SimulationStatus.paused));
      expect(bloc.simulation!.currentDate, equals(const SimDate(2026, 2, 1)));

      await ticker.close();
      await bloc.close();
    });

    test(
      'F06: GameLoaded with pendingEvent sets status to awaitingDecision',
      () async {
        final storage = SaveStorage(useInMemoryOnly: true);
        final sim = Simulation.fromPreset(seed: 42, registerEvents: false);
        sim.eventsSystem.pendingEvent = const GameEvent(
          id: 'ev_test_pending',
          title: 'Тест ожидания решения',
          description: 'Событие при загрузке',
        );
        final save = SimulationSave(
          presetId: 'bakery_default',
          seed: 42,
          createdAt: '2026-01-01T00:00:00Z',
          virtualDate: '2026-01-01',
          speed: 1,
          state: sim.toJson(),
          pendingEvent: sim.eventsSystem.pendingEvent?.toJson(),
        );
        await storage.saveGame('slot_event', save);

        final bloc = SimulationBloc(saveStorage: storage);
        bloc.add(const GameLoaded('slot_event'));
        await Future<void>.delayed(const Duration(milliseconds: 20));

        expect(bloc.state.status, equals(SimulationStatus.awaitingDecision));
        expect(bloc.state.view!.activeEvent, isNotNull);
        expect(bloc.state.view!.activeEvent!.id, equals('ev_test_pending'));
        await bloc.close();
      },
    );

    test(
      'F06: Autopause when transitioning to CrisisLevel.critical with pauseOnOverdue: true',
      () async {
        final ticker = StreamController<Duration>();
        final sim = Simulation.fromPreset(seed: 42, registerEvents: false);
        sim.enterprise.settings = sim.enterprise.settings.copyWith(
          time: sim.enterprise.settings.time.copyWith(pauseOnOverdue: true),
        );
        final bloc = SimulationBloc(
          saveStorage: SaveStorage(useInMemoryOnly: true),
          tickerStream: ticker.stream,
          initialSimulation: sim,
        );

        bloc.add(const PauseToggled()); // start running
        await Future<void>.delayed(const Duration(milliseconds: 10));
        expect(bloc.state.status, equals(SimulationStatus.running));

        // Вносим просроченное обязательство, превышающее порог критического кризиса
        sim.enterprise.obligations.add(
          Obligation(
            id: 'test_overdue',
            description: 'Аренда помещения',
            type: ObligationType.rent,
            dueDate: sim.currentDate.addDays(-1),
            originalAmount: const Money(
              5000000,
            ), // 50 000 Br (больше остатка денег 30 000 Br)
            isOverdue: true,
            daysOverdue: 1,
          ),
        );

        // Тик на 1 день (8 сек)
        ticker.add(const Duration(seconds: 8));
        await Future<void>.delayed(const Duration(milliseconds: 50));

        expect(sim.enterprise.crisisLevel, equals(CrisisLevel.critical));
        expect(bloc.state.status, equals(SimulationStatus.paused));

        await ticker.close();
        await bloc.close();
      },
    );

    test(
      'F06: AutosaveToggled does not overwrite existing SimSettings in SaveStorage',
      () async {
        final storage = SaveStorage(useInMemoryOnly: true);
        await storage.saveSettings({
          'dayDurationSeconds': 12,
          'taxSystem': 'usn',
          'isAutosaveEnabled': true,
        });

        final bloc = SimulationBloc(saveStorage: storage);
        bloc.add(const AutosaveToggled(false));
        await Future<void>.delayed(const Duration(milliseconds: 20));

        expect(bloc.state.isAutosaveEnabled, isFalse);
        final loaded = await storage.loadSettings();
        expect(loaded, isNotNull);
        expect(loaded!['isAutosaveEnabled'], isFalse);
        expect(loaded['dayDurationSeconds'], equals(12));
        expect(loaded['taxSystem'], equals('usn'));

        await bloc.close();
      },
    );
  });
}
