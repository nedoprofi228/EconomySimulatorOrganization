import 'package:flutter/material.dart' hide Simulation;
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/format/date_format.dart';
import '../../../core/format/money_format.dart';
import '../../../core/widgets/app_bottom_sheet.dart';
import '../../../core/widgets/forecast_badge.dart';
import '../../../core/widgets/segmented_tabs.dart';
import '../../../core/widgets/status_banner.dart';
import '../../../core/widgets/stepper_field.dart';
import '../../../engine/decisions/decision.dart';
import '../../../engine/forecast.dart';
import '../../../engine/money.dart';
import '../../../engine/simulation.dart';
import '../../simulation/bloc/simulation_bloc.dart';

/// Диалог найма сотрудника (макет N20_hire_sheet, SCREENS.md §25).
class HireSheet extends StatefulWidget {
  final Simulation simulation;

  const HireSheet({super.key, required this.simulation});

  @override
  State<HireSheet> createState() => _HireSheetState();
}

class _HireSheetState extends State<HireSheet> {
  static const _bakeryPositions = [
    'Пекарь',
    'Продавец-кассир',
    'Технолог-управляющий',
    'Уборщик (0,5 ставки)',
  ];
  static const _furniturePositions = [
    'Столяр-сборщик',
    'Менеджер продаж',
    'Кладовщик-комплектовщик',
    'Технолог производства',
  ];
  static const _textilePositions = [
    'Швея-мотористка',
    'Раскройщик',
    'Менеджер продаж',
    'Упаковщик-логист',
  ];

  List<String> get _positions {
    final industry = widget.simulation.enterprise.preset.industry;
    if (industry == 'furniture') return _furniturePositions;
    if (industry == 'textile') return _textilePositions;
    return _bakeryPositions;
  }

  late String _selectedPosition;
  int _paySystemIndex = 0;
  late int _monthlySalary;

  @override
  void initState() {
    super.initState();
    _selectedPosition = _positions.first;
    _monthlySalary = _getDefaultSalary(_selectedPosition);
  }

  int _getDefaultSalary(String position) {
    switch (position) {
      case 'Пекарь':
        return 1500;
      case 'Продавец-кассир':
        return 1300;
      case 'Технолог-управляющий':
        return 2200;
      case 'Уборщик (0,5 ставки)':
        return 600;
      case 'Столяр-сборщик':
        return 2200;
      case 'Менеджер продаж':
        return 1900;
      case 'Кладовщик-комплектовщик':
        return 1700;
      case 'Технолог производства':
        return 2400;
      case 'Швея-мотористка':
        return 1650;
      case 'Раскройщик':
        return 1850;
      case 'Упаковщик-логист':
        return 1400;
      default:
        return 1500;
    }
  }

  String _getSchedule(String position) {
    switch (position) {
      case 'Пекарь':
        return '2/2 · 06:00–17:00';
      case 'Продавец-кассир':
        return '2/2 · 08:00–20:00';
      case 'Уборщик (0,5 ставки)':
        return '5/2 · 4 часа в день';
      case 'Столяр-сборщик':
        return '2/2 · 08:00–19:00';
      case 'Швея-мотористка':
      case 'Раскройщик':
        return '2/2 · 08:00–19:00';
      default:
        return '5/2';
    }
  }

  String _getDepartment(String position) {
    switch (position) {
      case 'Пекарь':
      case 'Столяр-сборщик':
      case 'Технолог производства':
      case 'Швея-мотористка':
      case 'Раскройщик':
        return '20';
      case 'Продавец-кассир':
      case 'Менеджер продаж':
      case 'Кладовщик-комплектовщик':
      case 'Упаковщик-логист':
        return '44';
      case 'Технолог-управляющий':
      case 'Уборщик (0,5 ставки)':
      default:
        return '26';
    }
  }

