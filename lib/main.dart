import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'core/app_state.dart';
import 'core/config.dart';
import 'screens/home_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final appState = AppState();
  await appState.init();
  runApp(KhayrUmmahApp(appState: appState));
  appState.startSync();
}

class KhayrUmmahApp extends StatelessWidget {
  final AppState appState;
  const KhayrUmmahApp({super.key, required this.appState});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: appState,
      builder: (_, __) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: AppConfig.appName,
          locale: const Locale('ar', 'SY'),
          supportedLocales: const [Locale('ar', 'SY'), Locale('ar')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          themeMode: appState.isDark ? ThemeMode.dark : ThemeMode.light,
          theme: ThemeData(
            useMaterial3: true,
            brightness: Brightness.light,
            colorScheme: ColorScheme.fromSeed(
              seedColor: AppConfig.primaryBlue,
              primary: AppConfig.primaryBlue,
              secondary: AppConfig.gold,
            ),
            scaffoldBackgroundColor: const Color(0xFFF1F5F9),
            cardTheme: CardThemeData(
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              color: Colors.white,
            ),
            appBarTheme: const AppBarTheme(
              backgroundColor: AppConfig.primaryBlue,
              foregroundColor: Colors.white,
              elevation: 0,
              centerTitle: true,
            ),
          ),
          darkTheme: ThemeData(
            useMaterial3: true,
            brightness: Brightness.dark,
            colorScheme: ColorScheme.fromSeed(
              seedColor: AppConfig.lightBlue,
              brightness: Brightness.dark,
              primary: AppConfig.lightBlue,
              secondary: AppConfig.lightGold,
            ),
            scaffoldBackgroundColor: AppConfig.deepNavy,
            cardTheme: CardThemeData(
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              color: AppConfig.darkSurface,
            ),
            appBarTheme: const AppBarTheme(
              backgroundColor: AppConfig.darkSurface,
              foregroundColor: Colors.white,
              elevation: 0,
              centerTitle: true,
            ),
          ),
          home: HomeScreen(appState: appState),
        );
      },
    );
  }
}
