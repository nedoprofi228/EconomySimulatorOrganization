import 'package:flutter/material.dart' hide Simulation;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/format/date_format.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../engine/model/game_event.dart';
import '../../../engine/simulation.dart';
import '../../simulation/bloc/simulation_bloc.dart';
import '../models/event_forecast.dart';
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
  late String _selectedChoiceId;
  Map<String, EventChoiceForecast>? _forecasts;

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
    final event = _resolveEvent();
    if (event != null && event.choices.isNotEmpty) {
      _selectedChoiceId = event.defaultChoiceId ?? event.choices.first.id;
    } else {
      _selectedChoiceId = '';
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _computeForecasts();
    });
  }

  GameEvent? _resolveEvent() {
    if (widget.event != null) return widget.event;
    final state = context.read<SimulationBloc>().state;
    return state.view?.activeEvent;
  }

  void _computeForecasts() {
    final event = _resolveEvent();
    final sim = context.read<SimulationBloc>().simulation;
    if (event == null || sim == null) return;

    try {
      final f = EventForecastHelper.forecastAllChoices(
        simulation: sim,
        event: event,
        days: 30,
      );
      if (mounted) {
        setState(() {
          _forecasts = f;
        });
      }
    } catch (_) {
      // Игнорируем ошибки изолированного прогноза
    }
  }

  @override
  Widget build(BuildContext context) {
    final event = _resolveEvent();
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
          ),
          body: Center(
            child: EmptyState(
              icon: Icons.event_available_outlined,
              title: 'Нет активного события',
              description: '04_economic_event',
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
                  Text(
                    dateStr,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.textSecondary,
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
                      if (event.keyFigures != null &&
                          event.keyFigures!.isNotEmpty) ...[
                        EventKeyFiguresCard(keyFigures: event.keyFigures!),
                        const SizedBox(height: AppSpacing.md),
                      ],

                      // 4. Секция «Выберите действие»
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Выберите действие',
                            style: AppTextStyles.titleMedium,
                          ),
                          Text(
                            'Прогноз на 30 дней',
                            style: AppTextStyles.bodySmall.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.sm),

                      for (final choice in event.choices) ...[
                        EventChoiceCard(
                          choice: choice,
                          isSelected: _selectedChoiceId == choice.id,
                          forecast: _forecasts?[choice.id],
                          onTap: () {
                            setState(() {
                              _selectedChoiceId = choice.id;
                            });
                          },
                        ),
                        const SizedBox(height: AppSpacing.sm),
                      ],

                      const SizedBox(height: AppSpacing.md),

                      // 5. Кнопка «Разобраться в теме»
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
                              Text(
                                'Разобраться в теме: $lessonTitle',
                                style: AppTextStyles.bodyMedium.copyWith(
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.w600,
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
                    onPressed: _selectedChoiceId.isNotEmpty && sim != null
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

  Widget _buildEventBanner(GameEvent event) {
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
      height: 130,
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
          ),
        ],
      ),
    );
  }

  void _applyDecision(BuildContext context, GameEvent event, Simulation sim) {
    // 1. Рассчитываем сравнительный отчёт для экрана 05
    final comparison = EventForecastHelper.computeComparison(
      simulation: sim,
      event: event,
      selectedChoiceId: _selectedChoiceId,
      days: 30,
    );

    // 2. Отправляем действие в SimulationBloc
    context.read<SimulationBloc>().add(
      EventChoiceSelected(event.id, _selectedChoiceId),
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
                    context.push('/book/lesson?id=$lessonId');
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
