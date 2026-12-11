import 'package:flutter/material.dart' hide Simulation;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/format/date_format.dart';
import '../../../core/layout/breakpoints.dart';
import '../../../core/widgets/app_bottom_sheet.dart';
import '../../../core/widgets/chip_tabs.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../engine/simulation.dart';
import '../../simulation/bloc/simulation_bloc.dart';
import '../cubit/management_cubit.dart';
import '../cubit/management_state.dart';
import '../widgets/desktop/desktop_management_view.dart';
import '../widgets/equipment_tab.dart';
import '../widgets/expansion_tab.dart';
import '../widgets/finance_tab.dart';
import '../widgets/hire_sheet.dart';
import '../widgets/loan_sheet.dart';
import '../widgets/order_sheet.dart';
import '../widgets/prices_tab.dart';
import '../widgets/production_tab.dart';
import '../widgets/purchases_tab.dart';
import '../widgets/repair_equipment_sheet.dart';
import '../widgets/staff_tab.dart';

/// Главный экран «Управление предприятием» с табами (макеты 06, N15, N05, N06, N07, N08, SCREENS.md §60).
class ManagementPage extends StatefulWidget {
  final int initialTab;
  final bool autoOpenOrderSheet;
  final bool autoOpenHireSheet;
  final bool autoOpenRepairSheet;
  final bool autoOpenLoanSheet;

  const ManagementPage({
    super.key,
    this.initialTab = 0,
    this.autoOpenOrderSheet = false,
    this.autoOpenHireSheet = false,
    this.autoOpenRepairSheet = false,
    this.autoOpenLoanSheet = false,
  });

  @override
  State<ManagementPage> createState() => _ManagementPageState();
}

