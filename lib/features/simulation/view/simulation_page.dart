import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/widgets/chip_tabs.dart';
import '../../../core/widgets/status_banner.dart';
import '../bloc/simulation_bloc.dart';
import '../widgets/finance_tab.dart';
import '../widgets/overview_tab.dart';
import '../widgets/production_tab.dart';
import '../widgets/time_control_card.dart';

/// Tab 2: Панель предприятия (макеты 03_business_dashboard и N14_business_dashboard_crisis).
class SimulationPage extends StatefulWidget {
  const SimulationPage({super.key});

  @override
  State<SimulationPage> createState() => _SimulationPageState();
}

class _SimulationPageState extends State<SimulationPage> {
  int _selectedTabIndex = 0;

  static const _tabs = ['Обзор', 'Производство', 'Финансы'];

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<SimulationBloc, SimulationState>(
      listener: (context, state) {
        if (state.status == SimulationStatus.awaitingDecision &&
            state.view?.activeEvent != null &&
            ModalRoute.of(context)?.isCurrent == true) {
          context.push(
            AppRoutePaths.economicEvent,
            extra: state.view!.activeEvent,
          );
        } else if (state.status == SimulationStatus.collapsed &&
            ModalRoute.of(context)?.isCurrent == true) {
          context.push(AppRoutePaths.financialCollapse);
        }
      },
      builder: (context, state) {
        final view = state.view;
        final isCrisis = view != null && view.crisisLevel.index >= 2;

        return Scaffold(
          appBar: AppBar(
            leading: IconButton(
              icon: const Icon(Icons.arrow_back),
              onPressed: () {
                if (context.canPop()) {
                  context.pop();
                } else {
                  context.go(AppRoutePaths.home);
                }
              },
            ),
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Панель предприятия',
                  style: AppTextStyles.titleLarge,
                ),
                Text(
                  'Пекарня «Успех»',
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.tune_outlined),
                tooltip: 'Управление',
                onPressed: () => context.push(AppRoutePaths.management),
              ),
              IconButton(
                icon: Badge(
                  isLabelVisible: view != null && view.warnings.isNotEmpty,
                  backgroundColor: AppColors.primary,
                  smallSize: 8,
                  child: const Icon(Icons.notifications_none_outlined),
                ),
                onPressed: () => context.push(AppRoutePaths.notifications),
              ),
              const SizedBox(width: AppSpacing.xs),
            ],
          ),
          body: view == null
              ? Center(
                  child: SingleChildScrollView(
                    padding: AppSpacing.screenPadding,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.storefront_outlined,
                          size: 64,
                          color: AppColors.textMuted,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        const Text(
                          'Предприятие ещё не запущено',
                          style: AppTextStyles.titleMedium,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          'Выберите предприятие и настройте параметры для старта симуляции.',
                          style: AppTextStyles.bodyMedium.copyWith(
                            color: AppColors.textSecondary,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        FilledButton.icon(
                          onPressed: () =>
                              context.go(AppRoutePaths.chooseBusiness),
                          icon: const Icon(Icons.play_arrow_rounded),
                          label: const Text('Выбрать предприятие'),
                        ),
                      ],
                    ),
                  ),
                )
              : SafeArea(
                  child: Column(
                    children: [
                      Expanded(
                        child: ListView(
                          padding: const EdgeInsets.symmetric(
                            vertical: AppSpacing.md,
                          ),
                          children: [
                            // Карточка управления временем (03, N14)
                            const TimeControlCard(),
                            const SizedBox(height: AppSpacing.md),

                            // Баннер ожидающего решения события (04)
                            if (state.status ==
                                    SimulationStatus.awaitingDecision &&
                                view.activeEvent != null) ...[
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.lg,
                                ),
                                child: StatusBanner(
                                  type: StatusBannerType.warning,
                                  title: 'Событие: ${view.activeEvent!.title}',
                                  message:
                                      'Требуется управленческое решение для продолжения работы.',
                                  actionLabel: 'Открыть событие',
                                  onAction: () => context.push(
                                    AppRoutePaths.economicEvent,
                                    extra: view.activeEvent,
                                  ),
                                ),
                              ),
                              const SizedBox(height: AppSpacing.md),
                            ],

                            // Баннер кризиса / просрочки (N14)
                            if (isCrisis) ...[
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.lg,
                                ),
                                child: StatusBanner(
                                  type: StatusBannerType.danger,
                                  title: view.warnings.isNotEmpty
                                      ? view.warnings.first
                                      : 'Критическое состояние предприятия!',
                                  message:
                                      'Просрочены обязательные платежи. Начисляется ежедневная пеня.',
                                ),
                              ),
                              const SizedBox(height: AppSpacing.md),
                            ] else if (view.warnings.isNotEmpty) ...[
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.lg,
                                ),
                                child: StatusBanner(
                                  type: StatusBannerType.warning,
                                  title: view.warnings.first,
                                  message:
                                      'Внимание руководства: ожидаются изменения параметров.',
                                ),
                              ),
                              const SizedBox(height: AppSpacing.md),
                            ],

                            // Вкладки: Обзор / Производство / Финансы (03, N14)
                            ChipTabs(
                              items: _tabs,
                              selectedIndex: _selectedTabIndex,
                              onSelected: (index) {
                                setState(() {
                                  _selectedTabIndex = index;
                                });
                              },
                            ),
                            const SizedBox(height: AppSpacing.md),

                            // Содержимое выбранной вкладки
                            switch (_selectedTabIndex) {
                              0 => OverviewTab(view: view),
                              1 => ProductionTab(view: view),
                              2 => FinanceTab(view: view),
                              _ => OverviewTab(view: view),
                            },
                          ],
                        ),
                      ),

                      // Закреплённая нижняя кнопка (Управление / Антикризисные меры)
                      Container(
                        padding: const EdgeInsets.all(AppSpacing.lg),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          border: Border(
                            top: BorderSide(
                              color: AppColors.cardBorder.withValues(
                                alpha: 0.5,
                              ),
                            ),
                          ),
                        ),
                        child: SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed: () {
                              if (isCrisis) {
                                context.push(AppRoutePaths.anticrisisMeasures);
                              } else {
                                context.push(AppRoutePaths.management);
                              }
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: isCrisis
                                  ? AppColors.danger
                                  : AppColors.primary,
                              foregroundColor: AppColors.surface,
                              padding: const EdgeInsets.symmetric(
                                vertical: AppSpacing.md,
                              ),
                              shape: const RoundedRectangleBorder(
                                borderRadius: AppSpacing.borderRadiusMd,
                              ),
                            ),
                            icon: Icon(
                              isCrisis ? Icons.shield_outlined : Icons.tune,
                            ),
                            label: Text(
                              isCrisis
                                  ? 'Антикризисные меры'
                                  : 'Управление предприятием',
                              style: AppTextStyles.titleSmall.copyWith(
                                color: AppColors.surface,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
        );
      },
    );
  }
}
