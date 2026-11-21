import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'router.dart';
import 'theme/app_theme.dart';

/// Root application widget configuring theme and GoRouter.
class EconomicLabApp extends StatelessWidget {
  const EconomicLabApp({super.key, this.router});

  final GoRouter? router;

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Экономическая лаборатория',
      theme: AppTheme.lightTheme,
      routerConfig: router ?? appRouter,
      debugShowCheckedModeBanner: false,
    );
  }
}
