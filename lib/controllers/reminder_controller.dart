import 'dart:async';

import 'package:get/get.dart';

import '../core/hijri.dart';
import '../core/ui_helpers.dart';
import '../core/utils.dart';
import '../services/notification_service.dart';
import '../services/storage_service.dart';
import 'app_controller.dart';
import 'prayer_controller.dart';

class ReminderDef {
  final String key;
  final int id;
  final String title;
  final String body;
  final String icon;
  final String defaultTime;
  const ReminderDef(this.key, this.id, this.title, this.body, this.icon, this.defaultTime);
}

/// إعدادات التذكيرات (تفعيل/تعطيل وتخصيص الوقت) وجدولتها محلياً.
class ReminderController extends GetxController {
  final StorageService st = Get.find<StorageService>();
  final NotificationService notifier = Get.find<NotificationService>();
  AppController get app => Get.find<AppController>();

  static const List<ReminderDef> defs = [
    ReminderDef('morning', 1, 'أذكار الصباح', 'حان وقت أذكار الصباح، حصّن يومك بذكر الله.', 'sun', '06:00'),
    ReminderDef('evening', 2, 'أذكار المساء', 'حان وقت أذكار المساء، اختم نهارك بالذكر.', 'moon', '17:30'),
    ReminderDef('quran', 3, 'قراءة القرآن', 'وردك من القرآن ينتظرك، ولو صفحة واحدة.', 'quran', '20:00'),
    ReminderDef('istighfar', 4, 'الاستغفار', 'أستغفر الله وأتوب إليه. اجعل لك لحظة استغفار الآن.', 'istighfar', '13:00'),
    ReminderDef('night', 5, 'قيام الليل', 'ركعتان في جوف الليل، سرٌّ بينك وبين ربك.', 'night', '22:30'),
    ReminderDef('challenges', 6, 'تحدياتي الشخصية', 'لديك تحديات جارية، خطوة صغيرة اليوم تكفي.', 'trophy', '19:00'),
    ReminderDef('qadr', 7, 'ليالي ليلة القدر', 'هذه الليلة من الليالي المرجوّة لليلة القدر، فاجتهد في الدعاء والقيام.', 'star', '20:30'),
  ];

  final enabled = <String, bool>{}.obs;
  final times = <String, String>{}.obs;
  final permissionAsked = false.obs;

  @override
  void onInit() {
    super.onInit();
    final p = st.prefs;
    for (final d in defs) {
      enabled[d.key] = p.getBool('rem_${d.key}_on') ?? true;
      times[d.key] = p.getString('rem_${d.key}_time') ?? d.defaultTime;
    }
    ever(app.hijriVersion, (_) => scheduleSoon());
    ever(app.todayKey, (_) => scheduleSoon());
    // الجدولة بعد اكتمال تهيئة الإشعارات (تتم بعد ظهور الواجهة)
    notifier.whenReady.then((_) => scheduleSoon());
  }

  bool isOn(String key) => enabled[key] ?? false;
  String timeOf(String key) => times[key] ?? '08:00';

  Future<void> setEnabled(String key, bool v) async {
    enabled[key] = v;
    await st.prefs.setBool('rem_${key}_on', v);
    if (v) await requestPermission();
    await reschedule();
  }

  Future<void> setTime(String key, String time) async {
    times[key] = time;
    await st.prefs.setString('rem_${key}_time', time);
    await reschedule();
  }

  final notifAllowed = true.obs;
  final exactAllowed = true.obs;
  final pending = 0.obs;

  /// يحدّث حالة الأذونات وعدد التنبيهات المجدولة (للعرض في الإعدادات)
  Future<void> refreshStatus() async {
    notifAllowed.value = await notifier.notificationsEnabled();
    exactAllowed.value = await notifier.canScheduleExact();
    pending.value = await notifier.pendingCount();
  }

  Future<bool> testNow() async {
    await requestPermission(askExact: false);
    await refreshStatus();
    if (!notifAllowed.value) return false;
    final ok = await notifier.showTestNow();
    await refreshStatus();
    return ok;
  }

