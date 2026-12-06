import 'package:material_ui/material_ui.dart';

import '../repositories/settings_repository.dart';

/// Light, dark or system appearance (S-15 »Videz«).
class ThemeViewModel extends ChangeNotifier {
  ThemeViewModel(this._settings);
  final SettingsRepository _settings;

  ThemeMode mode = ThemeMode.system;

  Future<void> load() async {
    final saved = await _settings.loadThemeMode();
    mode = ThemeMode.values.firstWhere((m) => m.name == saved, orElse: () => ThemeMode.system);
    notifyListeners();
  }

  Future<void> setMode(ThemeMode m) async {
    mode = m;
    notifyListeners();
    await _settings.saveThemeMode(m.name);
  }
}
