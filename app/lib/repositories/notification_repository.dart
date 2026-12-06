import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../l10n/lang.dart';

/// Device notifications (US-11).
abstract class NotificationRepository {
  /// Asks for POST_NOTIFICATIONS (Android 13+). Returns true when notifications may be shown.
  Future<bool> requestPermission();
  Future<bool> isPermitted();
  Future<void> show(int id, String title, String body);
}

class LocalNotificationRepository implements NotificationRepository {
  final _plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  static NotificationDetails get _details => NotificationDetails(
    android: AndroidNotificationDetails(
      'service_reminders',
      tr('Opomniki za servis', 'Service reminders'),
      channelDescription: tr('Opomniki, ko se bliža ali zamuja servis vozila', 'Reminders when a vehicle service is due soon or overdue'),
      importance: Importance.defaultImportance,
    ),
  );

  AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();

  Future<void> _init() async {
    if (_initialized) return;
    await _plugin.initialize(
      settings: const InitializationSettings(android: AndroidInitializationSettings('@mipmap/ic_launcher')),
    );
    _initialized = true;
  }

  @override
  Future<bool> requestPermission() async {
    try {
      await _init();
      return await _android?.requestNotificationsPermission() ?? false;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> isPermitted() async {
    try {
      await _init();
      return await _android?.areNotificationsEnabled() ?? false;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> show(int id, String title, String body) async {
    await _init();
    await _plugin.show(id: id, title: title, body: body, notificationDetails: _details);
  }
}
