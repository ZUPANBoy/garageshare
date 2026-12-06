import 'package:flutter_test/flutter_test.dart';
import 'package:garageshare/logic/reminders.dart';
import 'package:garageshare/logic/service_due.dart';

ReminderItem item(String key, DueStatus s) => ReminderItem(key: key, title: key, status: s);

void main() {
  test('tasks that move into KMALU or ZAMUDA are reminded', () {
    final r = checkReminders(
      [item('a', DueStatus.soon), item('b', DueStatus.overdue), item('c', DueStatus.ok), item('d', DueStatus.noData)],
      {},
    );
    expect(r.toRemind.map((i) => i.key), ['a', 'b']);
    expect(r.newStates, {'a': 'soon', 'b': 'overdue', 'c': 'ok', 'd': 'noData'});
  });

  test('same state is not reminded twice, KMALU -> ZAMUDA is', () {
    final r = checkReminders(
      [item('a', DueStatus.soon), item('b', DueStatus.overdue)],
      {'a': 'soon', 'b': 'soon'},
    );
    expect(r.toRemind.map((i) => i.key), ['b']);
  });

  test('after a new record (OK) the task can be reminded again later', () {
    final first = checkReminders([item('a', DueStatus.ok)], {'a': 'overdue'});
    expect(first.toRemind, isEmpty);
    final later = checkReminders([item('a', DueStatus.soon)], first.newStates);
    expect(later.toRemind, hasLength(1));
  });
}
