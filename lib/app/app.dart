import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../core/storage/save_storage.dart';
import '../features/book/cubit/book_progress_cubit.dart';
import '../features/simulation/bloc/simulation_bloc.dart';
import 'router.dart';
import 'theme/app_theme.dart';
import 'ui_scale.dart';

/// Root application widget configuring theme, root blocs, UI scaling, and GoRouter.
class EconomicLabApp extends StatefulWidget {
  const EconomicLabApp({
    super.key,
    this.router,
    this.simulationBloc,
    this.bookProgressCubit,
    this.saveStorage,
    this.uiScaleController,
  });

  final GoRouter? router;
  final SimulationBloc? simulationBloc;
  final BookProgressCubit? bookProgressCubit;
  final SaveStorage? saveStorage;
  final UiScaleController? uiScaleController;

  @override
  State<EconomicLabApp> createState() => _EconomicLabAppState();
}

class _EconomicLabAppState extends State<EconomicLabApp> {
  late final SaveStorage _storage;
  late final UiScaleController _scaleController;
  late final bool _ownsScaleController;

  @override
  void initState() {
    super.initState();
    _storage = widget.saveStorage ?? SaveStorage();
    if (widget.uiScaleController != null) {
      _scaleController = widget.uiScaleController!;
      _ownsScaleController = false;
    } else {
      _scaleController = UiScaleController(saveStorage: _storage)..load();
      _ownsScaleController = true;
    }
  }

  @override
  void dispose() {
    if (_ownsScaleController) {
      _scaleController.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return UiScaleScope(
      controller: _scaleController,
      child: MultiBlocProvider(
        providers: [
          if (widget.simulationBloc != null)
            BlocProvider<SimulationBloc>.value(value: widget.simulationBloc!)
          else
            BlocProvider<SimulationBloc>(
              create: (context) => SimulationBloc(saveStorage: _storage),
            ),
          if (widget.bookProgressCubit != null)
            BlocProvider<BookProgressCubit>.value(
              value: widget.bookProgressCubit!,
            )
          else
            BlocProvider<BookProgressCubit>(
              create: (context) => BookProgressCubit(saveStorage: _storage),
            ),
        ],
        child: _AppLifecycleWatcher(
          child: MaterialApp.router(
            title: 'Экономическая лаборатория',
            theme: AppTheme.lightTheme,
            routerConfig: widget.router ?? appRouter,
            debugShowCheckedModeBanner: false,
            builder: (context, child) {
              if (child == null) return const SizedBox.shrink();
              return ListenableBuilder(
                listenable: _scaleController,
                builder: (context, _) {
                  final rawSize = MediaQuery.sizeOf(context);
                  _scaleController.recordWindowSize(rawSize);
                  final scale = _scaleController.effectiveScale(rawSize);
                  return buildScaledAppViewport(
                    context: context,
                    child: child,
                    scale: scale,
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }
}

class _AppLifecycleWatcher extends StatefulWidget {
  final Widget child;
  const _AppLifecycleWatcher({required this.child});

  @override
  State<_AppLifecycleWatcher> createState() => _AppLifecycleWatcherState();
}

class _AppLifecycleWatcherState extends State<_AppLifecycleWatcher>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      context.read<SimulationBloc>().add(const AppLifecyclePaused());
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