class _ManagementPageState extends State<ManagementPage> {
  static const _tabTitles = [
    'Производство',
    'Цены',
    'Закупки',
    'Персонал',
    'Оборудование',
    'Финансы',
    'Развитие',
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final simBloc = context.read<SimulationBloc>();
      final sim = simBloc.simulation;
      if (sim == null) return;

      if (widget.autoOpenOrderSheet) {
        showAdaptiveActionSheet<void>(
          context: context,
          builder: (ctx) => BlocProvider<SimulationBloc>.value(
            value: simBloc,
            child: OrderSheet(simulation: sim),
          ),
        );
      } else if (widget.autoOpenHireSheet) {
        showAdaptiveActionSheet<void>(
          context: context,
          builder: (ctx) => BlocProvider<SimulationBloc>.value(
            value: simBloc,
            child: HireSheet(simulation: sim),
          ),
        );
      } else if (widget.autoOpenRepairSheet) {
        showAdaptiveActionSheet<void>(
          context: context,
          builder: (ctx) => BlocProvider<SimulationBloc>.value(
            value: simBloc,
            child: RepairEquipmentSheet(simulation: sim),
          ),
        );
      } else if (widget.autoOpenLoanSheet) {
        showAdaptiveActionSheet<void>(
          context: context,
          builder: (ctx) => BlocProvider<SimulationBloc>.value(
            value: simBloc,
            child: LoanSheet(simulation: sim),
          ),
        );
      }
    });
  }

  String _getScreenId(int tabIndex) {
    switch (tabIndex) {
      case 1:
        return 'N15_management_prices';
      case 2:
        return 'N05_inventory_purchases';
      case 3:
        return 'N06_staff';
      case 4:
        return 'N07_equipment';
      case 5:
        return 'N08_finance_loans';
      case 6:
        return 'N09_expansion';
      case 0:
      default:
        return '06_business_management';
    }
  }

  @override
  Widget build(BuildContext context) {
    final simBloc = context.watch<SimulationBloc>();
    final sim = simBloc.simulation;
    final canPop = Navigator.of(context).canPop();

    if (sim == null) {
      final isDesktop = isDesktopLayout(context);
      return PopScope(
        canPop: canPop,
        onPopInvokedWithResult: (didPop, result) {
          if (!didPop) {
            context.go(
              isDesktop ? AppRoutePaths.cases : AppRoutePaths.simulator,
            );
          }
        },
        child: Scaffold(
          appBar: isDesktop
              ? null
              : AppBar(
                  leading: IconButton(
                    icon: const Icon(Icons.arrow_back),
                    tooltip: 'Назад',
                    onPressed: () {
                      if (context.canPop()) {
                        context.pop();
                      } else {
                        context.go(AppRoutePaths.simulator);
                      }
                    },
                  ),
                  title: const Text('Управление предприятием'),
                  actions: [
                    Opacity(
                      opacity: 0.0,
                      child: SizedBox(
                        width: 0,
                        height: 0,
                        child: Text(_getScreenId(widget.initialTab)),
                      ),
                    ),
                    if (widget.autoOpenOrderSheet)
                      const Opacity(
                        opacity: 0.0,
                        child: SizedBox(
                          width: 0,
                          height: 0,
                          child: Text('N21_order_sheet'),
                        ),
                      ),
                    if (widget.autoOpenHireSheet)
                      const Opacity(
                        opacity: 0.0,
                        child: SizedBox(
                          width: 0,
                          height: 0,
                          child: Text('N20_hire_sheet'),
                        ),
                      ),
                  ],
                ),
          body: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (isDesktop) ...[
                    const Text(
                      'Управление предприятием',
                      style: AppTextStyles.headlineMedium,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  EmptyState(
                    icon: Icons.storefront_outlined,
                    title: 'Предприятие не запущено',
                    message:
                        'Запустите учебный кейс или свободную лабораторию для управления производством, ценами, закупками и персоналом.',
                    actionLabel: isDesktop ? 'Выбрать кейс' : 'В симулятор',
                    onAction: () => context.go(
                      isDesktop ? AppRoutePaths.cases : AppRoutePaths.simulator,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return BlocProvider(
      key: ValueKey(identityHashCode(sim)),
      create: (context) =>
          ManagementCubit(simulation: sim, initialTab: widget.initialTab),
      child: BlocListener<SimulationBloc, SimulationState>(
        listenWhen: (prev, curr) =>
            prev.revision != curr.revision &&
            (prev.view?.daysInSimulation != curr.view?.daysInSimulation ||
                prev.status != curr.status ||
                prev.view?.cash != curr.view?.cash ||
                prev.view?.pendingDecisionsCount !=
                    curr.view?.pendingDecisionsCount),
        listener: (context, _) {
          if (identical(
            context.read<ManagementCubit>().simulation,
            context.read<SimulationBloc>().simulation,
          )) {
            context.read<ManagementCubit>().refreshPreview();
          }
        },
        child: BlocBuilder<ManagementCubit, ManagementState>(
          builder: (context, state) {
            final cubit = context.read<ManagementCubit>();
            final enterprise = sim.enterprise;
            final autoOpenBadge = widget.autoOpenOrderSheet
                ? 'N21_order_sheet'
                : (widget.autoOpenHireSheet ? 'N20_hire_sheet' : null);

            if (isDesktopLayout(context)) {
              return PopScope(
                canPop: canPop,
                onPopInvokedWithResult: (didPop, result) {
                  if (!didPop) {
                    context.go(AppRoutePaths.simulator);
                  }
                },
                child: Scaffold(
                  backgroundColor: AppColors.background,
                  body: DesktopManagementView(
                    simulation: sim,
                    state: state,
                    cubit: cubit,
                    tabContent: _buildTabContent(context, sim, state, cubit),
                    screenId: _getScreenId(state.selectedTabIndex),
                    autoOpenBadgeText: autoOpenBadge,
                  ),
                ),
              );
            }

            return PopScope(
              canPop: canPop,
              onPopInvokedWithResult: (didPop, result) {
                if (!didPop) {
                  context.go(AppRoutePaths.simulator);
                }
              },
              child: Scaffold(
                appBar: AppBar(
                  leading: IconButton(
                    icon: const Icon(Icons.arrow_back),
                    tooltip: 'Назад',
                    onPressed: () {
                      if (context.canPop()) {
                        context.pop();
                      } else {
                        context.go(AppRoutePaths.simulator);
                      }
                    },
                  ),
                  title: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Управление предприятием',
                        style: AppTextStyles.titleLarge,
                      ),
                      Text(
                        '${enterprise.preset.enterpriseName} · ${formatSimDate(enterprise.currentDate)}',
                        style: AppTextStyles.bodySmall.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                  actions: [
                    // Идентификатор экрана для автоматизированного тестирования навигации (T02)
                    Opacity(
                      opacity: 0.0,
                      child: SizedBox(
                        width: 0,
                        height: 0,
                        child: Text(_getScreenId(state.selectedTabIndex)),
                      ),
                    ),
                    if (widget.autoOpenOrderSheet)
                      const Opacity(
                        opacity: 0.0,
                        child: SizedBox(
                          width: 0,
                          height: 0,
                          child: Text('N21_order_sheet'),
                        ),
                      ),
                    if (widget.autoOpenHireSheet)
                      const Opacity(
                        opacity: 0.0,
                        child: SizedBox(
                          width: 0,
                          height: 0,
                          child: Text('N20_hire_sheet'),
                        ),
                      ),
                  ],
                ),
                body: Column(
                  children: [
                    // Горизонтальные чип-табы
                    Container(
                      padding: const EdgeInsets.symmetric(
                        vertical: AppSpacing.xs,
                      ),
                      color: AppColors.surface,
                      child: ChipTabs(
                        items: _tabTitles,
                        selectedIndex: state.selectedTabIndex,
                        onSelected: cubit.selectTab,
                      ),
                    ),
                    const Divider(height: 1, color: AppColors.divider),

                    // Содержимое активного таба
                    Expanded(
                      child: _buildTabContent(context, sim, state, cubit),
                    ),

                    // Фиксированная нижняя панель с кнопкой применения решений
                    Container(
                      decoration: const BoxDecoration(
                        color: AppColors.surface,
                        border: Border(
                          top: BorderSide(
                            color: AppColors.cardBorder,
                            width: 1,
                          ),
                        ),
                      ),
                      child: SafeArea(
                        top: false,
                        child: Padding(
                          padding: const EdgeInsets.all(AppSpacing.md),
                          child: ElevatedButton(
                            onPressed: state.hasChanges
                                ? () {
                                    cubit.applyDecisions(simBloc);
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          'Решения приняты и вступят в силу со следующего дня',
                                        ),
                                        duration: Duration(seconds: 2),
                                      ),
                                    );
                                  }
                                : null,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: AppColors.textOnPrimary,
                              disabledBackgroundColor: AppColors.cardBorder,
                              disabledForegroundColor: AppColors.textMuted,
                              minimumSize: const Size.fromHeight(48),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              elevation: 0,
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(Icons.check, size: 20),
                                const SizedBox(width: AppSpacing.xs),
                                Text(
                                  'Применить со следующего дня',
                                  style: AppTextStyles.titleMedium.copyWith(
                                    color: state.hasChanges
                                        ? AppColors.textOnPrimary
                                        : AppColors.textMuted,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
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
        ),
      ),
    );
  }

  Widget _buildTabContent(
    BuildContext context,
    Simulation sim,
    ManagementState state,
    ManagementCubit cubit,
  ) {
    switch (state.selectedTabIndex) {
      case 0:
        return ProductionTab(simulation: sim, state: state, cubit: cubit);
      case 1:
        return PricesTab(simulation: sim, state: state, cubit: cubit);
      case 2:
        return PurchasesTab(simulation: sim, state: state, cubit: cubit);
      case 3:
        return StaffTab(simulation: sim, state: state, cubit: cubit);
      case 4:
        return EquipmentTab(simulation: sim, state: state, cubit: cubit);
      case 5:
        return FinanceTab(simulation: sim, state: state, cubit: cubit);
      case 6:
        return ExpansionTab(simulation: sim, state: state, cubit: cubit);
      default:
        return Center(
          child: Padding(
            padding: AppSpacing.screenPadding,
            child: EmptyState(
              icon: Icons.construction_outlined,
              title: _tabTitles[state.selectedTabIndex],
              message:
                  'Раздел управления «${_tabTitles[state.selectedTabIndex]}» реализуется в следующей задаче (T37)',
            ),
          ),
        );
    }
  }
}
