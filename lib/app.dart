import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'data/sleep_repository.dart';
import 'screens/home_shell.dart';
import 'theme/app_theme.dart';

class SleepTrackerApp extends StatelessWidget {
  const SleepTrackerApp({required this.repository, super.key});

  final SleepRepository repository;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '眠迹',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.build(),
      locale: const Locale('zh', 'CN'),
      supportedLocales: const [Locale('zh', 'CN'), Locale('en', 'US')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: HomeShell(repository: repository),
    );
  }
}
