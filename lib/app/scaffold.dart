import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../core/layout/breakpoints.dart';
import '../features/cases/view/case_debrief_dialog.dart';
import '../features/simulation/bloc/simulation_bloc.dart';
import 'router.dart';
import 'theme/app_colors.dart';
import 'widgets/desktop_shortcuts.dart';
import 'widgets/desktop_sidebar.dart';
import 'widgets/top_command_bar.dart';

/// Root scaffold adapting between mobile NavigationBar (< 960px)
/// and desktop 2-pane shell (>= 960px).
class AppScaffold extends StatelessWidget {
  const AppScaffold({
    required this.navigationShell,
    this.currentPath,
    super.key,
  });

  final StatefulNavigationShell navigationShell;
  final String? currentPath;

  void _onDestinationSelected(int index) {
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (isDesktopLayout(context)) {
      final path =
          currentPath ?? _fallbackPathForIndex(navigationShell.currentIndex);
      return DesktopScaffold(
        navigationShell: navigationShell,
        currentPath: path,
      );
    }

    final mobileIndex = navigationShell.currentIndex.clamp(0, 4);
    return PopScope(
      canPop: mobileIndex == 0,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && mobileIndex != 0) {
          navigationShell.goBranch(0);
        }
      },
      child: Scaffold(
        body: navigationShell,
        bottomNavigationBar: NavigationBar(
          key: const Key('app_bottom_navigation_bar'),
          selectedIndex: mobileIndex,
          onDestinationSelected: _onDestinationSelected,
          destinations: const [
            NavigationDestination(
              key: Key('nav_destination_home'),
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home),
              label: 'Главная',
            ),
            NavigationDestination(
              key: Key('nav_destination_simulator'),
              icon: Icon(Icons.storefront_outlined),
              selectedIcon: Icon(Icons.storefront),
              label: 'Симулятор',
            ),
            NavigationDestination(
              key: Key('nav_destination_book'),
              icon: Icon(Icons.menu_book_outlined),
              selectedIcon: Icon(Icons.menu_book),
              label: 'Книга',
            ),
            NavigationDestination(
              key: Key('nav_destination_analytics'),
              icon: Icon(Icons.analytics_outlined),
              selectedIcon: Icon(Icons.analytics),
              label: 'Аналитика',
            ),
            NavigationDestination(
              key: Key('nav_destination_more'),
              icon: Icon(Icons.more_horiz_outlined),
              selectedIcon: Icon(Icons.more_horiz),
              label: 'Ещё',
            ),
          ],
        ),
      ),
    );
  }

  String _fallbackPathForIndex(int index) => switch (index) {
    0 => AppRoutePaths.home,
    1 => AppRoutePaths.simulator,
    2 => AppRoutePaths.book,
    3 => AppRoutePaths.analytics,
    4 => AppRoutePaths.more,
    5 => AppRoutePaths.cases,
    _ => AppRoutePaths.simulator,
  };
}

/// Постоянный каркас десктопной версии:
/// - слева боковая панель ([DesktopSidebar], `220px` или `68px` при 960–1180px)
/// - сверху командная панель ([TopCommandBar], `60px`)
/// - в центре рабочая область текущего маршрута
/// - глобальные горячие клавиши ([DesktopShortcuts]) и слушатель событий/краха.
class DesktopScaffold extends StatefulWidget {
  const DesktopScaffold({
    required this.navigationShell,
    required this.currentPath,
    super.key,
  });

  final StatefulNavigationShell navigationShell;
  final String currentPath;

  static DesktopScaffold? maybeOf(BuildContext context) {
    return context.findAncestorWidgetOfExactType<DesktopScaffold>();
  }

  @override
  State<DesktopScaffold> createState() => _DesktopScaffoldState();
}

class _DesktopScaffoldState extends State<DesktopScaffold> {
  String? _shownDebriefKey;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final compactSidebar = width < kExpandedSidebarBreakpoint;
    final isIdle = context.select<SimulationBloc, bool>(
      (b) => b.state.view == null,
    );

    return BlocListener<SimulationBloc, SimulationState>(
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
        final prevEval = previous.view?.caseEvaluation;
        final currEval = current.view?.caseEvaluation;
        final prevFinished =
            prevEval != null &&
            (prevEval.isTermCompleted || prevEval.isCollapsed);
        final currFinished =
            currEval != null &&
            (currEval.isTermCompleted || currEval.isCollapsed);
        return enteredEvent ||
            enteredCollapse ||
            currFinished ||
            (prevFinished && !currFinished);
      },
      listener: (context, state) {
        if (ModalRoute.of(context)?.isCurrent != true) return;
        final router = GoRouter.maybeOf(context);
        final topPath = router?.routerDelegate.currentConfiguration.uri.path;
        final eval = state.view?.caseEvaluation;
        final isCaseFinished =
            eval != null && (eval.isTermCompleted || eval.isCollapsed);

        if (!isCaseFinished) {
          _shownDebriefKey = null;
        } else {
          final debriefKey =
              '${eval.caseDefinition.id}_${eval.elapsedMonths}_${eval.isCollapsed}';
          if (_shownDebriefKey != debriefKey) {
            _shownDebriefKey = debriefKey;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (!mounted) return;
              final simBloc = context.read<SimulationBloc>();
              final currentView = simBloc.state.view;
              final currentEval = currentView?.caseEvaluation;
              if (currentView == null || currentEval == null) return;
              showDialog<void>(
                context: context,
                barrierDismissible: false,
                builder: (_) => CaseDebriefDialog(
                  evaluation: currentEval,
                  simView: currentView,
                  simulation: simBloc.simulation,
                ),
              );
            });
          }
          return;
        }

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
      child: DesktopShortcuts(
        child: Scaffold(
          key: const Key('desktop_scaffold'),
          backgroundColor: AppColors.background,
          body: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DesktopSidebar(
                currentPath: widget.currentPath,
                compact: compactSidebar,
                isIdle: isIdle,
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const TopCommandBar(),
                    Expanded(child: widget.navigationShell),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
