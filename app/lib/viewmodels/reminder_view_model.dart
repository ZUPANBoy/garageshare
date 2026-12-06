import 'package:flutter/foundation.dart';

import '../logic/reminders.dart';
import '../logic/service_due.dart';
import '../repositories/local_repository.dart';
import '../repositories/notification_repository.dart';

/// US-11: reminders when a task moves into KMALU or ZAMUDA. Checked whenever the garage or the
/// catalog changes while the app runs. Without the notification permission the reminder is shown
/// only in the app (banner on Domov) and everything else works normally.
class ReminderViewModel extends ChangeNotifier {
  ReminderViewModel(this._local, this._notifications) {
    _ready = _load();
  }

  final LocalRepository _local;
  final NotificationRepository _notifications;
  late final Future<void> _ready;

  bool enabled = false;
  bool permitted = false;
  Map<String, String> _states = {};

  /// Reminders shown in the app (always when the permission is missing).
  List<ReminderItem> inApp = const [];

  Future<void> _load() async {
    enabled = await _local.loadRemindersEnabled();
    _states = await _local.loadReminderStates();
    if (enabled) permitted = await _notifications.isPermitted();
    notifyListeners();
  }

  /// Turning reminders on is the only moment the permission is requested.
  Future<void> setEnabled(bool on) async {
    await _ready;
    enabled = on;
    if (on) permitted = await _notifications.requestPermission();
    await _local.saveRemindersEnabled(on);
    notifyListeners();
  }

  String get statusText {
    if (!enabled) return 'Izklopljeno';
    if (!permitted) return 'Obvestila niso dovoljena, opomniki so prikazani samo v aplikaciji';
    return 'Obvestilo, ko opravilo preide v stanje Kmalu ali Zamuda';
  }

  Future<void> check(List<ReminderItem> items) async {
    await _ready;
    if (items.isEmpty) return;
    final result = checkReminders(items, _states);
    _states = result.newStates;
    await _local.saveReminderStates(_states);
    if (result.toRemind.isEmpty || !enabled) return;

    if (permitted) {
      for (final i in result.toRemind) {
        try {
          await _notifications.show(
            i.key.hashCode & 0x7fffffff,
            i.status == DueStatus.overdue ? 'Servis zamuja' : 'Servis bo kmalu',
            i.title,
          );
        } catch (_) {
          inApp = [...inApp, i];
        }
      }
    } else {
      inApp = [...inApp, ...result.toRemind];
    }
    notifyListeners();
  }

  void dismissInApp() {
    inApp = const [];
    notifyListeners();
  }
}
