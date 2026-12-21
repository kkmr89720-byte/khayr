import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import 'models.dart';

/// Schedules OS-level reminders that fire even when the app is completely closed!
/// Separate fixed ID ranges so schedules never wipe each other:
///   - 1000..1099: Pinned circle reminders (1 hour before)
///   - 2001: Morning Adhkar daily reminder
///   - 2002: Evening Adhkar daily reminder
///   - 9999: Admin-only 10s test notification
class NotificationsService {
  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  static bool _initialized = false;
  static String? lastError;

  static const int _circleIdStart = 1000;
  static const int _circleIdMax = 1099;
  static const int morningAdhkarId = 2001;
  static const int eveningAdhkarId = 2002;
  static const int testNotifId = 9999;

  static Future<void> init() async {
    if (kIsWeb || _initialized) return;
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

  /// Asks the OS for notifications + exact alarms once on the very first app launch.
  static Future<void> requestPermissionOnceOnFirstOpen() async {
    if (kIsWeb) return;
    try {
      final sp = await SharedPreferences.getInstance();
      final alreadyAsked = sp.getBool('ku_notif_prompted_v16') ?? false;
      if (alreadyAsked) return;
      await sp.setBool('ku_notif_prompted_v16', true);
      await requestPermission();
    } catch (_) {}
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
      try {
        await android.requestExactAlarmsPermission();
      } catch (_) {}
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
      3000 + (DateTime.now().millisecondsSinceEpoch % 500),
      title,
      body,
      details,
    );
  }

  /// Admin-only verification notification scheduled 10 seconds ahead.
  static Future<void> scheduleTestNotification10s() async {
    if (kIsWeb) return;
    await init();
    await requestPermission();
    final when = tz.TZDateTime.now(tz.local).add(const Duration(seconds: 10));
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'khayr_ummah_alerts',
        'إشعارات جمعية خير أمة',
        channelDescription: 'تجربة الإشعارات والتنبيهات',
        importance: Importance.max,
        priority: Priority.high,
      ),
      iOS: DarwinNotificationDetails(presentAlert: true, presentSound: true),
    );
    await _safeZonedSchedule(
      id: testNotifId,
      title: 'جمعية خير أمة — تجربة الإشعار',
      body: 'الإشعارات شغالة تمام على جهازك!',
      scheduled: when,
      details: details,
    );
  }

  /// Schedules daily Morning & Evening Adhkar reminders at admin-configured times.
  static Future<void> syncAdhkarReminders({
    required bool morningEnabled,
    required int morningHour,
    required int morningMinute,
    required bool eveningEnabled,
    required int eveningHour,
    required int eveningMinute,
  }) async {
    if (kIsWeb) return;
    await init();
    await _plugin.cancel(morningAdhkarId);
    await _plugin.cancel(eveningAdhkarId);

    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'khayr_ummah_adhkar',
        'تذكير أذكار الصباح والمساء',
        channelDescription: 'تذكير يومي بأذكار الصباح والمساء',
        importance: Importance.high,
        priority: Priority.high,
      ),
      iOS: DarwinNotificationDetails(presentAlert: true, presentSound: true),
    );

    if (morningEnabled) {
      await _safeZonedSchedule(
        id: morningAdhkarId,
        title: 'أذكار الصباح',
        body: 'لا تنسَ قراءة أذكار الصباح — بارك الله في يومك',
        scheduled: _nextInstanceOfTime(morningHour, morningMinute),
        details: details,
        matchComponents: DateTimeComponents.time,
      );
    }

    if (eveningEnabled) {
      await _safeZonedSchedule(
        id: eveningAdhkarId,
        title: 'أذكار المساء',
        body: 'حان وقت أذكار المساء — طمأنينة وحفظٌ بإذن الله',
        scheduled: _nextInstanceOfTime(eveningHour, eveningMinute),
        details: details,
        matchComponents: DateTimeComponents.time,
      );
    }
  }

  /// Reschedules exact weekly reminders 1 hour before each pinned circle.
  /// Cancels ONLY circle IDs (1000..1099) so Adhkar & alert schedules stay untouched!
  static Future<void> syncCircleReminders(
    List<CircleModel> circles,
    Set<String> allowedCircleIds,
  ) async {
    if (kIsWeb) return;
    await init();
    for (int id = _circleIdStart; id <= _circleIdMax; id++) {
      await _plugin.cancel(id);
    }
    if (allowedCircleIds.isEmpty) return;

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

    int notifId = _circleIdStart;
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
      if (notifId > _circleIdMax) break;
      final parts = entry.key.split('_');
      final jsDay = int.parse(parts[0]);
      final hour = int.parse(parts[1]);
      final minute = int.parse(parts[2]);

      final totalMin = (hour * 60 + minute - 60);
      final remDayOffset = totalMin < 0 ? -1 : 0;
      final normMin = totalMin < 0 ? totalMin + 1440 : totalMin;
      final remHour = normMin ~/ 60;
      final remMinute = normMin % 60;

      int remJsDay = (jsDay + remDayOffset) % 7;
      if (remJsDay < 0) remJsDay += 7;
      final dartWeekday = remJsDay == 0 ? DateTime.sunday : remJsDay;

      final scheduled = _nextInstanceOfWeekday(dartWeekday, remHour, remMinute);
      final list = entry.value;
      final title = 'جمعية خير أمة';
      final body = list.length > 1
          ? 'حان موعد الحلقات'
          : 'تذكير: موعد ${list.first.name} بعد ساعة';

      await _safeZonedSchedule(
        id: notifId++,
        title: title,
        body: body,
        scheduled: scheduled,
        details: details,
        matchComponents: DateTimeComponents.dayOfWeekAndTime,
      );
    }
  }

  static Future<void> _safeZonedSchedule({
    required int id,
    required String title,
    required String body,
    required tz.TZDateTime scheduled,
    required NotificationDetails details,
    DateTimeComponents? matchComponents,
  }) async {
    try {
      await _plugin.zonedSchedule(
        id,
        title,
        body,
        scheduled,
        details,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: matchComponents,
      );
    } catch (e1) {
      lastError = 'exact failed: $e1';
      try {
        await _plugin.zonedSchedule(
          id,
          title,
          body,
          scheduled,
          details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
          matchDateTimeComponents: matchComponents,
        );
        lastError = null;
      } catch (e2) {
        lastError = 'inexact failed: $e2';
        rethrow;
      }
    }
  }

  static tz.TZDateTime _nextInstanceOfTime(int hour, int minute) {
    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      hour.clamp(0, 23),
      minute.clamp(0, 59),
    );
    if (!scheduled.isAfter(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    return scheduled;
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
