import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'screens/splash_Screen.dart';
import 'screens/home.dart';
import 'screens/tutorial.dart';
import 'screens/analyze.dart';
import 'screens/fruit_picker.dart';
import 'screens/history.dart';
import 'screens/aboutUs.dart';
import 'screens/settings.dart';
import 'screens/device_status.dart';
import 'services/app_theme.dart';
import 'services/bluetooth_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppTheme.load();
  runApp(
    ChangeNotifierProvider(
      create: (_) => BluetoothService(),
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  static ThemeData _light() => ThemeData(
        useMaterial3: true,
        brightness: Brightness.light,
        fontFamily: 'Inter',
        colorSchemeSeed: const Color(0xFF117a4b),
        scaffoldBackgroundColor: const Color(0xFFF2F2F7),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.white,
          foregroundColor: Color(0xFF1C1C1E),
          elevation: 0,
          scrolledUnderElevation: 0,
          centerTitle: true,
          titleTextStyle: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w600,
            color: Color(0xFF1C1C1E),
          ),
        ),
      );

  static ThemeData _dark() => ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        fontFamily: 'Inter',
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF117a4b),
          brightness: Brightness.dark,
          surface: const Color(0xFF1C1C1E),
          onSurface: const Color(0xFFF2F2F7),
        ),
        textTheme: ThemeData.dark().textTheme.apply(
              bodyColor: const Color(0xFFF2F2F7),
              displayColor: const Color(0xFFF2F2F7),
            ),
        scaffoldBackgroundColor: const Color(0xFF000000),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF1C1C1E),
          foregroundColor: Color(0xFFF2F2F7),
          elevation: 0,
          scrolledUnderElevation: 0,
          centerTitle: true,
          titleTextStyle: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w600,
            color: Color(0xFFF2F2F7),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: AppTheme.notifier,
      builder: (context, mode, _) => MaterialApp(
        title: 'Ripe Sense',
        debugShowCheckedModeBanner: false,
        theme: _light(),
        darkTheme: _dark(),
        themeMode: mode,
        builder: (context, child) => Stack(
          children: [
            Listener(
              behavior: HitTestBehavior.translucent,
              onPointerDown: (_) => FloatingDeviceStatus.collapse(),
              child: child!,
            ),
            const FloatingDeviceStatus(),
          ],
        ),
        home: const SplashScreen(),
        routes: {
          '/home': (context) => const HomeScreen(),
          '/tutorial': (context) => const TutorialScreen(),
          '/analyze': (context) => const FruitPickerScreen(),
          '/history': (context) => const HistoryScreen(),
          '/aboutUs': (context) => const AboutUsScreen(),
          '/settings': (context) => const SettingsScreen(),
        },
      ),
    );
  }
}
