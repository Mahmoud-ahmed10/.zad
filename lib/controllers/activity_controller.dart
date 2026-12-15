import 'dart:math';

import 'package:get/get.dart';

import '../core/hijri.dart';
import '../core/utils.dart';
import '../models/activity_def.dart';
import '../services/storage_service.dart';
import 'adhkar_controller.dart';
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

  /// كميات «مُودَعة» في أيام سابقة/أُنهيت: لا تظهر في واجهة اليوم لكنها تُحتسب في الإحصاءات.
  final Map<String, Map<String, int>> _banked = {};

  /// الأيام التي ضغط فيها المستخدم «أنهيت اليوم» (مع لقطة ما أُودع لإمكان التراجع).
  final Map<String, Map<String, int>> _closed = {};

  @override
  void onInit() {
    super.onInit();
    _loadDefs();
    _loadDays();
    ever(app.todayKey, (_) => touch());
    ever(app.hijriVersion, (_) => touch());
  }

  void touch() => version.value++;

  // ───────── السنن الرواتب (اختيارية، لا تؤثر في إنجاز بطاقة الصلوات) ─────────
  static const List<Sunnah> sunanList = [
    Sunnah('fajr_b', 'قبل الفجر', 2),
    Sunnah('dhuhr_b', 'قبل الظهر', 4),
    Sunnah('dhuhr_a', 'بعد الظهر', 2),
    Sunnah('maghrib_a', 'بعد المغرب', 2),
    Sunnah('isha_a', 'بعد العشاء', 2),
  ];

  Map<String, dynamic> _sunanRaw() {
    final r = st.read(st.meta, 'sunan');
    return r is Map ? Map<String, dynamic>.from(r) : <String, dynamic>{};
  }

  Set<String> sunanToday() {
    version.value;
    final l = _sunanRaw()[dateKey(app.today)];
    return l is List ? l.map((e) => e.toString()).toSet() : <String>{};
  }

  int sunanRakaatToday() =>
      sunanList.where((s) => sunanToday().contains(s.id)).fold(0, (a, s) => a + s.rakaat);

  void toggleSunnah(String id) {
    final m = _sunanRaw();
    final k = dateKey(app.today);
    final cur = sunanToday();
    cur.contains(id) ? cur.remove(id) : cur.add(id);
    m[k] = cur.toList();
    if (m.length > 40) {
      final keys = m.keys.toList()..sort();
      for (final old in keys.take(m.length - 40)) {
        m.remove(old);
      }
    }
    st.write(st.meta, 'sunan', m);
    touch();
  }

  void _clearSunanToday() {
    final m = _sunanRaw();
    if (m.remove(dateKey(app.today)) != null) st.write(st.meta, 'sunan', m);
  }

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

  void _saveBank() {
    st.write(st.meta, 'banked', _banked);
    st.write(st.meta, 'closed', _closed);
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
    for (final entry in {'banked': _banked, 'closed': _closed}.entries) {
      final raw = st.read(st.meta, entry.key);
      if (raw is Map) {
        raw.forEach((k, v) {
          if (v is Map) {
            entry.value[k as String] = v.map((a, b) => MapEntry(a as String, (b as num).toInt()));
          }
        });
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

  /// الكمية الظاهرة في واجهة ذلك اليوم (قبل الإيداع)
  int rawOn(String id, DateTime d) => _days[dateKey(d)]?[id] ?? 0;

  int bankedOn(String id, DateTime d) => _banked[dateKey(d)]?[id] ?? 0;

  /// الكمية الفعلية ليوم ما (الظاهرة + المُودَعة): تعتمد عليها الإحصاءات والتحديات والرحلة
  int countOn(String id, DateTime d) => rawOn(id, d) + bankedOn(id, d);

  /// عدّاد اليوم الظاهر في الواجهة (تفاعلي)
  int countOf(String id) {
    version.value;
    return rawOn(id, app.today);
  }

  int countToday(String id) => rawOn(id, app.today);

  /// إنجاز فعلي (للإحصاءات)
  bool isDoneOn(ActivityDef a, DateTime d) => countOn(a.id, d) >= targetOf(a);

  /// إنجاز الظاهر في واجهة اليوم
  bool isDoneRaw(ActivityDef a, DateTime d) {
    // ورد القرآن بعد إضافته للختمة يبقى «منجزاً» اليوم رغم تصفير العدّاد
    if (a.id == 'quran' && !_closed.containsKey(dateKey(d))) return countOn(a.id, d) >= targetOf(a);
    return rawOn(a.id, d) >= targetOf(a);
  }

  bool isDone(ActivityDef a) {
    version.value;
    return isDoneRaw(a, app.today);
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
    final done = isDoneRaw(a, app.today);
    setCount(a.id, done ? 0 : targetOf(a));
  }

  /// إعادة ضبط تقدّم اليوم
  void resetToday() {
    if (Get.isRegistered<AdhkarController>()) {
      Get.find<AdhkarController>().clearFor('morning');
      Get.find<AdhkarController>().clearFor('evening');
    }
    final q = Get.find<QuranController>();
    final pages = countToday('quran');
    if (pages > 0) q.addPages(-pages);
    q.resetCommittedToday();
    final k = dateKey(app.today);
    _days.remove(k);
    st.daily.delete(k);
    _banked.remove(k);
    _closed.remove(k);
    _clearSunanToday();
    _saveBank();
    touch();
  }

  // ───────── إنهاء اليوم ─────────
  bool get isClosedToday {
    version.value;
    return _closed.containsKey(dateKey(app.today));
  }

  /// يمكن إنهاء اليوم عند إنجاز كل عبادات اليوم الظاهرة
  bool get canCloseToday => !isClosedToday && totalToday > 0 && completedToday == totalToday;

  /// عدد الأيام المتتالية التي أُنهيت (تنتهي اليوم أو أمس)
  int get closedStreak {
    version.value;
    var d = app.today;
    if (!_closed.containsKey(dateKey(d))) d = addDays(d, -1);
    var s = 0;
    while (s < 5000 && _closed.containsKey(dateKey(d))) {
      s++;
      d = addDays(d, -1);
    }
    return s;
  }

  /// «أنهيت اليوم»: يُسجَّل اليوم في السلسلة المتتالية ويُصفَّر تقدّم العبادات ليوم جديد.
  void closeToday() {
    if (!canCloseToday) return;
    final q = Get.find<QuranController>();
    q.commitToday(silent: true); // ورد القرآن غير المضاف يُضاف إلى الختمة أولاً
    final k = dateKey(app.today);
    final snap = Map<String, int>.from(_days[k] ?? {});
    final bank = _banked.putIfAbsent(k, () => {});
    snap.forEach((id, v) {
      if (v > 0) bank[id] = (bank[id] ?? 0) + v;
    });
    snap['quran'] = bank['quran'] ?? 0;
    snap['__qc'] = q.committedToday;
    snap.removeWhere((id, v) => v <= 0);
    _closed[k] = snap;
    _days.remove(k);
    st.daily.delete(k);
    q.forgetCommittedToday();
    if (Get.isRegistered<AdhkarController>()) {
      Get.find<AdhkarController>().clearFor('morning');
      Get.find<AdhkarController>().clearFor('evening');
    }
    _saveBank();
    touch();
  }

  /// التراجع عن «أنهيت اليوم» (يعيد تقدّم اليوم كما كان)
  void undoCloseToday() {
    final k = dateKey(app.today);
    final snap = _closed.remove(k);
    if (snap == null) return;
    final bank = _banked[k];
    final raw = _days.putIfAbsent(k, () => {});
    snap.forEach((id, v) {
      if (id == '__qc') return;
      if (bank != null) {
        final left = (bank[id] ?? 0) - v;
        if (left > 0) {
          bank[id] = left;
        } else {
          bank.remove(id);
        }
      }
      raw[id] = (raw[id] ?? 0) + v;
    });
    if (bank != null && bank.isEmpty) _banked.remove(k);
    st.write(st.daily, k, raw);
    Get.find<QuranController>().restoreCommitted(snap['__qc'] ?? 0);
    // ورد القرآن: لا يُعاد تسجيله من جديد في الختمة، لذا نُعيد الصفحات ورداً معلّقاً
    _saveBank();
    touch();
  }

  /// إيداع كمية من عدّاد اليوم (مثل ورد القرآن بعد إضافته للختمة): تبقى في الإحصاءات.
  void bank(String id, int amount) {
    if (amount <= 0) return;
    final k = dateKey(app.today);
    final cur = rawOn(id, app.today);
    final take = min(cur, amount);
    final b = _banked.putIfAbsent(k, () => {});
    b[id] = (b[id] ?? 0) + take;
    writeRaw(id, cur - take);
    _saveBank();
  }

  // ───────── الإحصاءات ─────────
  bool get todayHasProgress {
    version.value;
    final m = _days[dateKey(app.today)];
    return m != null && m.values.any((v) => v > 0);
  }

  int get totalToday => todayDefs.length;
  int get completedToday => todayDefs.where((a) => isDoneRaw(a, app.today)).length;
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
    for (final k in {..._days.keys, ..._banked.keys}) {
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
  Iterable<String> get dayKeys => {..._days.keys, ..._banked.keys};

  void clearAllInMemory() {
    _days.clear();
    _banked.clear();
    _closed.clear();
    defs = ActivityDef.defaults();
    touch();
  }
}

class Sunnah {
  final String id;
  final String label;
  final int rakaat;
  const Sunnah(this.id, this.label, this.rakaat);
}
