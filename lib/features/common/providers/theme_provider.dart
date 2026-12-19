import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:true_travels/utils/theme_manager.dart';

/// Application-wide theme state managed via Provider and persisted in [SharedPreferences].
/// Synchronizes bidirectionally with [ThemeManager] to preserve existing callers.
class ThemeProvider extends ChangeNotifier {
  static const String themeModeKey = 'app_theme_mode';

  ThemeProvider({ThemeMode? initialMode}) {
    if (initialMode != null && ThemeManager.themeMode.value != initialMode) {
      ThemeManager.setThemeMode(initialMode);
    }
    ThemeManager.themeMode.addListener(_onExternalThemeChanged);
  }

  ThemeMode get themeMode => ThemeManager.themeMode.value;
  bool get isDark => themeMode == ThemeMode.dark;

  /// Reads the saved [ThemeMode] from [SharedPreferences] before app startup.
  static Future<ThemeMode> loadSavedThemeMode() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(themeModeKey);
      final mode = saved == 'dark' ? ThemeMode.dark : ThemeMode.light;
      ThemeManager.setThemeMode(mode);
      return mode;
    } on MissingPluginException {
      return ThemeManager.themeMode.value;
    } on PlatformException {
      return ThemeManager.themeMode.value;
    } catch (_) {
      return ThemeManager.themeMode.value;
    }
  }

  /// Loads and applies the persisted [ThemeMode] into the active provider.
  Future<void> loadThemeMode() async {
    await loadSavedThemeMode();
  }

  /// Updates the global [ThemeMode] immediately and persists it to [SharedPreferences].
  Future<void> setThemeMode(ThemeMode mode) async {
    if (ThemeManager.themeMode.value != mode) {
      ThemeManager.setThemeMode(mode);
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        themeModeKey,
        mode == ThemeMode.dark ? 'dark' : 'light',
      );
    } on MissingPluginException {
      // Ignore in headless test environments without platform channels.
    } on PlatformException {
      // Ignore storage write failures cleanly.
    } catch (_) {
      // Ignore storage write failures cleanly.
    }
  }

  Future<void> toggleTheme() async {
    await setThemeMode(isDark ? ThemeMode.light : ThemeMode.dark);
  }

  void _onExternalThemeChanged() {
    notifyListeners();
  }

  @override
  void dispose() {
    ThemeManager.themeMode.removeListener(_onExternalThemeChanged);
    super.dispose();
  }
}
