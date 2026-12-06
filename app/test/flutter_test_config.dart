// Runs before every test file. Most tests check the Slovenian texts from the Gherkin scenarios
// in docs/SPECIFIKACIJA.md, so they run in Slovenian; language_test.dart covers English.

import 'dart:async';

import 'package:garageshare/l10n/lang.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';

Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  Lang.current = AppLanguage.sl;
  Intl.defaultLocale = 'sl_SI';
  await initializeDateFormatting('sl_SI');
  await initializeDateFormatting('en_IE');
  await testMain();
}
