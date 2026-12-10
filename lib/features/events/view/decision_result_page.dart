import 'dart:math' as math;

import 'package:flutter/material.dart';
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
import '../../../core/widgets/status_banner.dart';
import '../../../engine/money.dart';
import '../../simulation/bloc/simulation_bloc.dart';
import '../models/event_forecast.dart';
import '../widgets/decision_comparison_table.dart';
import '../widgets/lesson_side_sheet.dart';

/// Экран «Результат решения» (макет 05_decision_result).
///
/// Отображает трёхколоночное сравнение финансовых показателей (До события / Без решения /
/// Ваше решение) на горизонте 30 дней, краткосрочные и долгосрочные последствия,
/// расшифровку формулы расчёта прибыли и кнопки перехода к симуляции или книге.
class DecisionResultPage extends StatefulWidget {
  final EventComparisonResult? result;

  const DecisionResultPage({this.result, super.key});

  @override
  State<DecisionResultPage> createState() => _DecisionResultPageState();
}

class _DecisionResultPageState extends State<DecisionResultPage> {
  bool _isFormulaExpanded = true;
  bool _lessonSheetOpen = false;

  @override
  Widget build(BuildContext context) {
    final comparison = _resolveComparison(context);
    final sim = context.watch<SimulationBloc>().simulation;

    if (comparison == null) {
      return Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () => context.pop(),
          ),
          title: const Text('Результат решения'),
        ),
        body: Center(
          child: EmptyState(
            icon: Icons.analytics_outlined,
            title: 'Нет данных о решении',
            description: 'Информация о последнем решении ещё не сформирована.',
            actionLabel: 'Вернуться на панель',
            onAction: () => context.go(AppRoutePaths.simulator),
          ),
        ),
      );
    }

    final dateStr = sim != null
        ? formatSimDate(sim.currentDate)
        : '15 апреля 2026';

    final event = comparison.event;
    final choice = event.choices.isEmpty
        ? null
        : event.choices.firstWhere(
            (c) => c.id == comparison.selectedChoiceId,
            orElse: () => event.choices.first,
          );

    final withDec = comparison.withDecision;
    final deltaVsDefault = comparison.deltaVsDefaultNetProfit;

    // Текст баннера влияния на прибыль
    final impactText = _buildImpactText(deltaVsDefault);

    // Текст краткосрочного эффекта с разбором причин
    final shortTermText = _buildShortTermText(comparison);

    // Текст долгосрочного эффекта (с поправкой на отказ вероятностного варианта)
    final longTermText = _buildLongTermText(comparison, choice);

    final consequencesCard = _buildConsequencesCard(
      deltaVsDefault: deltaVsDefault,
      impactText: impactText,
      shortTermText: shortTermText,
      longTermText: longTermText,
    );
    final formulaCard = _buildFormulaCard(withDec);
    final statusBanner = _buildStatusBanner(
      comparison,
      withDec,
      choice?.description ?? choice?.title ?? 'Решение',
    );

    if (isDesktopLayout(context)) {
      return _buildDesktopResultLayout(
        context: context,
        dateStr: dateStr,
        comparison: comparison,
        statusBanner: statusBanner,
        consequencesCard: consequencesCard,
        formulaCard: formulaCard,
        lessonId: event.lessonId ?? 'L01',
      );
    }

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          _navigateToSimulator(context);
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () => _navigateToSimulator(context),
          ),
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Результат решения', style: AppTextStyles.titleLarge),
              Text(
                dateStr,
                style: AppTextStyles.bodySmall.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: AppSpacing.screenPadding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 1. Статус-баннер «Решение применено» / исход вероятностного выбора (макет 05)
                statusBanner,
                const SizedBox(height: AppSpacing.md),

                // 2. Таблица сравнения за 30 дней (макет 05)
                DecisionComparisonTable(comparison: comparison),
                const SizedBox(height: AppSpacing.md),

                // 3. Единая карточка «Выводы и последствия» (влияние + краткосрочно + долгосрочно)
                consequencesCard,
                const SizedBox(height: AppSpacing.md),

                // 4. Аккордеон «Как посчитано» (макет 05)
                formulaCard,
                const SizedBox(height: AppSpacing.md),

                // 7. Подпись оценки модели (AGENTS.md §5, SCREENS.md §53)
                Center(
                  child: Text(
                    'Прогноз модели на 30 дней, не гарантия',
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.textMuted,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),

                // 8. Кнопка «Управление предприятием» (переход к настройкам предприятия на паузе)
                OutlinedButton.icon(
                  key: const Key('decision_result_management_button'),
                  onPressed: () => _navigateToManagement(context),
                  icon: const Icon(Icons.tune),
                  label: const Text('Управление предприятием'),
                ),
                const SizedBox(height: AppSpacing.sm),

                // 9. Кнопка «Открыть тему в книге» (вторичная)
                OutlinedButton.icon(
                  onPressed: () {
                    final lessonId = event.lessonId ?? 'L01';
                    final router = GoRouter.maybeOf(context);
                    if (router != null) {
                      router.go('/book/lesson?id=$lessonId');
                    }
                  },
                  icon: const Icon(Icons.menu_book_outlined),
                  label: const Text('Открыть тему в книге'),
                ),
                const SizedBox(height: AppSpacing.sm),

                // 10. Кнопка «Продолжить симуляцию ×8» (первичная)
                FilledButton.icon(
                  onPressed: () => _continueSimulation(context),
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: const Text('Продолжить симуляцию ×8'),
                ),
                const SizedBox(height: AppSpacing.lg),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _continueSimulation(BuildContext context) {
    final bloc = context.read<SimulationBloc>();
    bloc.add(const SpeedChanged(8));
    if (bloc.state.status != SimulationStatus.running) {
      bloc.add(const PauseToggled());
    }
    _navigateToSimulator(context);
  }

  Widget _buildConsequencesCard({
    required Money deltaVsDefault,
    required String impactText,
    required String shortTermText,
    required String longTermText,
  }) {
    return SectionCard(
      title: 'Выводы и последствия',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(AppSpacing.sm),
            decoration: BoxDecoration(
              color: deltaVsDefault >= Money.zero
                  ? AppColors.primarySurface
                  : AppColors.warningLight,
              borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
              border: Border.all(
                color:
                    (deltaVsDefault >= Money.zero
                            ? AppColors.primary
                            : AppColors.warning)
                        .withAlpha(80),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  deltaVsDefault >= Money.zero
                      ? Icons.trending_up_rounded
                      : Icons.trending_down_rounded,
                  color: deltaVsDefault >= Money.zero
                      ? AppColors.primary
                      : AppColors.warningDark,
                  size: 22,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    impactText,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w600,
                      height: 1.35,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          _buildConsequenceSubsection(
            icon: Icons.schedule_outlined,
            title: 'Краткосрочно',
            body: shortTermText,
          ),
          const Divider(height: AppSpacing.lg, color: AppColors.divider),
          _buildConsequenceSubsection(
            icon: Icons.people_outline_rounded,
            title: 'Долгосрочно',
            body: longTermText,
          ),
        ],
      ),
    );
  }

  Widget _buildFormulaCard(EventChoiceForecast withDec) {
    return SectionCard(
      title: 'Как посчитано',
      trailing: IconButton(
        icon: Icon(
          _isFormulaExpanded
              ? Icons.keyboard_arrow_up
              : Icons.keyboard_arrow_down,
          color: AppColors.textSecondary,
        ),
        onPressed: () {
          setState(() {
            _isFormulaExpanded = !_isFormulaExpanded;
          });
        },
      ),
      child: _isFormulaExpanded
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  withDec.otherIncome > Money.zero
                      ? 'Чистая прибыль = выручка − сырьё − прочие расходы + прочие доходы − налог'
                      : 'Чистая прибыль = выручка − сырьё − прочие расходы − налог',
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.sm,
                  ),
                  decoration: BoxDecoration(
                    color: withDec.netProfit < Money.zero
                        ? AppColors.dangerLight
                        : AppColors.primarySurface,
                    borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                  ),
                  child: Text(
                    withDec.otherIncome > Money.zero
                        ? '${formatMoney(withDec.revenueNet)} − ${formatMoney(withDec.rawMaterialsCost)} − ${formatMoney(withDec.otherExpenses)} + ${formatMoney(withDec.otherIncome)} − ${formatMoney(withDec.incomeTax)} = ${formatMoney(withDec.netProfit)}'
                        : '${formatMoney(withDec.revenueNet)} − ${formatMoney(withDec.rawMaterialsCost)} − ${formatMoney(withDec.otherExpenses)} − ${formatMoney(withDec.incomeTax)} = ${formatMoney(withDec.netProfit)}',
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: withDec.netProfit < Money.zero
                          ? AppColors.danger
                          : AppColors.primaryDark,
                      fontWeight: FontWeight.w700,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Сырьё — прямые материальные затраты и порча. Прочие расходы — ФОТ с взносами, аренда, коммунальные, амортизация, проценты и разовые затраты.',
                  style: AppTextStyles.labelSmall.copyWith(
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            )
          : const SizedBox.shrink(),
    );
  }

  Widget _buildDesktopResultLayout({
    required BuildContext context,
    required String dateStr,
    required EventComparisonResult comparison,
    required Widget statusBanner,
    required Widget consequencesCard,
    required Widget formulaCard,
    required String lessonId,
  }) {
    final screenH = MediaQuery.sizeOf(context).height;
    final maxHeight = math.min(screenH * 0.90, 780.0);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          _navigateToSimulator(context);
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.scrim,
        body: SafeArea(
          child: Stack(
            children: [
              Center(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.xl),
                  child: ConstrainedBox(
                    key: const Key('desktop_decision_result_modal'),
                    constraints: BoxConstraints(
                      maxWidth: 1120,
                      maxHeight: math.max(460.0, maxHeight),
                    ),
                    child: Material(
                      color: AppColors.surface,
                      elevation: 18,
                      shadowColor: AppColors.textPrimary.withValues(
                        alpha: 0.22,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(
                          AppSpacing.radiusLg,
                        ),
                        side: const BorderSide(color: AppColors.cardBorder),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Шапка результата
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.xl,
                              vertical: AppSpacing.md,
                            ),
                            color: AppColors.surface,
                            child: Row(
                              children: [
                                IconButton(
                                  tooltip: 'На панель предприятия',
                                  icon: const Icon(Icons.arrow_back),
                                  onPressed: () =>
                                      _navigateToSimulator(context),
                                ),
                                const SizedBox(width: AppSpacing.xs),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Результат решения',
                                        style: AppTextStyles.headlineMedium,
                                      ),
                                      Text(
                                        '${comparison.event.title} · $dateStr',
                                        style: AppTextStyles.bodySmall.copyWith(
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                OutlinedButton.icon(
                                  onPressed: () =>
                                      setState(() => _lessonSheetOpen = true),
                                  icon: const Icon(
                                    Icons.menu_book_outlined,
                                    size: 16,
                                  ),
                                  label: const Text('Урок рядом →'),
                                ),
                              ],
                            ),
                          ),
                          const Divider(height: 1),

                          // 2-колоночный разбор
                          Expanded(
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Expanded(
                                  flex: 54,
                                  child: SingleChildScrollView(
                                    padding: const EdgeInsets.all(
                                      AppSpacing.lg,
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        statusBanner,
                                        const SizedBox(height: AppSpacing.md),
                                        DecisionComparisonTable(
                                          comparison: comparison,
                                        ),
                                        const SizedBox(height: AppSpacing.md),
                                        formulaCard,
                                      ],
                                    ),
                                  ),
                                ),
                                const VerticalDivider(width: 1),
                                Expanded(
                                  flex: 46,
                                  child: SingleChildScrollView(
                                    padding: const EdgeInsets.all(
                                      AppSpacing.lg,
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        consequencesCard,
                                        const SizedBox(height: AppSpacing.md),
                                        Center(
                                          child: Text(
                                            'Прогноз модели на 30 дней, не гарантия',
                                            style: AppTextStyles.bodySmall
                                                .copyWith(
                                                  color: AppColors.textMuted,
                                                ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),

                          const Divider(height: 1),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.xl,
                              vertical: AppSpacing.md,
                            ),
                            color: AppColors.surfaceSubtle,
                            child: Row(
                              children: [
                                Expanded(
                                  child: Wrap(
                                    spacing: AppSpacing.sm,
                                    runSpacing: AppSpacing.sm,
                                    children: [
                                      OutlinedButton.icon(
                                        key: const Key(
                                          'decision_result_management_button',
                                        ),
                                        onPressed: () =>
                                            _navigateToManagement(context),
                                        icon: const Icon(Icons.tune, size: 18),
                                        label: const Text(
                                          'Управление предприятием',
                                        ),
                                      ),
                                      OutlinedButton.icon(
                                        onPressed: () {
                                          final router = GoRouter.maybeOf(
                                            context,
                                          );
                                          if (router != null) {
                                            router.go(
                                              '/book/lesson?id=$lessonId',
                                            );
                                          }
                                        },
                                        icon: const Icon(
                                          Icons.menu_book_outlined,
                                          size: 18,
                                        ),
                                        label: const Text(
                                          'Открыть тему в книге',
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.md),
                                FilledButton.icon(
                                  onPressed: () => _continueSimulation(context),
                                  icon: const Icon(Icons.play_arrow_rounded),
                                  label: const Text('Продолжить симуляцию ×8'),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              if (_lessonSheetOpen) ...[
                Positioned.fill(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => setState(() => _lessonSheetOpen = false),
                    child: Container(color: AppColors.scrim),
                  ),
                ),
                Positioned(
                  top: 0,
                  bottom: 0,
                  right: 0,
                  child: LessonSideSheet(
                    lessonId: lessonId,
                    fallbackTitle: comparison.event.title,
                    onClose: () => setState(() => _lessonSheetOpen = false),
                    onOpenFullLesson: () {
                      setState(() => _lessonSheetOpen = false);
                      final router = GoRouter.maybeOf(context);
                      if (router != null) {
                        router.go('/book/lesson?id=$lessonId');
                      }
                    },
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatusBanner(
    EventComparisonResult comparison,
    EventChoiceForecast withDec,
    String choiceText,
  ) {
    final probPct = withDec.successProbability != null
        ? (withDec.successProbability! * 100).round()
        : null;
    if (withDec.probabilisticSuccess == false) {
      final refusalDetail = _resolveRefusalMessage(
        comparison.event.id,
        comparison.selectedChoiceId,
        probPct,
      );
      return StatusBanner(
        type: StatusBannerType.warning,
        title: 'Договориться не удалось',
        message: refusalDetail,
      );
    }
    if (withDec.probabilisticSuccess == true && probPct != null) {
      return StatusBanner(
        type: StatusBannerType.success,
        title: 'Условие принято (шанс $probPct%)',
        message: choiceText,
      );
    }
    return StatusBanner(
      type: StatusBannerType.success,
      title: 'Решение применено',
      message: choiceText,
    );
  }

  String _resolveRefusalMessage(String eventId, String choiceId, int? probPct) {
    final chanceNote = probPct != null ? ' (шанс $probPct% не сработал)' : '';
    if (eventId == 'E10_cash_gap' && choiceId == 'B') {
      return 'Поставщик муки отказал в предоставлении отсрочки$chanceNote. '
          'Условия оплаты по поставкам остались прежними — при необходимости '
          'откройте кредит или овердрафт в разделе «Управление → Финансы».';
    }
    if (eventId == 'E07_big_order' && choiceId == 'B') {
      return 'Кафе отказалось от договора на условиях предоплаты 50%$chanceNote. '
          'B2B-поставки не начаты, пекарня продолжает работать на розницу.';
    }
    if (eventId == 'E08_payment_delay' && choiceId == 'C') {
      return 'Заказчик отказался от досрочной оплаты со скидкой 3%$chanceNote — '
          'срок погашения дебиторской задолженности перенесён на 30 дней.';
    }
    if (eventId == 'E15_rent_indexation' && choiceId == 'B') {
      return 'Арендодатель отказался фиксировать льготный рост +5%$chanceNote — '
          'действует стандартная индексация аренды +10%.';
    }
    return 'Попытка$chanceNote не удалась — контрагент отказал, '
        'условия остались без льготы.';
  }

  String _buildLongTermText(EventComparisonResult comparison, dynamic choice) {
    if (comparison.withDecision.probabilisticSuccess == false) {
      if (comparison.event.id == 'E10_cash_gap') {
        return 'Отсрочка не получена. Если свободных денег не хватает до ближайших '
            'списаний, проверьте «Управление → Финансы» (кредит) или скорректируйте '
            'план выпуска и объём ближайших закупок.';
      }
      if (comparison.event.id == 'E08_payment_delay') {
        return 'Деньги от контрагента поступят позже на 30 дней: следите за '
            'платёжным календарём и резервом свободных средств.';
      }
      if (comparison.event.id == 'E15_rent_indexation') {
        return 'Арендная ставка выросла на +10%, что увеличило постоянные затраты '
            'и порог безубыточности (L02).';
      }
      if (comparison.event.id == 'E07_big_order') {
        return 'Контракт не заключён: дополнительные выручка и нагрузка на печь не добавлены.';
      }
    }
    return (choice?.explanation as String?) ??
        'Регулярно анализируйте показатели выручки и себестоимости в ежемесячных отчётах.';
  }

  Widget _buildConsequenceSubsection({
    required IconData icon,
    required String title,
    required String body,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, color: AppColors.primary, size: 18),
            const SizedBox(width: AppSpacing.xs),
            Text(
              title,
              style: AppTextStyles.titleSmall.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          body,
          style: AppTextStyles.bodyMedium.copyWith(
            color: AppColors.textSecondary,
            height: 1.4,
          ),
        ),
      ],
    );
  }

  void _navigateToSimulator(BuildContext context) {
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      router.go(AppRoutePaths.simulator);
      return;
    }
    final nav = Navigator.of(context);
    if (nav.canPop()) {
      nav.pop();
    }
  }

  void _navigateToManagement(BuildContext context) {
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      router.go(AppRoutePaths.management);
      return;
    }
    final nav = Navigator.of(context);
    if (nav.canPop()) {
      nav.pop();
    }
  }

  EventComparisonResult? _resolveComparison(BuildContext context) {
    if (widget.result != null) return widget.result;

    final sim = context.read<SimulationBloc>().simulation;
    if (sim == null) return null;

    final activeEvent = context.read<SimulationBloc>().state.view?.activeEvent;
    if (activeEvent != null && activeEvent.choices.isNotEmpty) {
      return EventForecastHelper.computeComparison(
        simulation: sim,
        event: activeEvent,
        selectedChoiceId:
            activeEvent.defaultChoiceId ?? activeEvent.choices.first.id,
      );
    }

    return null;
  }

  String _buildImpactText(Money deltaVsDefault) {
    if (deltaVsDefault > Money.zero) {
      return 'Решение сократило потерю / увеличило чистую прибыль на ${formatMoney(deltaVsDefault)} по сравнению с бездействием.';
    } else if (deltaVsDefault < Money.zero) {
      return 'Решение снизило чистую прибыль на ${formatMoney(-deltaVsDefault)} по сравнению с вариантом по умолчанию.';
    } else {
      return 'Финансовый результат совпадает с вариантом по умолчанию.';
    }
  }

  String _buildShortTermText(EventComparisonResult comparison) {
    final withDec = comparison.withDecision;
    final baseline = comparison.withoutDecision;
    final deltaVsBefore = comparison.deltaVsBeforeNetProfit;

    final parts = <String>[];
    final base =
        'Чистая прибыль за 30 дней составит около ${formatMoney(withDec.netProfit)}.';
    if (deltaVsBefore > Money.zero) {
      parts.add(
        '$base Это на ${formatMoney(deltaVsBefore)} выше уровня до события.',
      );
    } else if (deltaVsBefore < Money.zero) {
      parts.add(
        '$base Это на ${formatMoney(-deltaVsBefore)} ниже уровня до события.',
      );
    } else {
      parts.add('$base Показатель сохранится на уровне до события.');
    }

    // Расписываем конкретные причины отличия от варианта без решения
    final drivers = <String>[];
    final deltaRev = withDec.revenueNet - baseline.revenueNet;
    final deltaRaw = withDec.rawMaterialsCost - baseline.rawMaterialsCost;
    final deltaOther = withDec.otherExpenses - baseline.otherExpenses;
    final deltaCash = withDec.endCash - baseline.endCash;

    if (deltaRev.kopecks.abs() >= 1000) {
      drivers.add(
        deltaRev > Money.zero
            ? 'выручка выше на +${formatMoney(deltaRev)}'
            : 'выручка ниже на ${formatMoney(-deltaRev)}',
      );
    }
    if (deltaRaw.kopecks.abs() >= 1000) {
      drivers.add(
        deltaRaw > Money.zero
            ? 'сырьё и порча выше на +${formatMoney(deltaRaw)}'
            : 'экономия на сырье ${formatMoney(-deltaRaw)}',
      );
    }
    if (deltaOther.kopecks.abs() >= 1000) {
      drivers.add(
        deltaOther > Money.zero
            ? 'прочие расходы (ремонт/услуги/ФОТ) выше на +${formatMoney(deltaOther)}'
            : 'прочие расходы ниже на ${formatMoney(-deltaOther)}',
      );
    }
    if (withDec.otherIncome > baseline.otherIncome) {
      drivers.add(
        'прочий доход +${formatMoney(withDec.otherIncome - baseline.otherIncome)}',
      );
    }

    if (drivers.isNotEmpty) {
      parts.add(
        'По сравнению с вариантом по умолчанию: ${drivers.join(', ')}.',
      );
    }

    if (deltaCash.kopecks.abs() >= 1000) {
      parts.add(
        deltaCash > Money.zero
            ? 'Денег на счёте через 30 дней будет больше на +${formatMoney(deltaCash)}.'
            : 'Денег на счёте через 30 дней будет меньше на ${formatMoney(-deltaCash)}.',
      );
    }

    if (comparison.event.id == 'E04_oven_breakdown' &&
        comparison.selectedChoiceId == 'C') {
      parts.add(
        'Большой убыток в ОПиУ вызван единовременным списанием остаточной стоимости старой печи (сч. 91) при её продаже за 3 000 Br и 5 днями простоя на монтаж новой печи.',
      );
    }

    if (withDec.bankruptcyOccurred || withDec.endCash < Money.zero) {
      parts.add(
        'Внимание: решение создаёт риск кассового разрыва — проверьте остаток на счёте и календарь платежей.',
      );
    }

    return parts.join(' ');
  }
}
