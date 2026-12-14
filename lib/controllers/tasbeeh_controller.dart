import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../core/ui_helpers.dart';
import '../services/storage_service.dart';
import 'activity_controller.dart';
import 'app_controller.dart';

class Dhikr {
  final String id;
  final String text;
  final bool custom;
  const Dhikr(this.id, this.text, {this.custom = false});
}

/// المسبحة الرقمية، مع ربط الأذكار بأنشطة اليوم (الاستغفار والصلاة على النبي ﷺ والتسبيح).
class TasbeehController extends GetxController {
  final StorageService st = Get.find<StorageService>();
  ActivityController get act => Get.find<ActivityController>();

  static const List<Dhikr> defaults = [
    Dhikr('d0', 'سُبْحَانَ اللَّهِ'),
    Dhikr('d1', 'الْحَمْدُ لِلَّهِ'),
    Dhikr('d2', 'اللَّهُ أَكْبَرُ'),
    Dhikr('d3', 'أَسْتَغْفِرُ اللَّهَ'),
    Dhikr('d4', 'اللَّهُمَّ صَلِّ وَسَلِّمْ عَلَى نَبِيِّنَا مُحَمَّدٍ'),
  ];

  final customDhikr = <Dhikr>[].obs;
  final selectedId = 'd0'.obs;
  final target = 33.obs;
  final counts = <String, int>{}.obs;
  final rounds = 0.obs; // دورات مكتملة (إجمالي)
  final totalAll = 0.obs; // إجمالي كل الأذكار

  List<Dhikr> get allDhikr => [...defaults, ...customDhikr];

  Dhikr get selected =>
      allDhikr.firstWhere((d) => d.id == selectedId.value, orElse: () => defaults.first);

  int get count => counts[selectedId.value] ?? 0;

  @override
  void onInit() {
    super.onInit();
    final raw = st.read(st.tasbeeh, 'state');
    if (raw is Map) {
      selectedId.value = (raw['selected'] ?? 'd0') as String;
      target.value = (raw['target'] ?? 33) as int;
      rounds.value = (raw['rounds'] ?? 0) as int;
      totalAll.value = (raw['total'] ?? 0) as int;
      final c = raw['counts'];
      if (c is Map) {
        counts.assignAll(c.map((k, v) => MapEntry(k as String, (v as num).toInt())));
      }
      final cd = raw['custom'];
      if (cd is List) {
        customDhikr.assignAll(cd.map((e) {
          final m = Map<String, dynamic>.from(e as Map);
          return Dhikr(m['id'] as String, m['text'] as String, custom: true);
        }));
      }
    }
    if (!allDhikr.any((d) => d.id == selectedId.value)) selectedId.value = 'd0';

    // يوم جديد = مسبحة جديدة (الإجمالي والدورات المكتملة تبقى محفوظة)
    final app = Get.find<AppController>();
    final lastDay = st.prefs.getString('tasbeehDay');
    if (lastDay != null && lastDay != app.todayKey.value) _newDay(app.todayKey.value);
    st.prefs.setString('tasbeehDay', app.todayKey.value);
    ever(app.todayKey, (String k) => _newDay(k));
  }

  void _newDay(String key) {
    counts.clear();
    st.prefs.setString('tasbeehDay', key);
    _save();
  }

  void _save() {
    st.write(st.tasbeeh, 'state', {
      'selected': selectedId.value,
      'target': target.value,
      'rounds': rounds.value,
      'total': totalAll.value,
      'counts': Map<String, int>.from(counts),
      'custom': customDhikr.map((d) => {'id': d.id, 'text': d.text}).toList(),
    });
  }

  /// النشاط اليومي المرتبط بهذا الذكر
  String _activityFor(String dhikrId) {
    if (dhikrId == 'd3') return 'istighfar';
    if (dhikrId == 'd4') return 'salawat';
    return 'tasbeeh';
  }

  void tap() {
    HapticFeedback.lightImpact();
    final id = selectedId.value;
    final next = (counts[id] ?? 0) + 1;
    totalAll.value++;
    act.add(_activityFor(id), 1);
    if (next >= target.value) {
      counts[id] = 0;
      rounds.value++;
      HapticFeedback.heavyImpact();
      toast('ما شاء الله', 'أتممت ${target.value} — تقبّل الله منك.');
    } else {
      counts[id] = next;
    }
    _save();
  }

  void reset() {
    counts[selectedId.value] = 0;
    HapticFeedback.mediumImpact();
    _save();
  }

  void resetStats() {
    counts.clear();
    rounds.value = 0;
    totalAll.value = 0;
    HapticFeedback.mediumImpact();
    _save();
  }

  void select(String id) {
    selectedId.value = id;
    _save();
  }

  void setTarget(int t) {
    target.value = t < 1 ? 1 : t;
    if (count >= target.value) counts[selectedId.value] = 0;
    _save();
  }

  void addCustom(String text) {
    final t = text.trim();
    if (t.isEmpty) return;
    final d = Dhikr('c_${DateTime.now().millisecondsSinceEpoch}', t, custom: true);
    customDhikr.add(d);
    selectedId.value = d.id;
    _save();
  }

  void removeCustom(String id) {
    customDhikr.removeWhere((d) => d.id == id);
    counts.remove(id);
    if (selectedId.value == id) selectedId.value = 'd0';
    _save();
  }

  void clearAllInMemory() {
    counts.clear();
    customDhikr.clear();
    rounds.value = 0;
    totalAll.value = 0;
    selectedId.value = 'd0';
    target.value = 33;
  }
}
