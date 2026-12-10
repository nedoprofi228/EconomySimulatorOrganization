import 'package:flutter/material.dart' hide Simulation;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/format/date_format.dart';
import '../../../core/format/money_format.dart';
import '../../../core/layout/breakpoints.dart';
import '../../../core/widgets/chip_tabs.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/forecast_badge.dart';
import '../../../core/widgets/kpi_card.dart';
import '../../../core/widgets/page_header.dart';
import '../../../core/widgets/section_card.dart';
import '../../../core/widgets/status_banner.dart';
import '../../../core/widgets/value_row.dart';
import '../../../engine/calendar.dart';
import '../../../engine/formulas/liquidity.dart';
import '../../../engine/model/enterprise.dart';
import '../../../engine/model/obligation.dart';
import '../../../engine/money.dart';
import '../../../engine/simulation.dart';
import '../../../engine/systems/obligations_calendar.dart';
import '../../simulation/bloc/simulation_bloc.dart';
import '../widgets/payment_detail_sheet.dart';
import '../widgets/payment_obligation_card.dart';

const List<String> _russianWeekdays = [
  'понедельник',
  'вторник',
  'среда',
  'четверг',
  'пятница',
  'суббота',
  'воскресенье',
];

/// Экран «Календарь платежей» (макет N04_payment_calendar).
class PaymentCalendarPage extends StatefulWidget {
  final bool embedded;

  const PaymentCalendarPage({super.key, this.embedded = false});

  @override
  State<PaymentCalendarPage> createState() => _PaymentCalendarPageState();
}

class _PaymentCalendarPageState extends State<PaymentCalendarPage> {
  int? _selectedYear;
  int? _selectedMonth;
  int _selectedFilterIndex = 0;

  static const List<String> _filters = [
    'Все',
    'Зарплата и налоги',
    'Аренда и услуги',
    'Кредит',
    'Поставщики',
  ];

