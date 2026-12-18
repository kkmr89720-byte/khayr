import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import 'models.dart';

/// Schedules OS-level reminders that fire even when the app is completely closed!
/// Groups multiple pinned circles sharing the same day+time into ONE notification:
///   "حان موعد الحلقات"
class NotificationsService {
  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  static bool _initialized = false;

  static Future<void> init() async {
    if (kIsWeb || _initialized) return; // no OS reminders in the browser
    tz.initializeTimeZones();
    try {
      tz.setLocalLocation(tz.getLocation('Asia/Damascus'));
    } catch (_) {
      tz.setLocalLocation(tz.UTC);
    }

    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );
    const settings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );
    await _plugin.initialize(settings);
    _initialized = true;
  }

  static Future<bool> requestPermission() async {
    if (kIsWeb) return false;
    await init();
    bool granted = true;
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android != null) {
      granted = await android.requestNotificationsPermission() ?? true;
    }
    final ios = _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();
    if (ios != null) {
      granted =
          await ios.requestPermissions(alert: true, badge: true, sound: true) ??
          true;
    }
    return granted;
  }

  static Future<void> showInstantNotification(String title, String body) async {
    if (kIsWeb) return;
    await init();
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'khayr_ummah_alerts',
        'إشعارات جمعية خير أمة',
        channelDescription: 'إعلانات الجمعية وتنبيهات الحلقات',
        importance: Importance.max,
        priority: Priority.high,
      ),
      iOS: DarwinNotificationDetails(presentAlert: true, presentSound: true),
    );
    await _plugin.show(
      DateTime.now().millisecondsSinceEpoch.remainder(100000),
      title,
      body,
      details,
    );
  }

  /// Reschedules exact weekly reminders 1 hour before each pinned circle.
  /// Only circles inside [allowedCircleIds] receive reminders.
  /// If 2+ circles share the exact same weekday & time, one merged alert is scheduled:
  ///   "حان موعد الحلقات"
  static Future<void> syncCircleReminders(
    List<CircleModel> circles,
    Set<String> allowedCircleIds,
  ) async {
    if (kIsWeb) return;
    await init();
    await _plugin.cancelAll();
    if (allowedCircleIds.isEmpty) return;

    // Group by "jsWeekday_hour_minute"
    final Map<String, List<CircleModel>> groups = {};
    for (final c in circles) {
      if (!allowedCircleIds.contains(c.id)) continue;
      if (c.scheduleHour == null) continue;
      final h = c.scheduleHour!;
      final m = c.scheduleMinute ?? 0;
      for (final d in c.scheduleDays) {
        final key = '${d}_${h}_$m';
        groups.putIfAbsent(key, () => []).add(c);
      }
    }

    int notifId = 1000;
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'khayr_ummah_reminders',
        'تذكير مواعيد الحلقات',
        channelDescription: 'تذكير تلقائي قبل موعد الحلقة بساعة',
        importance: Importance.high,
        priority: Priority.high,
      ),
      iOS: DarwinNotificationDetails(presentAlert: true, presentSound: true),
    );

    for (final entry in groups.entries) {
      final parts = entry.key.split('_');
      final jsDay = int.parse(parts[0]); // 0=Sun..6=Sat
      final hour = int.parse(parts[1]);
      final minute = int.parse(parts[2]);

      // Subtract 60 minutes (1 hour before)
      final totalMin = (hour * 60 + minute - 60);
      final remDayOffset = totalMin < 0 ? -1 : 0;
      final normMin = totalMin < 0 ? totalMin + 1440 : totalMin;
      final remHour = normMin ~/ 60;
      final remMinute = normMin % 60;

      // Map JS weekday (0=Sun..6=Sat) -> Dart weekday (1=Mon..7=Sun)
      int remJsDay = (jsDay + remDayOffset) % 7;
      if (remJsDay < 0) remJsDay += 7;
      final dartWeekday = remJsDay == 0 ? DateTime.sunday : remJsDay;

      final scheduled = _nextInstanceOfWeekday(dartWeekday, remHour, remMinute);
      final list = entry.value;
      final title = 'جمعية خير أمة';
      final body = list.length > 1
          ? 'حان موعد الحلقات'
          : 'تذكير: موعد ${list.first.name} بعد ساعة';

      try {
        await _plugin.zonedSchedule(
          notifId++,
          title,
          body,
          scheduled,
          details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
          matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
        );
      } catch (_) {}
    }
  }

  static tz.TZDateTime _nextInstanceOfWeekday(
    int dartWeekday,
    int hour,
    int minute,
  ) {
    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );
    while (scheduled.weekday != dartWeekday || scheduled.isBefore(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    return scheduled;
  }
}
