import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:get/get.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../core/utils.dart';

class ScheduledReminder {
  final int id;
  final String title;
  final String body;
  final String time; // HH:mm
  const ScheduledReminder(this.id, this.title, this.body, this.time);
}

class OneShotReminder {
  final int id;
  final String title;
  final String body;
  final DateTime when;
  const OneShotReminder(this.id, this.title, this.body, this.when);
}

/// إشعارات محلية (تعمل بدون إنترنت)
class NotificationService extends GetxService {
  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;

  static const _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'zad_reminders',
      'تذكيرات زاد',
      channelDescription: 'تذكيرات العبادات اليومية في رحلتك إلى رمضان',
      importance: Importance.high,
      priority: Priority.high,
    ),
    iOS: DarwinNotificationDetails(),
  );

  Future<NotificationService> init() async {
    if (kIsWeb) return this;
    try {
      tzdata.initializeTimeZones();
      try {
        final tzInfo = await FlutterTimezone.getLocalTimezone();
        tz.setLocalLocation(tz.getLocation(tzInfo.identifier));
      } catch (e) {
        debugPrint('ZAD notifications: timezone fallback → $e');
      }
      const android = AndroidInitializationSettings('@mipmap/ic_launcher');
      const ios = DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      );
      await _plugin.initialize(const InitializationSettings(android: android, iOS: ios));
      _ready = true;
    } catch (e) {
      debugPrint('ZAD notifications: init failed → $e');
    }
    return this;
  }

  Future<bool> requestPermission() async {
    if (!_ready) return false;
    try {
      final android = _plugin
          .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      final ios = _plugin
          .resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>();
      final a = await android?.requestNotificationsPermission();
      final i = await ios?.requestPermissions(alert: true, badge: true, sound: true);
      return a ?? i ?? true;
    } catch (e) {
      debugPrint('ZAD notifications: permission failed → $e');
      return false;
    }
  }

  tz.TZDateTime _nextInstance(String time) {
    final (h, m) = parseTime(time);
    final now = tz.TZDateTime.now(tz.local);
    var s = tz.TZDateTime(tz.local, now.year, now.month, now.day, h, m);
    if (!s.isAfter(now)) {
      s = tz.TZDateTime(tz.local, now.year, now.month, now.day + 1, h, m);
    }
    return s;
  }

  /// يعيد جدولة كل التذكيرات: يلغي القديم ثم يجدول المفعّل فقط.
  Future<void> rescheduleAll({
    required List<ScheduledReminder> daily,
    required List<OneShotReminder> oneShots,
  }) async {
    if (!_ready) return;
    try {
      await _plugin.cancelAll();
      for (final r in daily) {
        await _plugin.zonedSchedule(
          r.id,
          r.title,
          r.body,
          _nextInstance(r.time),
          _details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
          matchDateTimeComponents: DateTimeComponents.time,
        );
      }
      final now = DateTime.now();
      for (final o in oneShots) {
        if (!o.when.isAfter(now)) continue;
        await _plugin.zonedSchedule(
          o.id,
          o.title,
          o.body,
          tz.TZDateTime.from(o.when, tz.local),
          _details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
        );
      }
    } catch (e) {
      debugPrint('ZAD notifications: schedule failed → $e');
    }
  }
}
