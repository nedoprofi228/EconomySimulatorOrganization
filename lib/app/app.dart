import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../features/simulation/bloc/simulation_bloc.dart';
import 'router.dart';
import 'theme/app_theme.dart';

/// Root application widget configuring theme, root blocs, and GoRouter.
class EconomicLabApp extends StatelessWidget {
  const EconomicLabApp({super.key, this.router, this.simulationBloc});

  final GoRouter? router;
  final SimulationBloc? simulationBloc;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<SimulationBloc>(
      create: (context) => simulationBloc ?? SimulationBloc(),
      child: MaterialApp.router(
        title: 'Экономическая лаборатория',
        theme: AppTheme.lightTheme,
        routerConfig: router ?? appRouter,
        debugShowCheckedModeBanner: false,
      ),
    );
  }
}
