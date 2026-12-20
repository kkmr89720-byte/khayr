import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'core/app_state.dart';
import 'core/config.dart';
import 'core/ku_glass.dart';
import 'core/notifications_service.dart';
import 'screens/home_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final appState = AppState();
  await appState.init();
  runApp(KhayrUmmahApp(appState: appState));
  appState.startSync();
  // Request notification & exact alarm permissions once on first open (Android 13+/14+ & MagicOS)
  NotificationsService.requestPermissionOnceOnFirstOpen();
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
            fontFamily: 'ThmanyahSans',
            brightness: Brightness.light,
            colorScheme: ColorScheme.fromSeed(
              seedColor: KuPalette.btnStudentB,
              primary: KuPalette.btnStudentB,
              secondary: KuPalette.btnGoldB,
              onSurface: KuPalette.textLight,
            ),
            scaffoldBackgroundColor: KuPalette.bgLightB,
            cardTheme: CardThemeData(
              elevation: 0,
              color: Colors.white.withValues(alpha: 0.72),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(22),
                side: BorderSide(color: Colors.white.withValues(alpha: 0.85)),
              ),
            ),
            dialogTheme: DialogThemeData(
              backgroundColor: const Color(0xFFF3F7FA),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(26),
              ),
            ),
            appBarTheme: const AppBarTheme(
              backgroundColor: Color(0xE8EEF4F8),
              foregroundColor: KuPalette.textLight,
              elevation: 0,
              scrolledUnderElevation: 0,
              centerTitle: true,
              titleTextStyle: TextStyle(
                fontFamily: 'ThmanyahSans',
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: KuPalette.textLight,
              ),
            ),
            inputDecorationTheme: InputDecorationTheme(
              filled: true,
              fillColor: Colors.white.withValues(alpha: 0.72),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(
                  color: Colors.white.withValues(alpha: 0.9),
                ),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(
                  color: KuPalette.btnStudentA.withValues(alpha: 0.25),
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(
                  color: KuPalette.btnStudentB,
                  width: 1.5,
                ),
              ),
            ),
          ),
          darkTheme: ThemeData(
            useMaterial3: true,
            fontFamily: 'ThmanyahSans',
            brightness: Brightness.dark,
            colorScheme: ColorScheme.fromSeed(
              seedColor: KuPalette.blobSky,
              brightness: Brightness.dark,
              primary: KuPalette.blobSky,
              secondary: KuPalette.btnGoldA,
              onSurface: KuPalette.textDark,
            ),
            scaffoldBackgroundColor: KuPalette.bgDarkB,
            cardTheme: CardThemeData(
              elevation: 0,
              color: const Color(0xFF101C28).withValues(alpha: 0.78),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(22),
                side: BorderSide(
                  color: KuPalette.blobSky.withValues(alpha: 0.18),
                ),
              ),
            ),
            dialogTheme: DialogThemeData(
              backgroundColor: const Color(0xFF102030),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(26),
              ),
            ),
            appBarTheme: const AppBarTheme(
              backgroundColor: Color(0xD80E1B28),
              foregroundColor: KuPalette.textDark,
              elevation: 0,
              scrolledUnderElevation: 0,
              centerTitle: true,
              titleTextStyle: TextStyle(
                fontFamily: 'ThmanyahSans',
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: KuPalette.textDark,
              ),
            ),
            inputDecorationTheme: InputDecorationTheme(
              filled: true,
              fillColor: const Color(0xFF142434).withValues(alpha: 0.78),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(
                  color: KuPalette.blobSky.withValues(alpha: 0.22),
                ),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(
                  color: KuPalette.blobSky.withValues(alpha: 0.22),
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(
                  color: KuPalette.blobSky,
                  width: 1.5,
                ),
              ),
            ),
          ),
          // Responsive container: phone keeps full width; tablets center comfortably
          builder: (context, child) {
            if (kIsWeb) {
              return Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 760),
                  child: child,
                ),
              );
            }
            return child!;
          },
          home: HomeScreen(appState: appState),
        );
      },
    );
  }
}