  Future<bool> testIn(int seconds) async {
    await requestPermission(askExact: true);
    await refreshStatus();
    if (!notifAllowed.value) return false;
    final ok = await notifier.scheduleTest(seconds);
    await refreshStatus();
    return ok;
  }

  Future<void> markPermissionHandled() => st.prefs.setBool('perm_asked', true);

  bool get _hasAnyEnabled =>
      enabled.values.any((v) => v) ||
      (Get.isRegistered<PrayerController>() &&
          Get.find<PrayerController>().notifOn.values.any((v) => v));

  Future<void> _onResumed() async {
    final prevNotif = notifAllowed.value;
    final prevExact = exactAllowed.value;
    await refreshStatus();
    if ((!prevNotif && notifAllowed.value) ||
        (!prevExact && exactAllowed.value) ||
        (notifAllowed.value && pending.value == 0 && _hasAnyEnabled)) {
      await reschedule();
    }
  }

  /// يُستدعى بعد تهيئة الإشعارات: يحدّث الحالة، ويطلب الأذونات أول مرة، ثم يجدول.
  Future<void> startupSetup() async {
    await refreshStatus();
    ever(app.resumed, (_) => _onResumed());
    if (app.onboarded.value) {
      await _askFirstTime();
    } else {
      ever(app.onboarded, (v) {
        if (v == true) _askFirstTime();
      });
    }
    await reschedule();
  }

  Future<void> _askFirstTime() async {
    if (st.prefs.getBool('perm_asked') == true) return;
    await st.prefs.setBool('perm_asked', true);
    await refreshStatus();
    if (notifAllowed.value && exactAllowed.value) return;
    final ok = await confirmDialog(
      'تفعيل التنبيهات',
      'لتصلك تذكيرات العبادات وإشعارات الصلاة في أوقاتها، اسمح لزاد بإرسال الإشعارات، وبالمنبّهات الدقيقة (ستُفتح شاشة إعدادات النظام).',
      okLabel: 'متابعة',
    );
    if (ok) {
      await requestPermission();
      await refreshStatus();
      await reschedule();
    }
  }

  Future<bool> requestPermission({bool askExact = true}) async {
    permissionAsked.value = true;
    return notifier.requestPermission(askExact: askExact);
  }

  /// ليالي ٢١ و٢٣ و٢٥ و٢٧ و٢٩: الليلة تسبق نهار ذلك اليوم، فيُذكَّر مساء اليوم السابق.
  List<OneShotReminder> _qadrReminders() {
    if (!isOn('qadr')) return [];
    final h = app.hijri.value;
    final year = h.month > 9 ? h.year + 1 : h.year;
    final def = defs.last;
    final t = timeOf('qadr');
    final (hh, mm) = parseTime(t);
    final out = <OneShotReminder>[];
    var i = 0;
    for (final night in [21, 23, 25, 27, 29]) {
      final eveningDay = HijriService.toGregorian(year, 9, night - 1);
      out.add(OneShotReminder(
        100 + i,
        'ليلة ${ar(night)} من رمضان',
        def.body,
        DateTime(eveningDay.year, eveningDay.month, eveningDay.day, hh, mm),
      ));
      i++;
    }
    return out;
  }

  Timer? _soon;

  /// جدولة مؤجّلة ومجمّعة (تتفادى تكرار العمل الثقيل أثناء الإقلاع)
  void scheduleSoon() {
    _soon?.cancel();
    _soon = Timer(const Duration(milliseconds: 800), reschedule);
  }

  @override
  void onClose() {
    _soon?.cancel();
    super.onClose();
  }

  Future<void> reschedule() async {
    await notifier.whenReady;
    final daily = <ScheduledReminder>[];
    for (final d in defs) {
      if (d.key == 'qadr') continue;
      if (isOn(d.key)) daily.add(ScheduledReminder(d.id, d.title, d.body, timeOf(d.key)));
    }
    await notifier.rescheduleAll(daily: daily, oneShots: [
      ..._qadrReminders(),
      if (Get.isRegistered<PrayerController>()) ...Get.find<PrayerController>().oneShots(),
    ]);
    await refreshStatus();
  }
}
