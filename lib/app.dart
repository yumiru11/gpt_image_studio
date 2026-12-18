import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'screens/home_shell.dart';
import 'state/app_state.dart';
import 'theme/app_theme.dart';
import 'widgets/background_layer.dart';

/// 应用根组件。
class GptImageApp extends StatelessWidget {
  const GptImageApp({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    return AppScope(
      notifier: state,
      child: ListenableBuilder(
        listenable: state,
        builder: (BuildContext context, Widget? child) {
          return MaterialApp(
            title: 'GPT Image Studio',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light(state.settings),
            darkTheme: AppTheme.dark(state.settings),
            themeMode: state.themeMode,
            locale: const Locale('zh', 'CN'),
            supportedLocales: const <Locale>[Locale('zh', 'CN'), Locale('en')],
            localizationsDelegates: const <LocalizationsDelegate<Object>>[
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            builder: (BuildContext context, Widget? navigator) =>
                BackgroundLayer(child: navigator ?? const SizedBox.shrink()),
            home: const HomeShell(),
          );
        },
      ),
    );
  }
}
