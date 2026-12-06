// UI language. English is the default; Slovenian can be chosen in S-15 »Jezik« / "Language".
// Pure Dart, so logic/ (validation messages, due reasons) can use it too.

enum AppLanguage { en, sl }

class Lang {
  static AppLanguage current = AppLanguage.en;

  static bool get isSl => current == AppLanguage.sl;

  /// intl locale for numbers and dates.
  static String get locale => isSl ? 'sl_SI' : 'en_IE';
}

/// Text in the current language: `tr('Garaža', 'Garage')`.
String tr(String sl, String en) => Lang.isSl ? sl : en;
