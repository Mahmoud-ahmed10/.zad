import 'package:get/get.dart';

import '../core/prayer_calc.dart';
import '../data/cities.dart';
import '../services/notification_service.dart';
import '../services/storage_service.dart';
import 'app_controller.dart';
import 'reminder_controller.dart';

/// مواقيت الصلاة (حساب محلي بلا إنترنت) وإشعار لكل صلاة.
class PrayerController extends GetxController {
  final StorageService st = Get.find<StorageService>();
  AppController get app => Get.find<AppController>();

  static const List<String> notifKeys = ['fajr', 'dhuhr', 'asr', 'maghrib', 'isha'];

  final cityId = Cities.defaultCity.id.obs;
  final methodKey = 'egypt'.obs;
  final hanafi = false.obs;
  final notifOn = <String, bool>{}.obs;
  final offsets = <String, int>{}.obs;
  final version = 0.obs;

  /// تُحدَّث كل نصف دقيقة لعدّ تنازلي الصلاة القادمة
  final now = DateTime.now().obs;

  @override
  void onInit() {
    super.onInit();
    final p = st.prefs;
    cityId.value = p.getString('pr_city') ?? Cities.defaultCity.id;
    methodKey.value = p.getString('pr_method') ?? 'egypt';
    hanafi.value = p.getBool('pr_hanafi') ?? false;
    for (final k in PrayerCalc.keys) {
      notifOn[k] = p.getBool('pr_n_$k') ?? (k != 'sunrise');
      offsets[k] = p.getInt('pr_o_$k') ?? 0;
    }
    ever(app.todayKey, (_) => _changed());
    ever(app.hijriVersion, (_) => now.value = DateTime.now());
    // تحديث الوقت الحالي مع مؤقّت التطبيق
    ever(app.tick, (_) => now.value = DateTime.now());
  }

  City get city => Cities.byId(cityId.value);
  PrayerMethod get method => PrayerMethod.byKey(methodKey.value);

  PrayerDay dayFor(DateTime d) {
    version.value;
    return PrayerCalc.compute(
      d,
      lat: city.lat,
      lng: city.lng,
      method: method,
      asrFactor: hanafi.value ? 2 : 1,
      offsets: Map<String, int>.from(offsets),
    );
  }

  PrayerDay get today => dayFor(DateTime.now());

  /// (مفتاح الصلاة القادمة، موعدها) — تشمل الشروق للعرض فقط
  (String, DateTime) get next {
    final n = now.value;
    final t = dayFor(n);
    for (final k in PrayerCalc.keys) {
      if (t.times[k]!.isAfter(n)) return (k, t.times[k]!);
    }
    final tomorrow = dayFor(n.add(const Duration(days: 1)));
    return ('fajr', tomorrow.times['fajr']!);
  }

  // ───────── الإعدادات ─────────
  Future<void> setCity(City c) async {
    cityId.value = c.id;
    await st.prefs.setString('pr_city', c.id);
    _changed();
  }

  Future<void> setMethod(String k) async {
    methodKey.value = k;
    await st.prefs.setString('pr_method', k);
    _changed();
  }

  Future<void> setHanafi(bool v) async {
    hanafi.value = v;
    await st.prefs.setBool('pr_hanafi', v);
    _changed();
  }

  Future<void> setNotif(String k, bool v) async {
    notifOn[k] = v;
    await st.prefs.setBool('pr_n_$k', v);
    if (v && Get.isRegistered<ReminderController>()) {
      await Get.find<ReminderController>().requestPermission();
    }
    _changed();
  }

  Future<void> setOffset(String k, int minutes) async {
    offsets[k] = minutes.clamp(-30, 30);
    await st.prefs.setInt('pr_o_$k', offsets[k]!);
    _changed();
  }

  void _changed() {
    version.value++;
    if (Get.isRegistered<ReminderController>()) {
      Get.find<ReminderController>().scheduleSoon();
    }
  }

  /// إشعارات الصلوات للأيام الثمانية القادمة (حدّ iOS ٦٤ إشعاراً معلّقاً)
  List<OneShotReminder> oneShots() {
    final out = <OneShotReminder>[];
    final start = DateTime.now();
    for (var i = 0; i < 8; i++) {
      final d = DateTime(start.year, start.month, start.day).add(Duration(days: i));
      final day = dayFor(d);
      var idx = 0;
      for (final k in PrayerCalc.keys) {
        if (notifOn[k] == true) {
          out.add(OneShotReminder(
            200 + i * 10 + idx,
            'حان الآن موعد أذان ${PrayerCalc.names[k]}',
            'حيّ على الصلاة — ${city.name}',
            day.times[k]!,
          ));
        }
        idx++;
      }
    }
    return out;
  }
}
