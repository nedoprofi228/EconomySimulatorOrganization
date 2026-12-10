import 'package:flutter/material.dart' hide Simulation;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/format/date_format.dart';
import '../../../core/format/money_format.dart';
import '../../../core/layout/breakpoints.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/section_card.dart';
import '../../../engine/calendar.dart';
import '../../../engine/model/game_event.dart';
import '../../../engine/money.dart';
import '../../../engine/reports/cash_reserve.dart';
import '../../../engine/simulation.dart';
import '../../../engine/systems/obligations_calendar.dart';
import '../../simulation/bloc/simulation_bloc.dart';
import '../models/event_forecast.dart';
import '../widgets/desktop_event_modal.dart';
import '../widgets/event_choice_card.dart';
import '../widgets/event_key_figures_card.dart';

/// Экран «Экономическое событие» (макет 04_economic_event).
///
/// Отображает описание внепланового события, важные цифры, варианты выбора
/// с 30-дневным прогнозом финансового эффекта и ссылку на обучающий урок.
class EconomicEventPage extends StatefulWidget {
  final GameEvent? event;

  const EconomicEventPage({this.event, super.key});

  @override
  State<EconomicEventPage> createState() => _EconomicEventPageState();
}

class _EconomicEventPageState extends State<EconomicEventPage> {
  GameEvent? _cachedEvent;
  late String _selectedChoiceId;
  final Map<String, EventChoiceForecast> _forecasts = {};
  EventChoiceForecast? _beforeEventForecast;
  bool _isSubmitting = false;

  static const _lessonTopicNames = {
    'L01': 'Себестоимость',
    'L02': 'Безубыточность',
    'L03': 'Цена и эластичность',
    'L04': 'Основные средства и амортизация',
    'L05': 'Оборотные средства и запасы',
    'L06': 'Производительность и оплата труда',
    'L07': 'Прибыль и рентабельность',
    'L08': 'Ликвидность и кассовый разрыв',
    'L09': 'Инвестиции и окупаемость',
  };

