import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../features/book/cubit/book_progress_cubit.dart';
import '../features/simulation/bloc/simulation_bloc.dart';
import 'router.dart';
import 'theme/app_theme.dart';

/// Root application widget configuring theme, root blocs, and GoRouter.
class EconomicLabApp extends StatelessWidget {
  const EconomicLabApp({
    super.key,
    this.router,
    this.simulationBloc,
    this.bookProgressCubit,
  });

  final GoRouter? router;
  final SimulationBloc? simulationBloc;
  final BookProgressCubit? bookProgressCubit;

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<SimulationBloc>(
          create: (context) => simulationBloc ?? SimulationBloc(),
        ),
        BlocProvider<BookProgressCubit>(
          create: (context) => bookProgressCubit ?? BookProgressCubit(),
        ),
      ],
      child: MaterialApp.router(
        title: 'Экономическая лаборатория',
        theme: AppTheme.lightTheme,
        routerConfig: router ?? appRouter,
        debugShowCheckedModeBanner: false,
      ),
    );
  }
}
