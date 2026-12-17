import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'screens/studio_screen.dart';
import 'state/studio_controller.dart';
import 'theme/studio_theme.dart';

void main() {
  runApp(const InkFlowApp());
}

class InkFlowApp extends StatelessWidget {
  const InkFlowApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => StudioController(),
      child: MaterialApp(
        title: 'InkFlow Studio',
        debugShowCheckedModeBanner: false,
        theme: StudioTheme.darkTheme,
        home: const StudioScreen(),
      ),
    );
  }
}
