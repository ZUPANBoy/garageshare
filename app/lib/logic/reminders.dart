// US-11: which tasks need a reminder. A reminder is due when a task moves into KMALU or ZAMUDA
// (compared with the state at the last check), so the same state is not reminded twice.

import 'service_due.dart';

class ReminderItem {
  const ReminderItem({required this.key, required this.title, required this.status});

  /// Stable key, e.g. `vehicleId/taskId`.
  final String key;
  final String title;
  final DueStatus status;
}

class ReminderCheck {
  const ReminderCheck(this.toRemind, this.newStates);

  /// Items that just moved into KMALU or ZAMUDA.
  final List<ReminderItem> toRemind;

  /// States to store for the next check.
  final Map<String, String> newStates;
}

ReminderCheck checkReminders(List<ReminderItem> items, Map<String, String> previous) {
  final remind = <ReminderItem>[];
  // Keep states of items not in this check (e.g. a vehicle whose log has not loaded yet), or they
  // would look new on the next check and be reminded again.
  final states = <String, String>{...previous};
  for (final i in items) {
    states[i.key] = i.status.name;
    final urgent = i.status == DueStatus.soon || i.status == DueStatus.overdue;
    if (urgent && previous[i.key] != i.status.name) remind.add(i);
  }
  return ReminderCheck(remind, states);
}
