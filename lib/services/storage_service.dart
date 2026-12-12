import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// طبقة التخزين المحلي: Hive للتقدّم والبيانات، SharedPreferences للإعدادات الخفيفة.
/// كل القيم في Hive تُحفظ كنصوص JSON لتجنّب الحاجة إلى مولّدات الأكواد.
class StorageService extends GetxService {
  late final Box<String> daily; // dateKey -> {activityId: count}
  late final Box<String> challenges; // challengeId -> ChallengeState
  late final Box<String> quran; // state + days
  late final Box<String> tasbeeh;
  late final Box<String> meta; // activities, badges, charity log, flags
  late final SharedPreferences prefs;

  Future<StorageService> init() async {
    await Hive.initFlutter();
    daily = await Hive.openBox<String>('daily');
    challenges = await Hive.openBox<String>('challenges');
    quran = await Hive.openBox<String>('quran');
    tasbeeh = await Hive.openBox<String>('tasbeeh');
    meta = await Hive.openBox<String>('meta');
    prefs = await SharedPreferences.getInstance();
    return this;
  }

  dynamic read(Box<String> box, String key) {
    final raw = box.get(key);
    if (raw == null) return null;
    try {
      return jsonDecode(raw);
    } catch (e) {
      debugPrint('ZAD storage: failed to decode $key → $e');
      return null;
    }
  }

  Future<void> write(Box<String> box, String key, Object? value) async {
    try {
      await box.put(key, jsonEncode(value));
    } catch (e) {
      debugPrint('ZAD storage: failed to write $key → $e');
    }
  }

  /// مسح كل بيانات المستخدم (من إعدادات الخصوصية)
  Future<void> wipeAll() async {
    await daily.clear();
    await challenges.clear();
    await quran.clear();
    await tasbeeh.clear();
    await meta.clear();
    await prefs.clear();
  }
}
