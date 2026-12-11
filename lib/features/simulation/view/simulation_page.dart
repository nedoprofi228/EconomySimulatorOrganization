import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../app/scaffold.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/layout/breakpoints.dart';
import '../../../core/widgets/status_banner.dart';
import '../../../engine/presets/enterprises_catalog.dart';
import '../bloc/simulation_bloc.dart';
import '../widgets/desktop/desktop_dashboard_view.dart';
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
  bool _showBottomAction = true;

  static const _tabs = [
    (label: 'Обзор', icon: Icons.dashboard_outlined),
    (label: 'Производство', icon: Icons.factory_outlined),
    (label: 'Финансы', icon: Icons.account_balance_wallet_outlined),
  ];

  bool _onScrollNotification(ScrollNotification notification) {
    if (notification is UserScrollNotification) {
      final dir = notification.direction;
      if (dir == ScrollDirection.reverse && _showBottomAction) {
        setState(() => _showBottomAction = false);
      } else if (dir == ScrollDirection.forward && !_showBottomAction) {
        setState(() => _showBottomAction = true);
      }
    } else if (notification is ScrollUpdateNotification) {
      if (notification.metrics.pixels <= 8 && !_showBottomAction) {
        setState(() => _showBottomAction = true);
      }
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<SimulationBloc, SimulationState>(
      listenWhen: (previous, current) {
        final enteredEvent =
            current.status == SimulationStatus.awaitingDecision &&
            current.view?.activeEvent != null &&
            (previous.status != SimulationStatus.awaitingDecision ||
                previous.view?.activeEvent?.id !=
                    current.view?.activeEvent?.id);
        final enteredCollapse =
            current.status == SimulationStatus.collapsed &&
            previous.status != SimulationStatus.collapsed;
        return enteredEvent || enteredCollapse;
      },
      listener: (context, state) {
        if (DesktopScaffold.maybeOf(context) != null) return;
        if (ModalRoute.of(context)?.isCurrent != true) return;
        final router = GoRouter.maybeOf(context);
        final topPath = router?.routerDelegate.currentConfiguration.uri.path;

        if (state.status == SimulationStatus.awaitingDecision &&
            state.view?.activeEvent != null) {
          if (topPath == AppRoutePaths.economicEvent ||
              topPath == AppRoutePaths.decisionResult) {
            return;
          }
          context.push(
            AppRoutePaths.economicEvent,
            extra: state.view!.activeEvent,
          );
        } else if (state.status == SimulationStatus.collapsed) {
          if (topPath == AppRoutePaths.financialCollapse) return;
          context.push(AppRoutePaths.financialCollapse);
        }
      },
      builder: (context, state) {
        final view = state.view;
        final isCrisis = view != null && view.crisisLevel.index >= 2;
        final isBottomBarVisible = isCrisis || _showBottomAction;

        if (isDesktopLayout(context)) {
          return Scaffold(
            backgroundColor: AppColors.background,
            body: view == null
                ? Center(
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.xxl),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 420),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.storefront_outlined,
                                size: 56,
                                color: AppColors.primary,
                              ),
                              const SizedBox(height: AppSpacing.md),
                              const Text(
                                'Предприятие ещё не запущено',
                                style: AppTextStyles.headlineMedium,
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: AppSpacing.sm),
                              Text(
                                'Запустите один из учебных кейсов или настройте пекарню вручную.',
                                style: AppTextStyles.bodyMedium.copyWith(
                                  color: AppColors.textSecondary,
                                ),
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: AppSpacing.xl),
                              Wrap(
                                spacing: AppSpacing.md,
                                runSpacing: AppSpacing.sm,
                                alignment: WrapAlignment.center,
                                children: [
                                  FilledButton.icon(
                                    onPressed: () =>
                                        context.go(AppRoutePaths.cases),
                                    icon: const Icon(Icons.school_outlined),
                                    label: const Text('Выбрать учебный кейс'),
                                  ),
                                  OutlinedButton.icon(
                                    onPressed: () => context.go(
                                      AppRoutePaths.chooseBusiness,
                                    ),
                                    icon: const Icon(Icons.tune_outlined),
                                    label: const Text('Настроить вручную'),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  )
                : DesktopDashboardView(state: state, view: view),
          );
        }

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
                  EnterprisesCatalog.entryById(
                    context
                        .read<SimulationBloc>()
                        .simulation
                        ?.enterprise
                        .preset
                        .presetId,
                  ).shortTitle,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
            actions: [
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
                        child: NotificationListener<ScrollNotification>(
                          onNotification: _onScrollNotification,
                          child: ListView(
                            padding: const EdgeInsets.symmetric(
                              vertical: AppSpacing.md,
                            ),
                            children: [
                              // Компактная карточка управления временем (03, N14)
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
                                    title:
                                        'Событие: ${view.activeEvent!.title}',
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

                              // Выпадающий список выбора раздела: Обзор / Производство / Финансы
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.lg,
                                ),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: AppSpacing.md,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.surface,
                                    borderRadius: AppSpacing.borderRadiusMd,
                                    border: Border.all(
                                      color: AppColors.cardBorder,
                                    ),
                                  ),
                                  child: DropdownButtonHideUnderline(
                                    child: DropdownButton<int>(
                                      key: const Key(
                                        'dashboard_section_dropdown',
                                      ),
                                      value: _selectedTabIndex,
                                      isExpanded: true,
                                      icon: const Icon(
                                        Icons.keyboard_arrow_down_rounded,
                                        color: AppColors.primaryDark,
                                      ),
                                      dropdownColor: AppColors.surface,
                                      borderRadius: AppSpacing.borderRadiusMd,
                                      items: List.generate(_tabs.length, (i) {
                                        final tab = _tabs[i];
                                        return DropdownMenuItem<int>(
                                          value: i,
                                          child: Row(
                                            children: [
                                              Icon(
                                                tab.icon,
                                                size: 18,
                                                color: AppColors.primaryDark,
                                              ),
                                              const SizedBox(
                                                width: AppSpacing.sm,
                                              ),
                                              Text(
                                                tab.label,
                                                style: AppTextStyles.titleSmall
                                                    .copyWith(
                                                      fontWeight:
                                                          FontWeight.w600,
                                                    ),
                                              ),
                                            ],
                                          ),
                                        );
                                      }),
                                      onChanged: (index) {
                                        if (index != null) {
                                          setState(() {
                                            _selectedTabIndex = index;
                                            _showBottomAction = true;
                                          });
                                        }
                                      },
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: AppSpacing.md),

                              // Содержимое выбранного раздела
                              switch (_selectedTabIndex) {
                                0 => OverviewTab(view: view),
                                1 => ProductionTab(view: view),
                                2 => FinanceTab(view: view),
                                _ => OverviewTab(view: view),
                              },
                            ],
                          ),
                        ),
                      ),

                      // Нижняя кнопка «Управление предприятием» (прячется при скролле вниз)
                      ClipRect(
                        child: AnimatedAlign(
                          duration: const Duration(milliseconds: 200),
                          curve: Curves.easeOut,
                          alignment: Alignment.topCenter,
                          heightFactor: isBottomBarVisible ? 1.0 : 0.0,
                          child: Container(
                            key: const Key('bottom_management_bar'),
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
                                    context.push(
                                      AppRoutePaths.anticrisisMeasures,
                                    );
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
