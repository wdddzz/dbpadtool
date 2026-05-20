import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'widgets/main_layout.dart';
import 'services/app_state.dart';

void main() {
  runApp(const DbToolsApp());
}

class DbToolsApp extends StatelessWidget {
  const DbToolsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => AppState(),
      child: MaterialApp(
        title: 'dbpadtool',
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
          useMaterial3: true,
          visualDensity: VisualDensity.compact,
          fontFamily: 'Roboto',
        ),
        home: const MainLayout(),
        debugShowCheckedModeBanner: false,
      ),
    );
  }
}
