import 'package:flutter/material.dart';
import '../services/app_theme.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  static const _green = Color(0xFF117A4B);

  static String _label(ThemeMode m) {
    switch (m) {
      case ThemeMode.system:
        return 'System';
      case ThemeMode.light:
        return 'Light';
      case ThemeMode.dark:
        return 'Dark';
    }
  }

  Future<void> _set(BuildContext context, ThemeMode m) async {
    await AppTheme.save(m);
    if (!context.mounted) return;
    Navigator.of(context).pushNamedAndRemoveUntil('/home', (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    final current = AppTheme.mode;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Settings'),
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.ink,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 8),
            child: Text(
              'Appearance',
              style: TextStyle(fontSize: 13, color: AppColors.muted),
            ),
          ),
          Container(
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              children: [
                for (final m in ThemeMode.values)
                  ListTile(
                    title: Text(_label(m), style: TextStyle(color: AppColors.ink)),
                    trailing: m == current ? const Icon(Icons.check, color: _green) : null,
                    onTap: () => _set(context, m),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
