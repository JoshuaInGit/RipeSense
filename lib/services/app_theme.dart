import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppTheme {
  static const _key = 'theme_mode';
  static final ValueNotifier<ThemeMode> notifier = ValueNotifier<ThemeMode>(ThemeMode.system);

  static ThemeMode get mode => notifier.value;

  static bool get isDark {
    if (mode == ThemeMode.dark) return true;
    if (mode == ThemeMode.light) return false;
    return WidgetsBinding.instance.platformDispatcher.platformBrightness == Brightness.dark;
  }

  static Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_key);
      notifier.value = ThemeMode.values.firstWhere(
        (m) => m.name == saved,
        orElse: () => ThemeMode.system,
      );
    } catch (_) {
      notifier.value = ThemeMode.system;
    }
  }

  static Future<void> save(ThemeMode m) async {
    notifier.value = m;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_key, m.name);
    } catch (_) {}
  }
}

class AppColors {
  static bool get _d => AppTheme.isDark;
  static Color get background => _d ? const Color(0xFF000000) : const Color(0xFFF2F2F7);
  static Color get surface => _d ? const Color(0xFF1C1C1E) : Colors.white;
  static Color get chip => _d ? const Color(0xFF2C2C2E) : const Color(0xFFF2F2F2);
  static Color get line => _d ? const Color(0xFF3A3A3C) : const Color(0xFFD1D1D6);
  static Color get ink => _d ? const Color(0xFFF2F2F7) : const Color(0xFF1C1C1E);
  static Color get label => _d ? const Color(0xFFEBEBF5) : const Color(0xFF3C3C43);
  static Color get muted => const Color(0xFF8E8E93);
  static Color tint(Color c) => c.withValues(alpha: _d ? 0.22 : 0.12);
}
