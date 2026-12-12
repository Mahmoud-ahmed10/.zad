import 'dart:math';

import 'package:get/get.dart';

import '../core/hijri.dart';
import '../core/utils.dart';
import '../models/activity_def.dart';
import '../services/storage_service.dart';
import 'app_controller.dart';
import 'quran_controller.dart';

/// أنشطة العبادة اليومية وسجلّ الإنجاز لكل يوم.
class ActivityController extends GetxController {
  final StorageService st = Get.find<StorageService>();
  AppController get app => Get.find<AppController>();

  /// يزداد عند أي تغيير؛ تعتمد عليه الواجهات (Obx) والمتحكمات الأخرى.
  final version = 0.obs;

  List<ActivityDef> defs = [];
  final Map<String, Map<String, int>> _days = {};

  @override
  void onInit() {
    super.onInit();
    _loadDefs();
    _loadDays();
    ever(app.todayKey, (_) => touch());
    ever(app.hijriVersion, (_) => touch());
  }

  void touch() => version.value++;

  // ───────── التحميل والحفظ ─────────
  void _loadDefs() {
    final raw = st.read(st.meta, 'activities');
    final defaults = ActivityDef.defaults();
    if (raw is List) {
      try {
        defs = raw.map((e) => ActivityDef.fromJson(Map<String, dynamic>.from(e as Map))).toList();
        // أضف أي أنشطة افتراضية جديدة لم تكن محفوظة
        for (final d in defaults) {
          if (!defs.any((x) => x.id == d.id)) defs.add(d);
        }
      } catch (_) {
        defs = defaults;
      }
    } else {
      defs = defaults;
    }
  }

  void _saveDefs() {
    st.write(st.meta, 'activities', defs.map((e) => e.toJson()).toList());
  }

  void _loadDays() {
    for (final k in st.daily.keys) {
      final raw = st.read(st.daily, k as String);
      if (raw is Map) {
        _days[k] = raw.map((key, value) => MapEntry(key as String, (value as num).toInt()));
      }
    }
    final todayMap = _days[dateKey(app.today)];
    if (todayMap != null) {
      var clamped = false;
      for (final d in defs) {
        if (d.id == 'quran') continue;
        final cur = todayMap[d.id];
        final cap = d.counter ? d.target : 1;
        if (cur != null && cap > 0 && cur > cap) {
          todayMap[d.id] = cap;
          clamped = true;
        }
      }
      if (clamped) st.write(st.daily, dateKey(app.today), todayMap);
    }
  }

  // ───────── الأنشطة ─────────
  ActivityDef? defById(String id) {
    for (final d in defs) {
      if (d.id == id) return d;
    }
    return null;
  }

  /// الأنشطة المفعّلة ليوم معيّن (أنشطة رمضان تظهر في رمضان فقط)
  List<ActivityDef> defsFor(DateTime d) {
    version.value;
    final ram = HijriService.fromGregorian(d).month == 9;
    return defs.where((a) => a.enabled && (!a.ramadanOnly || ram)).toList();
  }

  List<ActivityDef> get todayDefs => defsFor(app.today);

  int targetOf(ActivityDef a) {
    if (a.id == 'quran') return Get.find<QuranController>().dailyGoal.value;
    return a.counter ? a.target : 1;
  }

  int countOn(String id, DateTime d) => _days[dateKey(d)]?[id] ?? 0;

  /// عدّاد اليوم (تفاعلي)
  int countOf(String id) {
    version.value;
    return countOn(id, app.today);
  }

  int countToday(String id) => countOn(id, app.today);

  bool isDoneOn(ActivityDef a, DateTime d) => countOn(a.id, d) >= targetOf(a);

  bool isDone(ActivityDef a) {
    version.value;
    return isDoneOn(a, app.today);
  }

  double progressOf(ActivityDef a) {
    final t = targetOf(a);
    if (t <= 0) return 0;
    return (countOf(a.id) / t).clamp(0.0, 1.0);
  }

  // ───────── الكتابة ─────────
  /// كتابة مباشرة بدون أي منطق إضافي (يستخدمها متتبع القرآن أيضاً)
  void writeRaw(String id, int value, {DateTime? date}) {
    final k = dateKey(date ?? app.today);
    final m = _days.putIfAbsent(k, () => {});
    if (value <= 0) {
      m.remove(id);
    } else {
      m[id] = value;
    }
    if (m.isEmpty) {
      _days.remove(k);
      st.daily.delete(k);
    } else {
      st.write(st.daily, k, m);
    }
    touch();
  }

