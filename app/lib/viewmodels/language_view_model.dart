import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/lang.dart';
import '../repositories/settings_repository.dart';

/// App language (S-15 »Jezik« / "Language"): English by default, Slovenian on request.
class LanguageViewModel extends ChangeNotifier {
  LanguageViewModel(this._settings);
  final SettingsRepository _settings;

  AppLanguage get language => Lang.current;

  /// Reads the saved choice and applies it before the first frame.
  static Future<void> applySaved(SettingsRepository settings) async {
    final saved = await settings.loadLanguage();
    await _apply(AppLanguage.values.firstWhere((l) => l.name == saved, orElse: () => AppLanguage.en));
  }

  static Future<void> _apply(AppLanguage l) async {
    Lang.current = l;
    Intl.defaultLocale = Lang.locale;
    await initializeDateFormatting(Lang.locale);
  }

  Future<void> setLanguage(AppLanguage l) async {
    if (l == Lang.current) return;
    await _apply(l);
    notifyListeners();
    await _settings.saveLanguage(l.name);
  }
}