  @override
  void initState() {
    super.initState();
    _cachedEvent = _resolveEvent();
    _selectedChoiceId = _pickInitialChoiceId(_cachedEvent);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _computeForecasts();
    });
  }

  String _pickInitialChoiceId(GameEvent? event) {
    if (event == null || event.choices.isEmpty) return '';
    if (event.defaultChoiceId != null) {
      final defChoice = event.choices
          .where((c) => c.id == event.defaultChoiceId && c.isEnabled)
          .firstOrNull;
      if (defChoice != null) return defChoice.id;
    }
    final firstEnabled = event.choices.where((c) => c.isEnabled).firstOrNull;
    return firstEnabled?.id ?? '';
  }

  GameEvent? _resolveEvent() {
    if (widget.event != null) return widget.event;
    if (_cachedEvent != null) return _cachedEvent;
    final state = context.read<SimulationBloc>().state;
    return state.view?.activeEvent;
  }

  Future<void> _computeForecasts() async {
    final event = _resolveEvent();
    final sim = context.read<SimulationBloc>().simulation;
    if (event == null || sim == null) return;

    // Считаем по одному варианту с уступкой UI-потоку, чтобы клики не зависали
    for (final choice in event.choices) {
      if (!mounted || _isSubmitting) return;
      if (!choice.isEnabled) continue;
      try {
        final forecast = EventForecastHelper.forecastChoice(
          simulation: sim,
          eventId: event.id,
          choiceId: choice.id,
          days: 30,
          previewMode: true,
        );
        if (!mounted || _isSubmitting) return;
        setState(() {
          _forecasts[choice.id] = forecast;
        });
      } catch (_) {
        // Игнорируем ошибки изолированного прогноза
      }
      await Future<void>.delayed(Duration.zero);
    }

    if (!mounted || _isSubmitting) return;
    try {
      _beforeEventForecast = EventForecastHelper.forecastBeforeEvent(
        simulation: sim,
        days: 30,
      );
    } catch (_) {
      // Игнорируем ошибки базового прогноза
    }
  }

  @override
  Widget build(BuildContext context) {
    final event = _resolveEvent();
    if (event != null && _cachedEvent == null) {
      _cachedEvent = event;
      if (_selectedChoiceId.isEmpty) {
        _selectedChoiceId = _pickInitialChoiceId(event);
      }
    }
    final sim = context.watch<SimulationBloc>().simulation;
    final canPop = Navigator.of(context).canPop();

    if (event == null) {
      return PopScope(
        canPop: canPop,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) {
            context.go(AppRoutePaths.home);
          }
        },
        child: Scaffold(
          appBar: AppBar(
            leading: IconButton(
              icon: const Icon(Icons.arrow_back),
              onPressed: () {
                final nav = Navigator.of(context);
                if (nav.canPop()) {
                  nav.pop();
                } else {
                  context.go(AppRoutePaths.simulator);
                }
              },
            ),
            title: const Text('Экономическое событие'),
            actions: const [
              SizedBox(
                width: 1,
                height: 1,
                child: Opacity(
                  opacity: 0.001,
                  child: Text('04_economic_event'),
                ),
              ),
            ],
          ),
          body: Center(
            child: EmptyState(
              icon: Icons.event_available_outlined,
              title: 'Нет активного события',
              description:
                  'Сейчас на предприятии нет активных событий, требующих решения.',
              actionLabel: 'Вернуться на панель',
              onAction: () {
                final nav = Navigator.of(context);
                if (nav.canPop()) {
                  nav.pop();
                } else {
                  context.go(AppRoutePaths.simulator);
                }
              },
            ),
          ),
        ),
      );
    }

    final dateStr = sim != null
        ? formatSimDate(sim.currentDate)
        : '15 апреля 2026';
    final lessonTitle = _lessonTopicNames[event.lessonId] ?? 'Себестоимость';
    final effectiveKeyFigures = _buildEffectiveKeyFigures(event, sim);
    final extraPaymentsCard = _buildCashGapPaymentsCard(event, sim);

    if (isDesktopLayout(context)) {
      return PopScope(
        canPop: canPop,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) {
            context.go(AppRoutePaths.home);
          }
        },
        child: Scaffold(
          backgroundColor: AppColors.scrim,
          body: SafeArea(
            child: DesktopEventModal(
              event: event,
              simulation: sim,
              dateStr: dateStr,
              categoryBadge: _formatCategoryBadge(event),
              banner: _buildEventBanner(event, includeTextLabels: false),
              lessonTitle: lessonTitle,
              forecasts: _forecasts,
              selectedChoiceId: _selectedChoiceId,
              isSubmitting: _isSubmitting,
              keyFiguresOverride: effectiveKeyFigures,
              extraLeftSection: extraPaymentsCard,
              onSelectChoice: (choiceId) {
                setState(() {
                  _selectedChoiceId = choiceId;
                });
              },
              onApplyDecision:
                  !_isSubmitting && _selectedChoiceId.isNotEmpty && sim != null
                  ? () => _applyDecision(context, event, sim)
                  : null,
            ),
          ),
        ),
      );
    }

    return PopScope(
      canPop: canPop,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          context.go(AppRoutePaths.home);
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () {
              final nav = Navigator.of(context);
              if (nav.canPop()) {
                nav.pop();
              } else {
                context.go(AppRoutePaths.simulator);
              }
            },
          ),
          title: const Text(
            'Экономическое событие',
            style: AppTextStyles.titleLarge,
          ),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(32.0),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.xs,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Чип «Время на паузе» (макет 04)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                      vertical: 2.0,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.warningLight,
                      borderRadius: BorderRadius.circular(AppSpacing.radiusXs),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.pause_rounded,
                          size: 14,
                          color: AppColors.warningDark,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Время на паузе',
                          style: AppTextStyles.bodySmall.copyWith(
                            color: AppColors.warningDark,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Flexible(
                    child: Text(
                      dateStr,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.end,
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: AppSpacing.screenPadding,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // 1. Иллюстрационный баннер категории события
                      _buildEventBanner(event),
                      const SizedBox(height: AppSpacing.md),

                      // 2. Название и описание события
                      Text(
                        event.title,
                        style: AppTextStyles.headlineMedium.copyWith(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        event.description,
                        style: AppTextStyles.bodyMedium.copyWith(
                          color: AppColors.textSecondary,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),

                      // 3. Карточка «Важные цифры»
                      if (effectiveKeyFigures != null &&
                          effectiveKeyFigures.isNotEmpty) ...[
                        EventKeyFiguresCard(keyFigures: effectiveKeyFigures),
                        const SizedBox(height: AppSpacing.md),
                      ],
                      if (extraPaymentsCard != null) ...[
                        extraPaymentsCard,
                        const SizedBox(height: AppSpacing.md),
                      ],

                      // 4. Секция «Выберите действие»
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Выберите действие',
                              style: AppTextStyles.titleMedium,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          Flexible(
                            child: Text(
                              'Прогноз на 30 дней',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.end,
                              style: AppTextStyles.bodySmall.copyWith(
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.sm),

                      for (final choice in event.choices) ...[
                        EventChoiceCard(
                          choice: choice,
                          isSelected: _selectedChoiceId == choice.id,
                          forecast: _forecasts[choice.id],
                          defaultForecast:
                              event.defaultChoiceId != null &&
                                  choice.id != event.defaultChoiceId
                              ? _forecasts[event.defaultChoiceId]
                              : null,
                          uncertainForecasts:
                              sim
                                  ?.enterprise
                                  .settings
                                  .realism
                                  .uncertainEventForecasts ??
                              false,
                          onTap: () {
                            if (!choice.isEnabled || _isSubmitting) return;
                            setState(() {
                              _selectedChoiceId = choice.id;
                            });
                          },
                        ),
                        const SizedBox(height: AppSpacing.sm),
                      ],
                      if (sim
                              ?.enterprise
                              .settings
                              .realism
                              .uncertainEventForecasts ??
                          false) ...[
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          'Вилка ±15% (оценка до 50 Br) · возможны рыночные колебания',
                          style: AppTextStyles.labelSmall.copyWith(
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],

                      const SizedBox(height: AppSpacing.sm),

                      // 5. Кнопка «Разобраться в теме» (без обрезки на узких экранах)
                      Center(
                        child: TextButton(
                          onPressed: () => _showLessonInfoSheet(
                            context,
                            event.lessonId ?? 'L01',
                            lessonTitle,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Flexible(
                                child: Text(
                                  'Разобраться в теме: $lessonTitle',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.center,
                                  style: AppTextStyles.bodyMedium.copyWith(
                                    color: AppColors.primary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 4),
                              const Icon(
                                Icons.chevron_right_rounded,
                                size: 18,
                                color: AppColors.primary,
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                    ],
                  ),
                ),
              ),

              // Фиксированная нижняя кнопка «Принять решение»
              Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: const BoxDecoration(
                  color: AppColors.surface,
                  border: Border(
                    top: BorderSide(color: AppColors.cardBorder, width: 1),
                  ),
                ),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: AppColors.textOnPrimary,
                      elevation: 0,
                    ),
                    onPressed:
                        !_isSubmitting &&
                            _selectedChoiceId.isNotEmpty &&
                            sim != null
                        ? () => _applyDecision(context, event, sim)
                        : null,
                    icon: const Icon(
                      Icons.check_rounded,
                      color: AppColors.textOnPrimary,
                    ),
                    label: Text(
                      'Принять решение',
                      style: AppTextStyles.titleMedium.copyWith(
                        color: AppColors.textOnPrimary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEventBanner(GameEvent event, {bool includeTextLabels = true}) {
    IconData icon;
    Color gradientStart;
    Color gradientEnd;

    switch (event.category) {
      case 'supply':
        icon = Icons.inventory_2_outlined;
        gradientStart = AppColors.eventSupplyStart;
        gradientEnd = AppColors.eventSupplyEnd;
      case 'equipment':
        icon = Icons.precision_manufacturing_outlined;
        gradientStart = AppColors.eventEquipmentStart;
        gradientEnd = AppColors.eventEquipmentEnd;
      case 'staff':
        icon = Icons.group_outlined;
        gradientStart = AppColors.eventStaffStart;
        gradientEnd = AppColors.eventStaffEnd;
      case 'finance':
      case 'tariff':
        icon = Icons.account_balance_outlined;
        gradientStart = AppColors.eventFinanceStart;
        gradientEnd = AppColors.eventFinanceEnd;
      case 'demand':
      case 'calendar':
      default:
        icon = Icons.trending_up_rounded;
        gradientStart = AppColors.primary;
        gradientEnd = AppColors.primaryDark;
    }

    return Container(
      height: includeTextLabels ? 108 : 96,
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        gradient: LinearGradient(
          colors: [gradientStart, gradientEnd],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -15,
            bottom: -15,
            child: Icon(icon, size: 130, color: Colors.white.withAlpha(40)),
          ),
          if (includeTextLabels)
            Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.sm,
                          vertical: 2.0,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withAlpha(60),
                          borderRadius: BorderRadius.circular(
                            AppSpacing.radiusXs,
                          ),
                        ),
                        child: Text(
                          _formatCategoryBadge(event),
                          style: AppTextStyles.labelSmall.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      Icon(icon, color: Colors.white, size: 28),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          event.title,
                          style: AppTextStyles.titleMedium.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            )
          else
            Center(
              child: Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: Colors.white.withAlpha(35),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: Colors.white, size: 36),
              ),
            ),
        ],
      ),
    );
  }

  void _applyDecision(BuildContext context, GameEvent event, Simulation sim) {
    if (_isSubmitting) return;
    final selectedChoice = event.choices
        .where((c) => c.id == _selectedChoiceId && c.isEnabled)
        .firstOrNull;
    if (selectedChoice == null) return;

    setState(() {
      _isSubmitting = true;
    });

    // 1. Рассчитываем сравнительный отчёт для экрана 05 (с переиспользованием готовых прогнозов)
    EventComparisonResult comparison;
    try {
      comparison = EventForecastHelper.computeComparison(
        simulation: sim,
        event: event,
        selectedChoiceId: _selectedChoiceId,
        days: 30,
        precomputedForecasts: _forecasts,
        precomputedBeforeEvent: _beforeEventForecast,
      );
    } catch (_) {
      final fallback = EventChoiceForecast(
        choiceId: _selectedChoiceId,
        revenueNet: Money.zero,
        rawMaterialsCost: Money.zero,
        otherExpenses: Money.zero,
        incomeTax: Money.zero,
        netProfit: Money.zero,
        endCash: sim.enterprise.totalCash,
        bankruptcyOccurred: false,
      );
      comparison = EventComparisonResult(
        event: event,
        selectedChoiceId: _selectedChoiceId,
        beforeEvent: _beforeEventForecast ?? fallback,
        withoutDecision:
            _forecasts[event.defaultChoiceId ?? _selectedChoiceId] ?? fallback,
        withDecision: _forecasts[_selectedChoiceId] ?? fallback,
      );
    }

    // 2. Отправляем действие в SimulationBloc (оставляем на паузе до закрытия экрана результата)
    context.read<SimulationBloc>().add(
      EventChoiceSelected(event.id, _selectedChoiceId, pauseForReview: true),
    );

    // 3. Открываем экран результата решения (05_decision_result)
    context.pushReplacement(AppRoutePaths.decisionResult, extra: comparison);
  }

  String _formatCategoryBadge(GameEvent event) {
    final raw = (event.category ?? event.severity ?? '').toLowerCase().trim();
    switch (raw) {
      case 'opportunity':
        return 'Возможность';
      case 'risk':
      case 'warning':
        return 'Риск';
      case 'crisis':
      case 'critical':
        return 'Кризис';
      case 'market':
      case 'demand':
        return 'Рынок';
      case 'tax':
      case 'taxes':
        return 'Налоги';
      case 'staff':
        return 'Персонал';
      case 'equipment':
        return 'Оборудование';
      case 'supply':
        return 'Снабжение';
      case 'finance':
        return 'Финансы';
      case 'tariff':
        return 'Тарифы';
      case 'calendar':
        return 'Календарь';
      case 'info':
        return 'Информация';
      default:
        return raw.isNotEmpty ? raw.toUpperCase() : 'СОБЫТИЕ';
    }
  }

  Map<String, String>? _buildEffectiveKeyFigures(
    GameEvent event,
    Simulation? sim,
  ) {
    if (sim == null || event.id != 'E10_cash_gap') {
      return event.keyFigures;
    }
    final ent = sim.enterprise;
    final reserve = computeCashReserve(ent);
    final gapForecast = ObligationsCalendar.computeForecast(
      ent,
      horizonDays: 7,
      forCashForecast: true,
    );
    final freeSign = reserve.freeCash < Money.zero ? '−' : '';
    final map = <String, String>{
      'Деньги на счёте и в кассе': formatMoney(reserve.totalCash),
      'Свободные деньги сейчас':
          '$freeSign${formatMoney(reserve.freeCash.abs())}',
    };
    if (gapForecast.firstShortfallDayIndex != null) {
      final gapDate = ent.currentDate.addDays(
        gapForecast.firstShortfallDayIndex!,
      );
      map['Дата вероятного разрыва'] = formatSimDateShort(gapDate);
      map['Ожидаемый дефицит (7 дн.)'] =
          '−${formatMoney(gapForecast.maximumShortfall)}';
    } else {
      map['Горизонт разрыва'] = '7 дней';
    }
    return map;
  }

  Widget? _buildCashGapPaymentsCard(GameEvent event, Simulation? sim) {
    if (sim == null || event.id != 'E10_cash_gap') return null;
    final ent = sim.enterprise;
    final items =
        <({SimDate date, String title, Money amount, bool overdue})>[];
    final seenIds = <String>{};

    for (final ob in ent.obligations) {
      if (!ob.isFullyPaid) {
        items.add((
          date: ob.dueDate,
          title: ob.description,
          amount: ob.remainingAmount,
          overdue: ob.isOverdue || ob.dueDate < ent.currentDate,
        ));
        seenIds.add(ob.id);
      }
    }

    for (var d = 0; d <= 7; d++) {
      final targetDate = ent.currentDate.addDays(d);
      final scheduled = ObligationsCalendar.getScheduledObligationsForDate(
        ent,
        targetDate,
        forCashForecast: true,
      );
      for (final ob in scheduled) {
        if (!seenIds.contains(ob.id)) {
          items.add((
            date: ob.dueDate,
            title: ob.description,
            amount: ob.originalAmount,
            overdue: false,
          ));
          seenIds.add(ob.id);
        }
      }
    }

    items.sort((a, b) => a.date.compareTo(b.date));
    final visible = items.take(4).toList();
    if (visible.isEmpty) return null;

    return SectionCard(
      key: const Key('event_cash_gap_payments_card'),
      title: 'Платежи в ближайшие 7 дней',
      child: Column(
        children: [
          for (var i = 0; i < visible.length; i++) ...[
            if (i > 0)
              const Divider(
                color: AppColors.divider,
                height: AppSpacing.md,
                thickness: 1,
              ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(
                children: [
                  SizedBox(
                    width: 52,
                    child: Text(
                      visible[i].overdue
                          ? 'Проср.'
                          : formatSimDateShort(visible[i].date),
                      style: AppTextStyles.tabularSmall.copyWith(
                        fontWeight: FontWeight.w600,
                        color: visible[i].overdue
                            ? AppColors.danger
                            : AppColors.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      visible[i].title,
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.textPrimary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Text(
                    formatMoney(visible[i].amount, showKopecks: false),
                    style: AppTextStyles.tabularMedium.copyWith(
                      color: visible[i].overdue
                          ? AppColors.danger
                          : AppColors.textPrimary,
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

  void _showLessonInfoSheet(
    BuildContext context,
    String lessonId,
    String title,
  ) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppSpacing.radiusLg),
        ),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Урок: $title', style: AppTextStyles.titleLarge),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.of(ctx).pop(),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'В данном событии проверяется понимание темы «$title» ($lessonId). '
                'В экономической книге вы найдёте детальные формулы, калькуляцию затрат '
                'и примеры расчёта для обоснования выбора.',
                style: AppTextStyles.bodyMedium.copyWith(
                  color: AppColors.textSecondary,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    final router = GoRouter.maybeOf(context);
                    if (router != null) {
                      router.go('/book/lesson?id=$lessonId');
                    }
                  },
                  icon: const Icon(Icons.menu_book_outlined),
                  label: const Text('Перейти в книгу'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
