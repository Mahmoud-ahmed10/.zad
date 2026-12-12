import 'package:get/get.dart';

import '../core/utils.dart';
import '../services/storage_service.dart';
import 'activity_controller.dart';
import 'app_controller.dart';

class CharityEntry {
  final String date; // yyyy-MM-dd
  final double amount;
  final String note;
  const CharityEntry(this.date, this.amount, this.note);

  Map<String, dynamic> toJson() => {'date': date, 'amount': amount, 'note': note};
  factory CharityEntry.fromJson(Map<String, dynamic> j) =>
      CharityEntry(j['date'] as String, (j['amount'] as num).toDouble(), (j['note'] ?? '') as String);
}

/// متتبع الصدقة (خاص بالمستخدم، يُحفظ محلياً فقط).
class CharityController extends GetxController {
  final StorageService st = Get.find<StorageService>();
  ActivityController get act => Get.find<ActivityController>();
  AppController get app => Get.find<AppController>();

  final entries = <CharityEntry>[].obs;

  @override
  void onInit() {
    super.onInit();
    final raw = st.read(st.meta, 'charity_log');
    if (raw is List) {
      entries.assignAll(raw.map((e) => CharityEntry.fromJson(Map<String, dynamic>.from(e as Map))));
    }
  }

  void _save() => st.write(st.meta, 'charity_log', entries.map((e) => e.toJson()).toList());

  void add(double amount, String note) {
    entries.insert(0, CharityEntry(dateKey(app.today), amount, note.trim()));
    _save();
    // تسجيل الصدقة كمنجزة اليوم
    if (act.countToday('charity') < 1) act.setCount('charity', 1);
  }

  void remove(int index) {
    if (index < 0 || index >= entries.length) return;
    entries.removeAt(index);
    _save();
  }

  double get total => entries.fold(0.0, (a, e) => a + e.amount);

  /// عدد أيام الصدقة المسجّلة في نطاق تاريخي
  int daysBetweenDates(DateTime from, DateTime to) {
    final keys = <String>{};
    for (final e in entries) {
      final d = parseKey(e.date);
      if (!d.isBefore(from) && !d.isAfter(to)) keys.add(e.date);
    }
    return keys.length;
  }

  void clearAllInMemory() => entries.clear();
}
