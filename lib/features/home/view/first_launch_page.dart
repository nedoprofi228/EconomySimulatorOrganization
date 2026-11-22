import 'package:flutter/material.dart';
import '../widgets/first_launch_view.dart';

/// Отдельный экран первого запуска (макет N25_first_launch.png).
class FirstLaunchPage extends StatelessWidget {
  const FirstLaunchPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: SafeArea(child: FirstLaunchView()));
  }
}
