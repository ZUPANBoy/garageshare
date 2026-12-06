import 'package:shared_preferences/shared_preferences.dart';

/// Device-wide app settings (not per user), kept in SharedPreferences.
class SettingsRepository {
  static const _themeKey = 'theme_mode';
  static const _languageKey = 'language';

  Future<String?> loadLanguage() async => (await SharedPreferences.getInstance()).getString(_languageKey);

  Future<void> saveLanguage(String code) async =>
      (await SharedPreferences.getInstance()).setString(_languageKey, code);

  Future<String?> loadThemeMode() async => (await SharedPreferences.getInstance()).getString(_themeKey);

  Future<void> saveThemeMode(String mode) async =>
      (await SharedPreferences.getInstance()).setString(_themeKey, mode);
}
