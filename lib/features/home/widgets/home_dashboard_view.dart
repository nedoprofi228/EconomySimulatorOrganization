import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../app/router.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/format/date_format.dart';
import '../../../core/format/money_format.dart';
import '../../../core/widgets/kpi_card.dart';
import '../../../engine/money.dart';
import '../../simulation/bloc/simulation_state.dart';
import 'home_header.dart';
import 'home_profit_chart.dart';

/// Вид главной страницы при активной симуляции предприятия (макет 01_home.png).
class HomeDashboardView extends StatelessWidget {
  final SimulationState simState;

  const HomeDashboardView({super.key, required this.simState});

  @override
  Widget build(BuildContext context) {
    final view = simState.view;
    final isRunning = simState.status == SimulationStatus.running;
    final speed = simState.speed;

    final cashAmount = view != null
        ? formatMoney(view.cash, kopecks: false)
        : '0 Br';
    final revenueAmount = view != null
        ? formatMoney(view.monthRevenueNet, kopecks: false)
        : '0 Br';
    final netProfitAmount = view != null
        ? formatMoney(view.netProfitMonth, kopecks: false)
        : '0 Br';
    final dateFormatted = view != null
        ? '${formatSimDate(view.date)} · ${view.timeOfDay}'
        : '1 января 2026 · 08:00';
    final monthName = view != null
        ? formatSimMonthYear(view.date)
        : 'Январь 2026';

    final profitThousands = view != null
        ? view.netProfitMonth.toByn() / 1000.0
        : 0.0;
    final isProfitNegative = view != null && view.netProfitMonth.kopecks < 0;

    return Column(
      children: [
        const HomeHeader(),
        Expanded(
          child: ListView(
            padding: AppSpacing.screenPadding,
            children: [
              // Hero баннер «Добро пожаловать!»
              _buildHeroBanner(context),
              const SizedBox(height: AppSpacing.md),

              // Объединённая карточка предприятия и баланса денежных средств
              _buildEnterpriseAndCashCard(
                context: context,
                dateText: dateFormatted,
                statusText: isRunning ? 'Идёт ×$speed' : 'Пауза',
                isRunning: isRunning,
                cashAmount: cashAmount,
              ),
              const SizedBox(height: AppSpacing.md),

              // Предупреждение о кассовом разрыве или событиях
              if (view != null && view.warnings.isNotEmpty) ...[
                _buildWarningBanner(view.warnings.first),
                const SizedBox(height: AppSpacing.md),
              ],

              // 2x2 KPI Grid
              Row(
                children: [
                  Expanded(
                    child: KpiCard(
                      title: 'Выручка без НДС',
                      value: revenueAmount,
                      subtitle: monthName,
                      icon: Icons.storefront_outlined,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: KpiCard(
                      title: 'Чистая прибыль',
                      value: netProfitAmount,
                      subtitle: monthName,
                      icon: isProfitNegative
                          ? Icons.trending_down_rounded
                          : Icons.trending_up_rounded,
                      valueColor: isProfitNegative
                          ? AppColors.danger
                          : AppColors.primaryDark,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  Expanded(
                    child: KpiCard(
                      title: 'Рентабельность продаж',
                      value: view != null
                          ? '${view.rosMonth.toStringAsFixed(1).replaceAll('.', ',')}%'
                          : '0,0%',
                      subtitle: monthName,
                      icon: Icons.percent_rounded,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: KpiCard(
                      title: 'Сотрудники',
                      value: '${view?.headcount ?? 8} чел.',
                      subtitle: view != null
                          ? 'На ${view.date.day} ${formatMonthGenitive(view.date.month)}'
                          : 'На 1 января',
                      icon: Icons.people_outline_rounded,
                    ),
                  ),
                ],
              ),
              if (view != null &&
                  view.estimatedUnaccruedMonthlyFixed > Money.zero) ...[
                const SizedBox(height: AppSpacing.xs),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: Text(
                    'Промежуточная прибыль за $monthName: без ФОТ и амортизации (~${formatMoney(view.estimatedUnaccruedMonthlyFixed, kopecks: false)}), начисляемых в конце месяца.',
                    style: AppTextStyles.labelSmall.copyWith(
                      color: AppColors.textSecondary,
                      height: 1.35,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.md),

              // График динамики чистой прибыли
              HomeProfitChart(
                currentProfitThousands: profitThousands,
                monthlyProfits: view?.monthlyProfits ?? const [],
                year: view?.date.year ?? 2026,
              ),
              const SizedBox(height: AppSpacing.md),

              // Активное событие
              if (view?.activeEvent != null) ...[
                _buildActiveEventCard(context, view!.activeEvent!.title),
                const SizedBox(height: AppSpacing.md),
              ],

              // Быстрый доступ к разделам (4 кнопки)
              _buildQuickAccessGrid(context),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildHeroBanner(BuildContext context) {
    return Card(
      color: AppColors.surfaceSubtle,
      child: Padding(
        padding: AppSpacing.cardPadding,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Добро пожаловать!',
                    style: AppTextStyles.headlineMedium,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Управляйте предприятием, изучайте экономику и принимайте решения.',
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  FilledButton.icon(
                    key: const Key('home_continue_simulation_button'),
                    onPressed: () {
                      context.go(AppRoutePaths.simulator);
                    },
                    icon: const Icon(Icons.play_arrow_rounded),
                    label: const Text('Продолжить симуляцию'),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: AppColors.primaryLight,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: const Icon(
                Icons.domain_rounded,
                size: 40,
                color: AppColors.primaryDark,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEnterpriseAndCashCard({
    required BuildContext context,
    required String dateText,
    required String statusText,
    required bool isRunning,
    required String cashAmount,
  }) {
    return Card(
      child: InkWell(
        key: const Key('home_enterprise_card'),
        onTap: () => context.go(AppRoutePaths.simulator),
        borderRadius: AppSpacing.borderRadiusMd,
        child: Padding(
          padding: AppSpacing.cardPadding,
          child: Column(
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: const BoxDecoration(
                      color: AppColors.primaryLight,
                      borderRadius: AppSpacing.borderRadiusSm,
                    ),
                    child: const Icon(
                      Icons.storefront_rounded,
                      color: AppColors.primaryDark,
                      size: 26,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Ваше предприятие',
                          style: AppTextStyles.labelSmall.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const Text(
                          'Пекарня «Успех»',
                          style: AppTextStyles.titleMedium,
                        ),
                        Text(
                          dateText,
                          style: AppTextStyles.bodySmall.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: isRunning
                          ? AppColors.primaryLight
                          : AppColors.surfaceSubtle,
                      borderRadius: AppSpacing.borderRadiusSm,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          statusText,
                          style: AppTextStyles.labelSmall.copyWith(
                            color: isRunning
                                ? AppColors.primaryDark
                                : AppColors.textSecondary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Icon(
                          Icons.chevron_right_rounded,
                          size: 16,
                          color: AppColors.textSecondary,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const Divider(height: AppSpacing.lg, color: AppColors.divider),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.xs),
                    decoration: const BoxDecoration(
                      color: AppColors.primaryLight,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.account_balance_wallet_outlined,
                      color: AppColors.primaryDark,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Деньги на счёте',
                          style: AppTextStyles.titleSmall,
                        ),
                        Text(
                          'Текущий остаток',
                          style: AppTextStyles.bodySmall.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    cashAmount,
                    style: AppTextStyles.headlineMedium.copyWith(
                      fontWeight: FontWeight.bold,
                      color: AppColors.primaryDark,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildWarningBanner(String warningText) {
    return Container(
      padding: AppSpacing.cardPadding,
      decoration: BoxDecoration(
        color: AppColors.warningLight,
        borderRadius: AppSpacing.borderRadiusMd,
        border: Border.all(color: AppColors.warning),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.warning_amber_rounded,
            color: AppColors.warning,
            size: 22,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              warningText,
              style: AppTextStyles.bodySmall.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActiveEventCard(BuildContext context, String title) {
    return Card(
      color: AppColors.primaryLight.withValues(alpha: 0.4),
      shape: const RoundedRectangleBorder(
        borderRadius: AppSpacing.borderRadiusMd,
        side: BorderSide(color: AppColors.primary),
      ),
      child: InkWell(
        onTap: () => context.go(AppRoutePaths.simulator),
        borderRadius: AppSpacing.borderRadiusMd,
        child: Padding(
          padding: AppSpacing.cardPadding,
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(AppSpacing.xs),
                decoration: const BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.bolt_rounded,
                  color: AppColors.surface,
                  size: 20,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Новое событие',
                      style: AppTextStyles.labelSmall.copyWith(
                        color: AppColors.primaryDark,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      title,
                      style: AppTextStyles.titleSmall,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Подробнее',
                    style: AppTextStyles.labelSmall.copyWith(
                      color: AppColors.primaryDark,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right_rounded,
                    size: 18,
                    color: AppColors.primaryDark,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildQuickAccessGrid(BuildContext context) {
    return Column(
      children: [
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _QuickActionCard(
                  icon: Icons.menu_book_rounded,
                  title: 'Экономическая\nкнига',
                  onTap: () => context.go(AppRoutePaths.book),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _QuickActionCard(
                  icon: Icons.bar_chart_rounded,
                  title: 'Аналитика',
                  onTap: () => context.go(AppRoutePaths.analytics),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _QuickActionCard(
                  icon: Icons.school_outlined,
                  title: 'Проверка\nзнаний',
                  onTap: () => context.go(AppRoutePaths.bookQuiz),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _QuickActionCard(
                  icon: Icons.layers_outlined,
                  title: 'Сценарии',
                  onTap: () => context.go(AppRoutePaths.scenarioAnalysis),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _QuickActionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final VoidCallback onTap;

  const _QuickActionCard({
    required this.icon,
    required this.title,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: AppSpacing.borderRadiusMd,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            vertical: AppSpacing.md,
            horizontal: AppSpacing.md,
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(AppSpacing.xs),
                decoration: const BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: AppSpacing.borderRadiusSm,
                ),
                child: Icon(icon, color: AppColors.primaryDark, size: 22),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  title,
                  style: AppTextStyles.labelMedium.copyWith(
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
