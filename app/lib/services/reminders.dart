import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

class Reminders {
  static final _plugin = FlutterLocalNotificationsPlugin();
  static Future<bool?>? _ready;
  static Future<bool?> init() => _ready ??= _plugin.initialize(
    settings: const InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      ),
    ),
  );
  static int _id(String id) =>
      id.codeUnits.fold<int>(17, (h, c) => (31 * h + c) & 0x7fffffff);

  static Future<bool> enable() async {
    await init();
    return await _plugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >()
            ?.requestNotificationsPermission() ??
        await _plugin
            .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin
            >()
            ?.requestPermissions(alert: true, sound: true) ??
        false;
  }

  static Future<void> cancel(String id) async {
    await init();
    await _plugin.cancel(id: _id(id));
  }

  static Future<void> schedule(String id, DateTime due) async {
    await init();
    await _plugin.zonedSchedule(
      id: _id(id),
      scheduledDate: tz.TZDateTime.from(due, tz.UTC),
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails('review', 'Study reminders'),
        iOS: DarwinNotificationDetails(),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      title: 'Lecture Notes',
      body: 'Time to go over the outline of your lecture.',
    );
  }
}