  bool _isProductionRole(String position) {
    final lower = position.toLowerCase();
    for (final kw
        in widget.simulation.enterprise.preset.productionRoleKeywords) {
      if (lower.contains(kw)) return true;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final enterprise = widget.simulation.enterprise;
    final salary = Money.fromByn(_monthlySalary);
    final employerContributions = salary.percentBp(3460);
    final fullMonthlyCost = salary + employerContributions;
    final oneTimeCost = const Money(30000); // 300 Br за подбор персонала

    // Выход на работу через 7 дней
    final startDate = enterprise.currentDate.addDays(7);

    // Расчёт загрузки мощностей
    // 1. Пекари
    var bakerMinutesNeeded = 0.0;
    for (final p in enterprise.preset.products) {
      final plan = enterprise.productionPlan[p.id] ?? p.dailyProductionPlan;
      bakerMinutesNeeded += plan * p.bakerTimeMinutes;
    }
    final currentBakers = enterprise.employees
        .where((e) => _isProductionRole(e.position))
        .length;
    final currentBakerDailyMinutes = (currentBakers / 2.0) * 11.0 * 60.0;
    final currentBakerUtil = currentBakerDailyMinutes > 0
        ? (bakerMinutesNeeded / currentBakerDailyMinutes * 100).round()
        : 100;

    final newBakers = _isProductionRole(_selectedPosition)
        ? currentBakers + 1
        : currentBakers;
    final newBakerDailyMinutes = (newBakers / 2.0) * 11.0 * 60.0;
    final newBakerUtil = newBakerDailyMinutes > 0
        ? (bakerMinutesNeeded / newBakerDailyMinutes * 100).round()
        : 100;

    // 2. Основное оборудование
    var ovenUnitsNeeded = 0.0;
    for (final p in enterprise.preset.products) {
      final plan = enterprise.productionPlan[p.id] ?? p.dailyProductionPlan;
      ovenUnitsNeeded += plan * p.ovenLoadingUnits;
    }
    final machineCap = enterprise.preset.baseMachineCapacity;
    final ovenUtil = machineCap > 0
        ? (ovenUnitsNeeded / machineCap * 100).round()
        : 0;

    // 3. Прогноз чистой прибыли через compareForecast
    final proposed = [
      HireEmployee(
        date: enterprise.currentDate,
        position: _selectedPosition,
        monthlySalary: salary,
        schedule: _getSchedule(_selectedPosition),
        departmentAccountCode: _getDepartment(_selectedPosition),
      ),
    ];
    final comp = compareForecast(
      simulation: widget.simulation,
      days: calendarMonthForecastDays(enterprise.currentDate),
      proposedDecisions: proposed,
      allowRandomBreakdowns: false,
      normalizePeriodTax: true,
    );

    final hasFreeStaffSlot =
        enterprise.usedStaffSlots < enterprise.maxStaffSlots;

    return AppBottomSheet(
      title: 'Нанять сотрудника',
      subtitle:
          '${enterprise.preset.enterpriseName} · ${formatSimDate(enterprise.currentDate)}',
      primaryActionLabel: hasFreeStaffSlot ? 'Нанять' : 'Нет мест по площади',
      onPrimaryAction: hasFreeStaffSlot
          ? () {
              final simBloc = context.read<SimulationBloc>();
              simBloc.add(
                DecisionSubmitted(
                  HireEmployee(
                    date: enterprise.currentDate,
                    position: _selectedPosition,
                    monthlySalary: salary,
                    schedule: _getSchedule(_selectedPosition),
                    departmentAccountCode: _getDepartment(_selectedPosition),
                  ),
                ),
              );
              Navigator.of(context).pop();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    'Решение о найме сотрудника ($_selectedPosition) принято',
                  ),
                  duration: const Duration(seconds: 2),
                ),
              );
            }
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!hasFreeStaffSlot) ...[
            StatusBanner(
              type: StatusBannerType.warning,
              title:
                  'Достигнут лимит персонала (${enterprise.usedStaffSlots}/${enterprise.maxStaffSlots} чел.)',
              message:
                  'На текущей площади ${enterprise.totalAreaSqm} м² нет свободных рабочих мест. Расширьте аренду, постройте помещение или откройте филиал во вкладке «Развитие».',
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          // Выбор должности
          const Text('Должность', style: AppTextStyles.labelMedium),
          const SizedBox(height: AppSpacing.xs),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.cardBorder),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: _selectedPosition,
                isExpanded: true,
                items: _positions.map((pos) {
                  return DropdownMenuItem<String>(
                    value: pos,
                    child: Text(pos, style: AppTextStyles.bodyLarge),
                  );
                }).toList(),
                onChanged: (newPos) {
                  if (newPos != null && newPos != _selectedPosition) {
                    setState(() {
                      _selectedPosition = newPos;
                      _monthlySalary = _getDefaultSalary(newPos);
                    });
                  }
                },
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),

          // Система оплаты
          const Text('Система оплаты', style: AppTextStyles.labelMedium),
          const SizedBox(height: AppSpacing.xs),
          SegmentedTabs(
            items: const ['Оклад', 'Повременная', 'Сдельная'],
            selectedIndex: _paySystemIndex,
            onSelected: (idx) => setState(() => _paySystemIndex = idx),
          ),
          const SizedBox(height: AppSpacing.md),

          // Оклад и график
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 5,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Оклад за месяц',
                      style: AppTextStyles.labelMedium,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    StepperField(
                      value: _monthlySalary,
                      min: 300,
                      max: 10000,
                      step: 50,
                      unit: 'Br',
                      onChanged: (val) =>
                          setState(() => _monthlySalary = val.toInt()),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                flex: 4,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('График', style: AppTextStyles.labelMedium),
                    const SizedBox(height: AppSpacing.xs),
                    Container(
                      height: 48,
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm,
                      ),
                      alignment: Alignment.centerLeft,
                      decoration: BoxDecoration(
                        color: AppColors.surfaceSubtle,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.cardBorder),
                      ),
                      child: Text(
                        _getSchedule(_selectedPosition),
                        style: AppTextStyles.bodySmall.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          // Предупреждение о МЗП (ECONOMIC_MODEL.md §5.1)
          if (!_selectedPosition.contains('0,5') &&
              salary < enterprise.settings.payroll.minSalary) ...[
            const SizedBox(height: AppSpacing.sm),
            StatusBanner(
              type: StatusBannerType.warning,
              title: 'Ниже МЗП',
              message:
                  'Оклад на полную ставку меньше минимальной зарплаты в РБ (${formatMoney(enterprise.settings.payroll.minSalary)}). По законодательству требуется доплата до МЗП.',
            ),
          ],
          const SizedBox(height: AppSpacing.md),

          // Выход на работу
          Container(
            padding: const EdgeInsets.all(AppSpacing.sm),
            decoration: BoxDecoration(
              color: AppColors.surfaceSubtle,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.cardBorder),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.calendar_today_outlined,
                  size: 20,
                  color: AppColors.primary,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Выход на работу',
                        style: AppTextStyles.labelSmall.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                      Text(
                        'Через 7 дней',
                        style: AppTextStyles.bodySmall.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  formatSimDate(startDate),
                  style: AppTextStyles.bodyMedium.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),

          // Полная стоимость
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.cardBorder),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        'Полная стоимость',
                        style: AppTextStyles.titleMedium.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    Text(
                      '${formatMoney(fullMonthlyCost)}/мес.',
                      style: AppTextStyles.titleMedium.copyWith(
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Оклад ${formatMoney(salary)} + взносы 34,6% (${formatMoney(employerContributions)})',
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.textSecondary,
                      fontSize: 11,
                    ),
                  ),
                ),
                const Divider(height: AppSpacing.md, color: AppColors.divider),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        'Разово · подбор',
                        style: AppTextStyles.bodySmall.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                    Text(
                      formatMoney(oneTimeCost),
                      style: AppTextStyles.bodySmall.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),

          // Эффект за 30 дней
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.cardBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Эффект за 30 дней', style: AppTextStyles.titleMedium),
                    ForecastBadge(),
                  ],
                ),
                Text(
                  'После выхода на работу',
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.textSecondary,
                    fontSize: 11,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        'Загрузка пекарей',
                        style: AppTextStyles.bodyMedium.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                    Text(
                      '$currentBakerUtil% → $newBakerUtil%',
                      style: AppTextStyles.bodyMedium.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        'Загрузка печи',
                        style: AppTextStyles.bodyMedium.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                    Text(
                      '$ovenUtil% → $ovenUtil%',
                      style: AppTextStyles.bodyMedium.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        'Чистая прибыль',
                        style: AppTextStyles.bodyMedium.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                    Text(
                      '${formatMoney(comp.baseline.totalNetProfit)} → ${formatMoney(comp.withDecisions.totalNetProfit)}',
                      style: AppTextStyles.bodyMedium.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Оценка модели, не гарантия',
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.textSecondary,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),

          // Предупреждение (если выпуск ограничен спросом, а не трудом)
          if (_selectedPosition == 'Пекарь' && currentBakerUtil <= 100) ...[
            Container(
              padding: const EdgeInsets.all(AppSpacing.sm),
              decoration: BoxDecoration(
                color: AppColors.warning.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: AppColors.warning.withValues(alpha: 0.4),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.warning_amber_rounded,
                    color: AppColors.warning,
                    size: 20,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      'Выпуск ограничен спросом, а не персоналом: новый пекарь не увеличит продажи.',
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
