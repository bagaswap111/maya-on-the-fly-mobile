import 'package:flutter/material.dart';
import '../features/settings/data/database/daos/profile_dao.dart';

class ThemeNotifier extends ChangeNotifier {
  static final ThemeNotifier instance = ThemeNotifier._();
  ThemeNotifier._();

  final ProfileDao _dao = ProfileDao();
  ThemeMode _themeMode = ThemeMode.system;

  ThemeMode get themeMode => _themeMode;

  Future<void> load() async {
    final profile = await _dao.getProfile('default');
    final theme = profile?['theme'] as String? ?? 'system';
    _themeMode = _stringToThemeMode(theme);
    notifyListeners();
  }

  Future<void> setTheme(String theme) async {
    _themeMode = _stringToThemeMode(theme);
    notifyListeners();
    await _dao.upsertProfile({
      'id': 'default',
      'name': '',
      'email': '',
      'signature': '',
      'mode': 'writer',
      'theme': theme,
      'code_theme': 'github-dark',
      'font_size': 16,
      'created_at': DateTime.now().millisecondsSinceEpoch,
      'updated_at': DateTime.now().millisecondsSinceEpoch,
    });
  }

  ThemeMode _stringToThemeMode(String theme) {
    switch (theme) {
      case 'light': return ThemeMode.light;
      case 'dark': return ThemeMode.dark;
      default: return ThemeMode.system;
    }
  }
}
