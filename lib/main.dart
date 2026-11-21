import 'package:flutter/material.dart';

void main() {
  runApp(const EconomicLabApp());
}

class EconomicLabApp extends StatelessWidget {
  const EconomicLabApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      title: 'Экономическая лаборатория',
      home: Scaffold(body: Center(child: Text('Экономическая лаборатория'))),
    );
  }
}
