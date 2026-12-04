import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/constants/app_theme_palette.dart';

class ThemeProvider extends ChangeNotifier {
  ThemeProvider({
    ThemeMode initialThemeMode = ThemeMode.light,
    AppThemePalette initialPalette = AppThemePalette.defaultPalette,
  })  : _themeMode = initialThemeMode,
        _palette = initialPalette {
    _loadPreferences();
  }

  static const _darkModeKey = 'payocatet_theme_dark_mode';
  static const _paletteKey = 'payocatet_theme_palette_id';

  ThemeMode _themeMode;
  AppThemePalette _palette;

  ThemeMode get themeMode => _themeMode;
  bool get isDarkMode => _themeMode == ThemeMode.dark;
  AppThemePalette get palette => _palette;

  Future<void> _loadPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedDark = prefs.getBool(_darkModeKey);
      final savedPaletteId = prefs.getString(_paletteKey);
      var changed = false;

      if (savedDark != null) {
        final nextMode = savedDark ? ThemeMode.dark : ThemeMode.light;
        if (nextMode != _themeMode) {
          _themeMode = nextMode;
          changed = true;
        }
      }
      if (savedPaletteId != null) {
        final nextPalette = AppThemePalette.byId(savedPaletteId);
        if (nextPalette.id != _palette.id) {
          _palette = nextPalette;
          changed = true;
        }
      }

      if (changed) {
        notifyListeners();
      }
    } catch (_) {
      // Abaikan jika SharedPreferences belum tersedia (mis. di lingkungan test)
    }
  }

  void setDarkMode(bool enabled) {
    final nextMode = enabled ? ThemeMode.dark : ThemeMode.light;
    if (_themeMode == nextMode) return;
    _themeMode = nextMode;
    notifyListeners();
    _saveDarkMode(enabled);
  }

  void setPalette(AppThemePalette nextPalette) {
    if (_palette.id == nextPalette.id) return;
    _palette = nextPalette;
    notifyListeners();
    _savePaletteId(nextPalette.id);
  }

  Future<void> _saveDarkMode(bool enabled) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_darkModeKey, enabled);
    } catch (_) {}
  }

  Future<void> _savePaletteId(String id) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_paletteKey, id);
    } catch (_) {}
  }
}
