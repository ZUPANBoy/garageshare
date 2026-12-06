import 'package:shared_preferences/shared_preferences.dart';

/// Device-wide app settings (not per user), kept in SharedPreferences.
class SettingsRepository {
  static const _themeKey = 'theme_mode';

  Future<String?> loadThemeMode() async => (await SharedPreferences.getInstance()).getString(_themeKey);

  Future<void> saveThemeMode(String mode) async =>
      (await SharedPreferences.getInstance()).setString(_themeKey, mode);
}
