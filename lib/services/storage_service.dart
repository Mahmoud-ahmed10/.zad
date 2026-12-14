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
    // فتح الصناديق وSharedPreferences بالتوازي لتسريع الإقلاع
    final results = await Future.wait<Object>([
      Hive.openBox<String>('daily'),
      Hive.openBox<String>('challenges'),
      Hive.openBox<String>('quran'),
      Hive.openBox<String>('tasbeeh'),
      Hive.openBox<String>('meta'),
      SharedPreferences.getInstance(),
    ]);
    daily = results[0] as Box<String>;
    challenges = results[1] as Box<String>;
    quran = results[2] as Box<String>;
    tasbeeh = results[3] as Box<String>;
    meta = results[4] as Box<String>;
    prefs = results[5] as SharedPreferences;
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
