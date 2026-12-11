import '../decisions/decision.dart';
import '../model/enterprise.dart';
import '../model/supply_rule.dart';
import '../money.dart';
import 'bakery_pipeline.dart';
import 'cash_reserve.dart';
import 'supply_forecast.dart';

/// Уровень важности оперативного сигнала дня.
enum PulseSeverity { info, warning, danger }

/// Короткое «живое» сообщение от роли предприятия для Пульта (§2.4, §3.8).
class PulseSignal {
  final String role;
  final PulseSeverity severity;
  final String message;
  final String? actionLabel;
  final String? actionRoute;

  const PulseSignal({
    required this.role,
    required this.severity,
    required this.message,
    this.actionLabel,
    this.actionRoute,
  });
}

/// Детерминированно формирует до 5 актуальных сигналов от ролей предприятия.
List<PulseSignal> buildBusinessPulse(
  Enterprise ent, {
  CashReserveBreakdown? reserve,
  BakeryPipelineSnapshot? pipeline,
  List<Decision>? pendingDecisions,
}) {
  final res = reserve ?? computeCashReserve(ent);
  final pipe =
      pipeline ?? buildBakeryPipeline(ent, pendingDecisions: pendingDecisions);
  final signals = <PulseSignal>[];

  // 1. Аварийная поломка оборудования
  if (ent.brokenEquipment.isNotEmpty) {
    final names = ent.brokenEquipment
        .map((id) {
          final found = ent.equipment.where((e) => e.id == id).firstOrNull;
          return found?.name ?? id;
        })
        .join(', ');
    signals.add(
      PulseSignal(
        role: 'Оборудование',
        severity: PulseSeverity.danger,
        message: 'Вышло из строя: $names — требуется ремонт.',
        actionLabel: 'Сервис →',
        actionRoute: '/simulator/management/equipment',
      ),
    );
  }

  // 2. Свободный остаток денег < 0
  if (res.freeCash < Money.zero) {
    signals.add(
      PulseSignal(
        role: 'Бухгалтер',
        severity: PulseSeverity.danger,
        message:
            'На счёте ${_fmtByn(res.totalCash)}, но ${_fmtByn(res.reservedTotal)} уже зарезервированы под налоги и ФОТ!',
        actionLabel: 'Платежи →',
        actionRoute: '/simulator/payments',
      ),
    );
  }

  // 3. Риск нехватки сырья на складе
  if (pipe.supply.status != PipelineStageStatus.ok) {
    final forecasts = buildSupplyForecast(
      enterprise: ent,
      horizonDays: 14,
      pendingDecisions: pendingDecisions,
    );
    final atRisk = forecasts.where((f) => f.dailyConsumption > 0).toList()
      ..sort((a, b) {
        final aEmpty = a.currentStock <= 0 ? 0 : 1;
        final bEmpty = b.currentStock <= 0 ? 0 : 1;
        if (aEmpty != bEmpty) return aEmpty.compareTo(bEmpty);
        final aSo = a.hasStockoutRisk ? 0 : 1;
        final bSo = b.hasStockoutRisk ? 0 : 1;
        if (aSo != bSo) return aSo.compareTo(bSo);
        return a.daysOfCurrentStock.compareTo(b.daysOfCurrentStock);
      });
    if (atRisk.isNotEmpty) {
      final crit = atRisk.first;
      final isAutoOrder = crit.effectiveRule.mode != SupplyMode.manual;
      final msg = crit.currentStock <= 0
          ? 'Закончилось сырьё «${crit.materialName}» — выпуск остановлен!'
          : (isAutoOrder && crit.hasStockoutRisk
                ? 'Сырьё «${crit.materialName}» не успевает прийти к сроку доставки (${crit.daysUntilStockout} дн.) — снизьте план или увеличьте страховой запас.'
                : 'Запас сырья «${crit.materialName}» на исходе — оформите поставку.');
      signals.add(
        PulseSignal(
          role: 'Технолог',
          severity: pipe.supply.status == PipelineStageStatus.danger
              ? PulseSeverity.danger
              : PulseSeverity.warning,
          message: msg,
          actionLabel: 'Закупки →',
          actionRoute: '/simulator/management/purchases',
        ),
      );
    }
  }

  // 4. Порча > 6%
  if (pipe.spoilageRatePercent > 6.0 && pipe.totalSpoiledToday > 0) {
    signals.add(
      PulseSignal(
        role: 'Технолог',
        severity: pipe.spoilageRatePercent >= 10.0
            ? PulseSeverity.danger
            : PulseSeverity.warning,
        message:
            'Списано ${pipe.totalSpoiledToday} изд. (${_fmtPct(pipe.spoilageRatePercent)}%). Снизьте план или включите вечернюю уценку.',
        actionLabel: 'Цены →',
        actionRoute: '/simulator/management/prices',
      ),
    );
  }

  // 5. Пустые полки (упущенный спрос > 15%)
  if (pipe.totalDemandToday > 0 &&
      pipe.totalUnmetDemandToday / pipe.totalDemandToday > 0.15) {
    signals.add(
      PulseSignal(
        role: 'Покупатели',
        severity: PulseSeverity.warning,
        message:
            'К вечеру не хватило ${pipe.totalUnmetDemandToday} изд. — клиенты уходят без покупки.',
        actionLabel: 'План →',
        actionRoute: '/simulator/management',
      ),
    );
  }

  // 6. Износ печи < 75%
  if (pipe.ovenCondition < 0.75) {
    signals.add(
      PulseSignal(
        role: 'Оборудование',
        severity: PulseSeverity.warning,
        message:
            'Печь изношена до ${(pipe.ovenCondition * 100).round()}%, выросло энергопотребление и риск поломки.',
        actionLabel: 'Сервис →',
        actionRoute: '/simulator/management/equipment',
      ),
    );
  }

  // 7. Нехватка кассиров / уборщика / перегрузка пекарей
  if (pipe.activeCashiers < 2) {
    signals.add(
      PulseSignal(
        role: 'Кассир',
        severity: pipe.activeCashiers == 0
            ? PulseSeverity.danger
            : PulseSeverity.warning,
        message:
            'На смене кассиров: ${pipe.activeCashiers} из 2 — очередь тормозит розничные продажи.',
        actionLabel: 'Штат →',
        actionRoute: '/simulator/management/staff',
      ),
    );
  }
  if (!pipe.hasCleaner || ent.sanitationScore < 0.80) {
    signals.add(
      PulseSignal(
        role: 'Технолог',
        severity: ent.sanitationScore < 0.80
            ? PulseSeverity.danger
            : PulseSeverity.warning,
        message: !pipe.hasCleaner
            ? 'В штате нет уборщика — санитарное состояние снижается (${(ent.sanitationScore * 100).round()}%).'
            : 'Санитарное состояние снизилось до ${(ent.sanitationScore * 100).round()}% — падает репутация.',
        actionLabel: 'Штат →',
        actionRoute: '/simulator/management/staff',
      ),
    );
  }
  if (ent.bakerFatigue > 0.55) {
    signals.add(
      PulseSignal(
        role: 'Технолог',
        severity: PulseSeverity.warning,
        message:
            'Пекари работают на пределе (усталость ${(ent.bakerFatigue * 100).round()}%) — вырос брак.',
        actionLabel: 'Штат →',
        actionRoute: '/simulator/management/staff',
      ),
    );
  } else if (pipe.laborUtilization > 0.95) {
    signals.add(
      PulseSignal(
        role: 'Технолог',
        severity: PulseSeverity.warning,
        message:
            'Пекари работают на пределе (${(pipe.laborUtilization * 100).round()}%) — риск усталости и брака.',
        actionLabel: 'Штат →',
        actionRoute: '/simulator/management/staff',
      ),
    );
  }

  // 8. Информационная сводка дня при стабильной работе
  if (signals.length < 3 && pipe.totalSoldToday > 0) {
    var dRev = Money.zero;
    for (final p in ent.preset.products) {
      final sold = ent.dailySales[p.id] ?? 0;
      final price = ent.retailPrices[p.id] ?? p.retailPriceWithVat;
      dRev = dRev + (price * sold);
    }
    signals.add(
      PulseSignal(
        role: 'Кассир',
        severity: PulseSeverity.info,
        message:
            'Выручка сегодня ${_fmtByn(dRev)} (${pipe.totalSoldToday} шт.).',
        actionLabel: 'Отчёты →',
        actionRoute: '/analytics',
      ),
    );
  }

  // Сортируем: danger -> warning -> info, стабильный порядок внутри группы
  int weight(PulseSeverity s) => switch (s) {
    PulseSeverity.danger => 0,
    PulseSeverity.warning => 1,
    PulseSeverity.info => 2,
  };
  signals.sort((a, b) => weight(a.severity).compareTo(weight(b.severity)));

  return signals.take(5).toList();
}

String _fmtByn(Money m) {
  final negative = m.kopecks < 0;
  final absByn = (m.kopecks.abs() / 100.0).round();
  final digits = absByn.toString();
  final buf = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    final posFromRight = digits.length - i;
    if (i > 0 && posFromRight % 3 == 0) {
      buf.write(' ');
    }
    buf.write(digits[i]);
  }
  return '${negative ? '−' : ''}$buf Br';
}

String _fmtPct(double v) => v.toStringAsFixed(1).replaceAll('.', ',');
