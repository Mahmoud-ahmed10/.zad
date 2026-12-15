import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../core/hijri.dart';
import '../core/utils.dart';
import '../services/storage_service.dart';

enum JourneyPhase { before, rajab, shaban, ramadan, eid, after }

/// المتحكم العام: الاسم، المظهر، التاريخ الهجري، مرحلة الرحلة.
class AppController extends GetxController with WidgetsBindingObserver {
  final StorageService st = Get.find<StorageService>();

  final userName = ''.obs;
  final avatar = 'mosque'.obs;
  final themeMode = ThemeMode.light.obs;
  final hijriOffset = 0.obs;
  final onboarded = false.obs;

  final todayKey = ''.obs;

  /// يزداد كل ٣٠ ثانية (لتحديث العدّ التنازلي)
  final tick = 0.obs;

  /// يزداد عند عودة التطبيق من الخلفية
  final resumed = 0.obs;
  final hijri = const HijriDate(1445, 1, 1).obs;

  Timer? _timer;

  @override
  void onInit() {
    super.onInit();
    final p = st.prefs;
    userName.value = p.getString('userName') ?? '';
    avatar.value = p.getString('avatar') ?? 'mosque';
    onboarded.value = p.getBool('onboarded') ?? false;
    hijriOffset.value = p.getInt('hijriOffset') ?? 0;
    HijriService.offset = hijriOffset.value;
    themeMode.value = switch (p.getString('themeMode')) {
      'dark' => ThemeMode.dark,
      'system' => ThemeMode.system,
      _ => ThemeMode.light,
    };
    refreshDate();
    WidgetsBinding.instance.addObserver(this);
    _timer = Timer.periodic(const Duration(seconds: 30), (_) {
      refreshDate();
      tick.value++;
    });
  }

  @override
  void onClose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.onClose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      refreshDate();
      tick.value++;
      resumed.value++;
    }
  }

  void refreshDate() {
    final now = DateTime.now();
    final k = dateKey(now);
    final h = HijriService.fromGregorian(now);
    final cur = hijri.value;
    if (cur.year != h.year || cur.month != h.month || cur.day != h.day) {
      hijri.value = h;
    }
    if (todayKey.value != k) todayKey.value = k;
  }

  // ───────── التاريخ ─────────
  DateTime get today => parseKey(todayKey.value);

  String get hijriString {
    final h = hijri.value;
    return '${ar(h.day)} ${HijriService.monthName(h.month)} ${ar(h.year)} هـ';
  }

  String get weekdayName => HijriService.weekDays[today.weekday - 1];
  String get monthName => HijriService.monthName(hijri.value.month);

  JourneyPhase get phase {
    final h = hijri.value;
    switch (h.month) {
      case 7:
        return JourneyPhase.rajab;
      case 8:
        return JourneyPhase.shaban;
      case 9:
        return JourneyPhase.ramadan;
      case 10:
        return h.day <= 3 ? JourneyPhase.eid : JourneyPhase.after;
      case 11:
      case 12:
        return JourneyPhase.after;
      default:
        return JourneyPhase.before;
    }
  }

  bool get isRamadan => hijri.value.month == 9;
  bool get isEid => phase == JourneyPhase.eid;
  int get ramadanDay => isRamadan ? hijri.value.day : 0;
  bool get isLastTen => isRamadan && hijri.value.day >= 21;

  /// عدد الأيام المتبقية على رمضان (0 إن كنا فيه)
  int get daysToRamadan {
    final h = hijri.value;
    if (h.month == 9) return 0;
    final year = h.month > 9 ? h.year + 1 : h.year;
    final start = HijriService.toGregorian(year, 9, 1);
    return daysBetween(today, start);
  }

  /// أيام متبقية على بداية رجب (للمراحل القادمة)
  int get daysToRajab {
    final h = hijri.value;
    if (h.month >= 7 && h.month <= 9) return 0;
    final year = h.month > 9 ? h.year + 1 : h.year;
    return daysBetween(today, HijriService.toGregorian(year, 7, 1));
  }

  String get phaseTitle {
    switch (phase) {
      case JourneyPhase.rajab:
        return 'رجب — شهر التغيير';
      case JourneyPhase.shaban:
        return 'شعبان — شهر الاستعداد';
      case JourneyPhase.ramadan:
        return 'رمضان — شهر العبادة';
      case JourneyPhase.eid:
        return 'عيد الفطر المبارك';
      default:
        return monthName;
    }
  }

  String get countdownText {
    if (isRamadan) return 'اليوم ${ar(ramadanDay)} من رمضان';
    if (isEid) return 'تقبّل الله منا ومنكم';
    final d = daysToRamadan;
    if (d == 1) return 'غداً أول أيام رمضان';
    return 'باقٍ على رمضان ${ar(d)} يوماً';
  }

  String get greeting {
    final h = DateTime.now().hour;
    if (h >= 5 && h < 12) return 'صباح الخير';
    if (h >= 12 && h < 18) return 'طاب يومك';
    if (h >= 18 && h < 22) return 'مساء الخير';
    return 'طابت ليلتك';
  }

  // ───────── الإعدادات ─────────
  Future<void> setName(String name) async {
    userName.value = name.trim();
    await st.prefs.setString('userName', userName.value);
  }

  Future<void> setAvatar(String key) async {
    avatar.value = key;
    await st.prefs.setString('avatar', key);
  }

  Future<void> completeOnboarding(String name) async {
    await setName(name);
    onboarded.value = true;
    await st.prefs.setBool('onboarded', true);
  }

  Future<void> setThemeMode(ThemeMode m) async {
    themeMode.value = m;
    Get.changeThemeMode(m);
    await st.prefs.setString(
        'themeMode', m == ThemeMode.dark ? 'dark' : (m == ThemeMode.system ? 'system' : 'light'));
  }

  Future<void> setHijriOffset(int v) async {
    final n = v.clamp(-2, 2);
    hijriOffset.value = n;
    HijriService.offset = n;
    await st.prefs.setInt('hijriOffset', n);
    final h = HijriService.fromGregorian(DateTime.now());
    hijri.value = h;
    // إعلام بقية المتحكمات بتغيّر التاريخ الهجري
    hijriVersion.value++;
  }

  /// يزداد عند تعديل التاريخ الهجري يدوياً لإعادة بناء الشاشات المعتمدة عليه
  final hijriVersion = 0.obs;
}
