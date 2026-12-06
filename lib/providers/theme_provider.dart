import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/enums.dart';

class ThemeProvider extends ChangeNotifier {
  static const String _prefKey = 'safebunk_theme_id';

  SafeBunkThemeId _themeId = SafeBunkThemeId.mintDefault;

  SafeBunkThemeId get themeId => _themeId;

  Future<void> loadSavedTheme() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_prefKey);
      if (saved != null) {
        _themeId = SafeBunkThemeId.fromString(saved);
        notifyListeners();
      }
    } catch (_) {}
  }

  Future<void> setTheme(SafeBunkThemeId newThemeId) async {
    if (_themeId == newThemeId) return;
    _themeId = newThemeId;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefKey, newThemeId.value);
    } catch (_) {}
  }
}
