import 'result.dart';

/// F190: Прошедшее виртуальное время.
///
/// `Δt_игр = (Δt_реал / t_базовый_день) * Скорость`.
///
/// Например, при базовом дне = 8 реальных секунд, 50 мс реального времени
/// на скорости x8 даёт: (0.05 / 8) * 8 = 0.05 виртуального дня.
FormulaResult<double> elapsedVirtualDays({
  required double elapsedRealSeconds,
  required double baseDaySeconds,
  required double speedMultiplier,
}) {
  if (baseDaySeconds <= 0) {
    return const FormulaResult.undefined(
      'Длительность базового дня должна быть строго больше нуля',
    );
  }
  if (elapsedRealSeconds < 0) {
    return const FormulaResult.undefined(
      'Прошедшее реальное время не может быть отрицательным',
    );
  }
  if (speedMultiplier <= 0) {
    return const FormulaResult.undefined(
      'Множитель скорости должен быть строго больше нуля',
    );
  }

  final days = (elapsedRealSeconds / baseDaySeconds) * speedMultiplier;
  return FormulaResult.value(days);
}

/// F191: Дискретные шаги симуляции.
///
/// `Число_шагов = floor(Накопленное_виртуальное_время / 1_виртуальный_день)`.
///
/// Возвращает количество целых шагов, готовых к выполнению,
/// и дробный остаток виртуального времени, который переносится на следующий тик.
({int stepsToRun, double remainingVirtualDays}) discreteSimulationSteps(
  double accumulatedVirtualDays,
) {
  if (accumulatedVirtualDays < 0) {
    return (stepsToRun: 0, remainingVirtualDays: 0.0);
  }
  final steps = accumulatedVirtualDays.floor();
  final remainder = accumulatedVirtualDays - steps;
  return (stepsToRun: steps, remainingVirtualDays: remainder);
}
