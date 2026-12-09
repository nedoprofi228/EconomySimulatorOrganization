import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/layout/breakpoints.dart';
import '../../cases/view/cases_launcher_page.dart';
import '../../simulation/bloc/simulation_bloc.dart';
import '../widgets/first_launch_view.dart';
import '../widgets/home_dashboard_view.dart';

/// Вкладка 1: Главная страница приложения (макеты 01_home.png и N25_first_launch.png).
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final simState = context.watch<SimulationBloc>().state;
    final isIdle = simState.status == SimulationStatus.idle;

    if (isIdle && isDesktopLayout(context)) {
      return const CasesLauncherPage(embedded: true);
    }

    return Scaffold(
      body: SafeArea(
        child: isIdle
            ? const FirstLaunchView()
            : HomeDashboardView(simState: simState),
      ),
    );
  }
}