  void setCount(String id, int value) {
    var v = max(0, value);
    if (id == 'quran') {
      Get.find<QuranController>().addPages(v - countToday('quran'));
      return;
    }
    final def = defById(id);
    if (def != null) {
      final cap = targetOf(def);
      if (cap > 0) v = min(v, cap);
    }
    writeRaw(id, v);
  }

  void add(String id, int delta) => setCount(id, countToday(id) + delta);

  void toggle(ActivityDef a) {
    final done = isDoneOn(a, app.today);
    setCount(a.id, done ? 0 : targetOf(a));
  }

  /// إعادة ضبط تقدّم اليوم
  void resetToday() {
    final q = Get.find<QuranController>();
    final pages = countToday('quran');
    if (pages > 0) q.addPages(-pages);
    final k = dateKey(app.today);
    _days.remove(k);
    st.daily.delete(k);
    touch();
  }

  // ───────── الإحصاءات ─────────
  bool get todayHasProgress {
    version.value;
    final m = _days[dateKey(app.today)];
    return m != null && m.values.any((v) => v > 0);
  }

  int get totalToday => todayDefs.length;
  int get completedToday => todayDefs.where((a) => isDoneOn(a, app.today)).length;
  int get remainingToday => totalToday - completedToday;
  double get percentToday => totalToday == 0 ? 0 : completedToday / totalToday;

  double completionOn(DateTime d) {
    final list = defsFor(d);
    if (list.isEmpty) return 0;
    final done = list.where((a) => isDoneOn(a, d)).length;
    return done / list.length;
  }

  int doneCountOn(DateTime d) => defsFor(d).where((a) => isDoneOn(a, d)).length;

  /// مجموع الأنشطة المنجزة في كل الأيام
  int totalCompletedAllTime() {
    var total = 0;
    for (final k in _days.keys) {
      total += doneCountOn(parseKey(k));
    }
    return total;
  }

  /// عدد الأيام المتتالية (تنتهي اليوم أو أمس) التي تحقق الشرط
  int streakWhere(bool Function(DateTime) pred) {
    var d = app.today;
    if (!pred(d)) d = addDays(d, -1);
    var s = 0;
    while (s < 5000 && pred(d)) {
      s++;
      d = addDays(d, -1);
    }
    return s;
  }

  // ───────── تخصيص الأنشطة ─────────
  void reorder(int oldIndex, int newIndex) {
    if (newIndex > oldIndex) newIndex -= 1;
    final item = defs.removeAt(oldIndex);
    defs.insert(newIndex, item);
    _saveDefs();
    touch();
  }

  void setEnabled(String id, bool v) {
    final d = defById(id);
    if (d == null) return;
    d.enabled = v;
    _saveDefs();
    touch();
  }

  void updateDef(ActivityDef d, {String? title, String? description, int? target, int? step, String? icon}) {
    if (title != null && title.trim().isNotEmpty) d.title = title.trim();
    if (description != null) d.description = description.trim();
    if (target != null && d.counter && d.id != 'quran') {
      d.target = max(1, target);
      if (countToday(d.id) > d.target) writeRaw(d.id, d.target);
    }
    if (step != null) d.step = max(1, step);
    if (icon != null) d.icon = icon;
    _saveDefs();
    touch();
  }

  void addCustom({
    required String title,
    required String description,
    required bool counter,
    int target = 1,
    int step = 1,
    String icon = 'star',
  }) {
    defs.add(ActivityDef(
      id: 'c_${DateTime.now().millisecondsSinceEpoch}',
      title: title.trim(),
      description: description.trim(),
      icon: icon,
      target: counter ? max(2, target) : 1,
      step: max(1, step),
      counter: counter,
      custom: true,
    ));
    _saveDefs();
    touch();
  }

  void deleteCustom(String id) {
    defs.removeWhere((d) => d.id == id && d.custom);
    _saveDefs();
    touch();
  }

  /// تفاصيل التقدّم لعرضها في الإحصاءات
  Iterable<String> get dayKeys => _days.keys;

  void clearAllInMemory() {
    _days.clear();
    defs = ActivityDef.defaults();
    touch();
  }
}
