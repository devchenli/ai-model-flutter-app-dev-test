import 'package:flutter/material.dart';

import 'pages/home_page.dart';
import 'state/task_store.dart';

void main() {
  runApp(const MyTasksApp());
}

class MyTasksApp extends StatelessWidget {
  const MyTasksApp({super.key, this.storeOverride});

  /// Optional injected store, used by tests.
  final TaskStore? storeOverride;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'My Tasks',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF4F6DF5)),
        scaffoldBackgroundColor: const Color(0xFFF5F6FA),
        fontFamily: 'Roboto',
      ),
      home: HomePage(store: storeOverride ?? TaskStore()),
    );
  }
}