  @override
  Widget build(BuildContext context) {
    final simBloc = context.watch<SimulationBloc>();
    final enterprise =
        simBloc.simulation?.enterprise ??
        Simulation.fromPreset(seed: 42).enterprise;

    final curDate = enterprise.currentDate;
    final year = _selectedYear ?? curDate.year;
    final month = _selectedMonth ?? curDate.month;
    final displayDate = SimDate(year, month, 1);
    final isCurrentMonth = curDate.year == year && curDate.month == month;

    // Расчёт обязательств за выбранный месяц
    final allMonthItems = _buildMonthItems(enterprise, year, month);
    final filteredItems = _filterItems(allMonthItems);

    // Расчёт итогов по месяцу
    var totalMonthAmount = Money.zero;
    var paidMonthAmount = Money.zero;
    for (final item in allMonthItems) {
      totalMonthAmount = totalMonthAmount + item.obligation.originalAmount;
      if (item.status == PaymentCalendarStatus.paid) {
        paidMonthAmount = paidMonthAmount + item.obligation.originalAmount;
      }
    }
    final remainingMonthAmount = totalMonthAmount > paidMonthAmount
        ? totalMonthAmount - paidMonthAmount
        : Money.zero;

    // 30-дневный прогноз кассовых разрывов (F214)
    final forecast = ObligationsCalendar.computeForecast(
      enterprise,
      horizonDays: 30,
    );

    // Проверка наличия просроченных обязательств
    final overdueList = enterprise.obligations
        .where((Obligation o) => !o.isFullyPaid && o.isOverdue)
        .toList();
    var totalOverdue = Money.zero;
    var totalPenalties = Money.zero;
    for (final o in overdueList) {
      totalOverdue = totalOverdue + o.remainingAmount;
      totalPenalties = totalPenalties + o.accumulatedPenalty;
    }

    final listView = ListView(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.sm,
      ),
      children: [
        // 1. Прогноз ликвидности на 30 дней (F214)
        _buildLiquidityForecastCard(enterprise, forecast),
        const SizedBox(height: AppSpacing.md),

        // 2. Предупреждение о просрочке (если есть)
        if (overdueList.isNotEmpty) ...[
          StatusBanner(
            type: StatusBannerType.danger,
            title: 'Внимание: есть просроченная задолженность!',
            message:
                'Просрочено ${overdueList.length} платежей на сумму ${formatMoney(totalOverdue)}. '
                'Накопленная пеня: ${formatMoney(totalPenalties)}. '
                'Погасите задолженность для предотвращения банкротства (§9).',
          ),
          const SizedBox(height: AppSpacing.md),
        ],

        // 3. Панель переключения месяца
        _buildMonthNavigator(curDate, displayDate, isCurrentMonth),
        const SizedBox(height: AppSpacing.md),

        // 4. Сводные KPI за выбранный месяц
        _buildKpiSummaryRow(
          availableCash: enterprise.availableCash,
          totalMonth: totalMonthAmount,
          paidMonth: paidMonthAmount,
          remainingMonth: remainingMonthAmount,
        ),
        const SizedBox(height: AppSpacing.md),

        // 5. Вкладки фильтрации обязательств
        ChipTabs(
          items: _filters,
          selectedIndex: _selectedFilterIndex,
          onSelected: (idx) => setState(() => _selectedFilterIndex = idx),
        ),
        const SizedBox(height: AppSpacing.md),

        // 6. Список обязательств с группировкой по дням месяца
        if (filteredItems.isEmpty)
          const EmptyState(
            icon: Icons.event_available,
            title: 'Нет платежей',
            message:
                'В выбранной категории нет обязательств на указанный месяц.',
          )
        else
          ..._buildGroupedDays(context, filteredItems, year, month),

        const SizedBox(height: AppSpacing.lg),

        // 7. Обучающая справка по календарю и нормам РБ
        _buildEducationalSection(),
        const SizedBox(height: AppSpacing.xl),
      ],
    );
    final body = SafeArea(
      child: isDesktopLayout(context)
          ? Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1120),
                child: listView,
              ),
            )
          : listView,
    );
    if (widget.embedded) return body;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: PageHeader(
        title: 'Календарь платежей',
        subtitle:
            '${enterprise.preset.enterpriseName} · ${formatSimDate(curDate)}',
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: const Icon(
                Icons.help_outline_rounded,
                size: 20,
                color: AppColors.primary,
              ),
              tooltip: 'Открыть урок',
              onPressed: () => context.push('/book/lesson?id=L08'),
            ),
            const SizedBox(
              width: 1,
              height: 1,
              child: Opacity(
                opacity: 0.001,
                child: Text('N04_payment_calendar'),
              ),
            ),
          ],
        ),
      ),
      body: body,
    );
  }

  /// Карточка прогноза ликвидности и кассовых разрывов (F214).
  Widget _buildLiquidityForecastCard(
    Enterprise enterprise,
    CashGapForecast forecast,
  ) {
    final hasShortfall = forecast.hasShortfall;
    final maxShortfall = forecast.maximumShortfall;
    final lowestBal = forecast.lowestBalance;
    final firstDay = forecast.firstShortfallDayIndex;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppSpacing.borderRadiusMd,
        border: Border.all(
          color: hasShortfall ? AppColors.danger : AppColors.cardBorder,
          width: hasShortfall ? 1.5 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    Icon(
                      hasShortfall
                          ? Icons.warning_amber_rounded
                          : Icons.verified_outlined,
                      color: hasShortfall
                          ? AppColors.danger
                          : AppColors.primary,
                      size: 20,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Flexible(
                      child: Text(
                        'Прогноз ликвидности на 30 дней',
                        style: AppTextStyles.titleSmall.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              const ForecastBadge.forecast(isCompact: true),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          if (hasShortfall)
            Text(
              'Внимание: прогнозируется кассовый разрыв через ${firstDay ?? 0} дн. '
              '(${formatSimDate(enterprise.currentDate.addDays(firstDay ?? 0))}) '
              'на сумму ${formatMoney(maxShortfall)}. Минимальный остаток: ${formatMoney(lowestBal)}.',
              style: AppTextStyles.bodyMedium.copyWith(
                color: AppColors.danger,
                fontWeight: FontWeight.w500,
              ),
            )
          else
            Text(
              'Кассовых разрывов не ожидается. Обязательства покрываются плановыми поступлениями. '
              'Минимальный прогнозируемый остаток на сч. 51: ${formatMoney(lowestBal)}.',
              style: AppTextStyles.bodyMedium.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
        ],
      ),
    );
  }

  /// Навигатор между месяцами.
  Widget _buildMonthNavigator(
    SimDate curDate,
    SimDate displayDate,
    bool isCurrentMonth,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: AppColors.surfaceSubtle,
        borderRadius: AppSpacing.borderRadiusMd,
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(
            icon: const Icon(Icons.chevron_left),
            tooltip: 'Предыдущий месяц',
            onPressed: () {
              setState(() {
                final curY = _selectedYear ?? curDate.year;
                final curM = _selectedMonth ?? curDate.month;
                if (curM == 1) {
                  _selectedMonth = 12;
                  _selectedYear = curY - 1;
                } else {
                  _selectedMonth = curM - 1;
                  _selectedYear = curY;
                }
              });
            },
          ),
          Column(
            children: [
              Text(
                formatSimMonthYear(displayDate),
                style: AppTextStyles.titleMedium.copyWith(
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              if (!isCurrentMonth)
                GestureDetector(
                  onTap: () {
                    setState(() {
                      _selectedYear = curDate.year;
                      _selectedMonth = curDate.month;
                    });
                  },
                  child: Text(
                    'К текущему месяцу',
                    style: AppTextStyles.labelSmall.copyWith(
                      color: AppColors.primary,
                      decoration: TextDecoration.underline,
                    ),
                  ),
                ),
            ],
          ),
          IconButton(
            icon: const Icon(Icons.chevron_right),
            tooltip: 'Следующий месяц',
            onPressed: () {
              setState(() {
                final curY = _selectedYear ?? curDate.year;
                final curM = _selectedMonth ?? curDate.month;
                if (curM == 12) {
                  _selectedMonth = 1;
                  _selectedYear = curY + 1;
                } else {
                  _selectedMonth = curM + 1;
                  _selectedYear = curY;
                }
              });
            },
          ),
        ],
      ),
    );
  }

  /// 4 KPI карточки за месяц.
  Widget _buildKpiSummaryRow({
    required Money availableCash,
    required Money totalMonth,
    required Money paidMonth,
    required Money remainingMonth,
  }) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: KpiCard(
                title: 'На счёте 51',
                value: formatMoney(availableCash),
                subtitle: 'Доступно в банке',
                icon: Icons.account_balance_wallet_outlined,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: KpiCard(
                title: 'Всего к оплате',
                value: formatMoney(totalMonth),
                subtitle: 'План за месяц',
                icon: Icons.calendar_month_outlined,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: [
            Expanded(
              child: KpiCard(
                title: 'Оплачено',
                value: formatMoney(paidMonth),
                subtitle: 'Фактически списано',
                icon: Icons.check_circle_outline,
                status: KpiStatus.positive,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: KpiCard(
                title: 'Осталось оплатить',
                value: formatMoney(remainingMonth),
                subtitle: 'Ожидает списания',
                icon: Icons.pending_actions_outlined,
              ),
            ),
          ],
        ),
      ],
    );
  }

  /// Группировка списка обязательств по дням месяца.
  List<Widget> _buildGroupedDays(
    BuildContext context,
    List<CalendarPaymentMeta> items,
    int year,
    int month,
  ) {
    final widgets = <Widget>[];

    // Группируем по дню месяца
    final dayGroups = <int, List<CalendarPaymentMeta>>{};
    for (final item in items) {
      final day = item.obligation.dueDate.day;
      dayGroups.putIfAbsent(day, () => []).add(item);
    }

    final sortedDays = dayGroups.keys.toList()..sort();

    for (final day in sortedDays) {
      final dayItems = dayGroups[day]!;
      final date = SimDate(year, month, day);
      final weekdayIndex = date.dayOfWeek - 1;
      final weekdayName =
          (weekdayIndex >= 0 && weekdayIndex < _russianWeekdays.length)
          ? _russianWeekdays[weekdayIndex]
          : '';

      var dayTotal = Money.zero;
      for (final it in dayItems) {
        dayTotal = dayTotal + it.obligation.originalAmount;
      }

      widgets.add(
        Padding(
          padding: const EdgeInsets.only(
            top: AppSpacing.md,
            bottom: AppSpacing.xs,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      decoration: const BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: AppSpacing.borderRadiusSm,
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        '$day',
                        style: AppTextStyles.titleSmall.copyWith(
                          color: AppColors.textOnPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Flexible(
                      child: Text(
                        '${formatSimDate(date)}, $weekdayName',
                        style: AppTextStyles.titleSmall.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(
                formatMoney(dayTotal),
                style: AppTextStyles.titleSmall.copyWith(
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      );

      for (final item in dayItems) {
        widgets.add(
          PaymentObligationCard(
            meta: item,
            onTap: () {
              showModalBottomSheet<void>(
                context: context,
                isScrollControlled: true,
                backgroundColor: Colors.transparent,
                builder: (ctx) => PaymentDetailSheet(meta: item),
              );
            },
          ),
        );
      }
    }

    return widgets;
  }

  /// Обучающая секция по финансовой дисциплине и законодательству РБ.
  Widget _buildEducationalSection() {
    return const SectionCard(
      title: 'Справка: Платёжная дисциплина и кассовые разрывы (F214)',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ValueRow(
            label: '1-я очередь списания',
            value: 'Заработная плата в пределах норм (ст. 73 ТК РБ)',
          ),
          ValueRow(
            label: '2-я очередь списания',
            value: 'Платежи в бюджет: налоги и взносы в ФСЗН',
          ),
          ValueRow(
            label: '3-я очередь списания',
            value: 'Банковский кредит и проценты (сч. 67, 91)',
          ),
          ValueRow(
            label: '4-я очередь списания',
            value: 'Аренда, коммуналка и поставщики сырья (сч. 60, 76)',
          ),
          SizedBox(height: AppSpacing.sm),
          Text(
            'Начисление пени: при задержке обязательных платежей ежедневно начисляется пеня '
            'в размере 1/360 ставки рефинансирования НБРБ (Дт 91.Прочие расходы Кт 76).\n'
            'Финансовый крах (§9): если просрочка по обязательным платежам превышает 90 дней, '
            'а сумма долга превышает 10 000 Br при отсутствии финансирования, наступает банкротство предприятия.',
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  /// Построение списка обязательств для выбранного месяца.
  List<CalendarPaymentMeta> _buildMonthItems(
    Enterprise enterprise,
    int year,
    int month,
  ) {
    final items = <CalendarPaymentMeta>[];
    final daysCount = SimDate(year, month, 1).daysInMonth;

    for (var d = 1; d <= daysCount; d++) {
      final date = SimDate(year, month, d);
      final scheduled = ObligationsCalendar.getScheduledObligationsForDate(
        enterprise,
        date,
      );

      for (final ob in scheduled) {
        Obligation effectiveOb = ob;
        PaymentCalendarStatus status;

        final matchedInEnterprise = enterprise.obligations
            .where((Obligation o) => o.id == ob.id)
            .firstOrNull;

        if (matchedInEnterprise != null) {
          effectiveOb = matchedInEnterprise;
          if (matchedInEnterprise.isFullyPaid) {
            status = PaymentCalendarStatus.paid;
          } else if (matchedInEnterprise.isOverdue) {
            status = PaymentCalendarStatus.overdue;
          } else if (date == enterprise.currentDate) {
            status = PaymentCalendarStatus.today;
          } else if (date < enterprise.currentDate) {
            status = PaymentCalendarStatus.overdue;
          } else {
            status = PaymentCalendarStatus.scheduled;
          }
        } else {
          if (date < enterprise.currentDate) {
            // В прошлом и нет записи о просрочке — списано автоматически
            status = PaymentCalendarStatus.paid;
          } else if (date == enterprise.currentDate) {
            status = PaymentCalendarStatus.today;
          } else {
            status = PaymentCalendarStatus.scheduled;
          }
        }

        items.add(
          CalendarPaymentMeta.fromObligation(effectiveOb, status: status),
        );
      }

      // Дополнительно учитываем разовые/налоговые обязательства из enterprise.obligations
      for (final ob in enterprise.obligations) {
        if (ob.dueDate == date && !scheduled.any((s) => s.id == ob.id)) {
          PaymentCalendarStatus status;
          if (ob.isFullyPaid) {
            status = PaymentCalendarStatus.paid;
          } else if (ob.isOverdue || date < enterprise.currentDate) {
            status = PaymentCalendarStatus.overdue;
          } else if (date == enterprise.currentDate) {
            status = PaymentCalendarStatus.today;
          } else {
            status = PaymentCalendarStatus.scheduled;
          }
          items.add(CalendarPaymentMeta.fromObligation(ob, status: status));
        }
      }
    }

    return items;
  }

  /// Фильтрация списка обязательств по категориям.
  List<CalendarPaymentMeta> _filterItems(List<CalendarPaymentMeta> allItems) {
    switch (_selectedFilterIndex) {
      case 1:
        return allItems.where((i) => i.categoryGroup == 'staff_tax').toList();
      case 2:
        return allItems
            .where((i) => i.categoryGroup == 'rent_services')
            .toList();
      case 3:
        return allItems.where((i) => i.categoryGroup == 'loan').toList();
      case 4:
        return allItems.where((i) => i.categoryGroup == 'suppliers').toList();
      case 0:
      default:
        return allItems;
    }
  }
}
