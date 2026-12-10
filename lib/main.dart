import 'package:flutter/material.dart';

import 'app.dart';
import 'data/sleep_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    final repository = await SleepRepository.open();
    runApp(SleepTrackerApp(repository: repository));
  } catch (error) {
    debugPrint('Database initialization failed: $error');
    runApp(DatabaseErrorApp(error: error));
  }
}

class DatabaseErrorApp extends StatelessWidget {
  const DatabaseErrorApp({required this.error, super.key});

  final Object error;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.storage_rounded, size: 54),
                const SizedBox(height: 20),
                const Text(
                  '无法打开睡眠数据库',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                Text('$error', textAlign: TextAlign.center),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
