import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:get/get.dart';
import 'package:timezone/data/latest_10y.dart' as tzdata;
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
  final Completer<void> _readyC = Completer<void>();
  Future<NotificationService>? _initFuture;
  Future<bool>? _permInFlight;

  /// يكتمل عند انتهاء التهيئة (نجحت أم فشلت) — التهيئة تتم بعد ظهور الواجهة لتسريع الإقلاع
  Future<void> get whenReady => _readyC.future;

  static const _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'zad_reminders',
      'تذكيرات زاد',
      channelDescription: 'تذكيرات العبادات اليومية في رحلتك إلى رمضان',
      importance: Importance.max,
      priority: Priority.max,
      playSound: true,
      enableVibration: true,
      category: AndroidNotificationCategory.reminder,
    ),
    iOS: DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
      presentBanner: true,
      presentList: true,
    ),
  );

  Future<NotificationService> init() => _initFuture ??= _doInit();

  Future<NotificationService> _doInit() async {
    if (kIsWeb) {
      if (!_readyC.isCompleted) _readyC.complete();
      return this;
    }
    try {
      tzdata.initializeTimeZones();
      try {
        final tzInfo = await FlutterTimezone.getLocalTimezone();
        tz.setLocalLocation(tz.getLocation(tzInfo.identifier));
      } catch (e) {
        debugPrint('ZAD notifications: timezone fallback → $e');
        _fallbackTimezone();
      }
      const android = AndroidInitializationSettings('@mipmap/ic_launcher');
      const ios = DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
        defaultPresentAlert: true,
        defaultPresentBadge: true,
        defaultPresentSound: true,
        defaultPresentBanner: true,
        defaultPresentList: true,
      );
      await _plugin.initialize(const InitializationSettings(android: android, iOS: ios));
      // إنشاء القناة صراحةً بأعلى أهمية ليظهر التنبيه فوراً في وقته
      await _android?.createNotificationChannel(const AndroidNotificationChannel(
        'zad_reminders',
        'تذكيرات زاد',
        description: 'تذكيرات العبادات اليومية في رحلتك إلى رمضان',
        importance: Importance.max,
      ));
      _ready = true;
    } catch (e) {
      debugPrint('ZAD notifications: init failed → $e');
    }
    if (!_readyC.isCompleted) _readyC.complete();
    return this;
  }

  Future<bool> _ensureReady() async {
    if (kIsWeb) return false;
    if (!_ready) await init();
    return _ready;
  }

  /// اسم المنطقة الزمنية المستخدمة في الجدولة (للتشخيص في الإعدادات)
  String get timezoneName => tz.local.name;

  /// إن تعذّر معرفة منطقة الجهاز: نختار منطقة لها نفس فرق التوقيت الحالي بدل الاعتماد على UTC
  void _fallbackTimezone() {
    try {
      final nowMs = DateTime.now().millisecondsSinceEpoch;
      final off = DateTime.now().timeZoneOffset.inMilliseconds;
      for (final id in const ['Africa/Cairo', 'Asia/Riyadh', 'Asia/Dubai', 'Europe/Istanbul', 'Europe/London']) {
        final loc = tz.getLocation(id);
        if (loc.timeZone(nowMs).offset == off) {
          tz.setLocalLocation(loc);
          return;
        }
      }
      for (final loc in tz.timeZoneDatabase.locations.values) {
        if (loc.timeZone(nowMs).offset == off) {
          tz.setLocalLocation(loc);
          return;
        }
      }
    } catch (e) {
      debugPrint('ZAD notifications: tz offset fallback failed → $e');
    }
  }

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();

  IOSFlutterLocalNotificationsPlugin? get _ios => _plugin
      .resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>();

  /// هل يسمح النظام بالتنبيهات الآن؟
  Future<bool> notificationsEnabled() async {
    if (!_ready) return false;
    try {
      if (_android != null) {
        return await _android!.areNotificationsEnabled() ?? true;
      }
      if (_ios != null) {
        final opts = await _ios!.checkPermissions();
        if (opts != null) {
          return opts.isEnabled || opts.isProvisionalEnabled;
        }
      }
      return true;
    } catch (_) {
      return true;
    }
  }

  /// هل يسمح النظام بالمنبّهات الدقيقة (أندرويد ١٢+)؟
  Future<bool> canScheduleExact() async {
    if (!_ready) return false;
    try {
      return await _android?.canScheduleExactNotifications() ?? true;
    } catch (_) {
      return false;
    }
  }

  /// عدد التنبيهات المجدولة فعلاً لدى النظام
  Future<int> pendingCount() async {
    if (!_ready) return 0;
    try {
      return (await _plugin.pendingNotificationRequests()).length;
    } catch (_) {
      return 0;
    }
  }

  Future<bool> requestPermission({bool askExact = true}) {
    final active = _permInFlight;
    if (active != null) return active;
    final run = _requestPermissionImpl(askExact: askExact).whenComplete(() {
      _permInFlight = null;
    });
    _permInFlight = run;
    return run;
  }

  Future<bool> _requestPermissionImpl({required bool askExact}) async {
    if (!await _ensureReady()) return false;
    try {
      final android = _android;
      final ios = _ios;
      final a = await android?.requestNotificationsPermission();
      // الإذن الثاني يفتح شاشة «المنبّهات والتذكيرات» ليسمح بالتوقيت الدقيق
      if (android != null && (a ?? true) && askExact && !(await canScheduleExact())) {
        await android.requestExactAlarmsPermission();
      }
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
    if (!await _ensureReady()) return;
    try {
      await _plugin.cancelAll();
      final mode = await canScheduleExact()
          ? AndroidScheduleMode.exactAllowWhileIdle
          : AndroidScheduleMode.inexactAllowWhileIdle;
      for (final r in daily) {
        try {
          await _plugin.zonedSchedule(
            r.id,
            r.title,
            r.body,
            _nextInstance(r.time),
            _details,
            androidScheduleMode: mode,
            uiLocalNotificationDateInterpretation:
                UILocalNotificationDateInterpretation.absoluteTime,
            matchDateTimeComponents: DateTimeComponents.time,
          );
        } catch (e) {
          debugPrint('ZAD notifications: daily schedule failed (${r.id}) → $e');
        }
      }
      for (final o in oneShots) {
        if (!o.when.isAfter(DateTime.now().add(const Duration(seconds: 1)))) continue;
        try {
          await _plugin.zonedSchedule(
            o.id,
            o.title,
            o.body,
            tz.TZDateTime.from(o.when, tz.local),
            _details,
            androidScheduleMode: mode,
            uiLocalNotificationDateInterpretation:
                UILocalNotificationDateInterpretation.absoluteTime,
          );
        } catch (e) {
          debugPrint('ZAD notifications: oneShot schedule failed (${o.id}) → $e');
        }
      }
    } catch (e) {
      debugPrint('ZAD notifications: schedule failed → $e');
    }
  }

  /// إشعار فوري للتأكد أن التنبيهات تظهر على الجهاز
  Future<bool> showTestNow() async {
    if (!await _ensureReady()) return false;
    try {
      await _plugin.show(
        9001,
        'زاد — اختبار',
        'ظهر هذا التنبيه بنجاح. تذكيراتك ستصلك في أوقاتها بإذن الله.',
        _details,
      );
      return true;
    } catch (e) {
      debugPrint('ZAD notifications: showTestNow failed → $e');
      return false;
    }
  }

  /// إشعار مجدول بعد [seconds] ثانية لاختبار الجدولة الحقيقية (حتى مع قفل الشاشة)
  Future<bool> scheduleTest(int seconds) async {
    if (!await _ensureReady()) return false;
    try {
      final mode = await canScheduleExact()
          ? AndroidScheduleMode.exactAllowWhileIdle
          : AndroidScheduleMode.inexactAllowWhileIdle;
      await _plugin.zonedSchedule(
        9002,
        'زاد — اختبار الجدولة',
        'وصلك التنبيه المجدول في وقته.',
        tz.TZDateTime.now(tz.local).add(Duration(seconds: seconds)),
        _details,
        androidScheduleMode: mode,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );
      return true;
    } catch (e) {
      debugPrint('ZAD notifications: scheduleTest failed → $e');
      return false;
    }
  }
}
