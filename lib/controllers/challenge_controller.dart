import 'package:get/get.dart';

import '../core/ui_helpers.dart';
import '../core/utils.dart';
import '../data/challenge_catalog.dart';
import '../models/challenge.dart';
import '../services/storage_service.dart';
import 'activity_controller.dart';
import 'app_controller.dart';

/// نظام التحديات: التقدّم يُحسب تلقائياً من سجلّ الأنشطة، أو يدوياً بتسجيل اليوم.
class ChallengeController extends GetxController {
  final StorageService st = Get.find<StorageService>();
  ActivityController get act => Get.find<ActivityController>();
  AppController get app => Get.find<AppController>();

  final version = 0.obs;
  final Map<String, ChallengeState> _states = {};
  final Map<String, int> _times = {};
  List<Challenge> personal = [];

  @override
  void onInit() {
    super.onInit();
    _load();
    debounce(act.version, (_) => evaluate(), time: const Duration(milliseconds: 300));
    ever(app.todayKey, (_) {
      evaluate();
      version.value++;
    });
    evaluate();
  }

  // ───────── التحميل والحفظ ─────────
  void _load() {
    final raw = st.read(st.challenges, 'states');
    if (raw is Map) {
      raw.forEach((k, v) {
        try {
          _states[k as String] = ChallengeState.fromJson(Map<String, dynamic>.from(v as Map));
        } catch (_) {}
      });
    }
    final t = st.read(st.challenges, 'times');
    if (t is Map) {
      t.forEach((k, v) => _times[k as String] = (v as num).toInt());
    }
    final p = st.read(st.challenges, 'personal');
    if (p is List) {
      personal = p
          .map((e) => Challenge.personalFromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    }
  }

  void _save() {
    st.write(st.challenges, 'states', _states.map((k, v) => MapEntry(k, v.toJson())));
    st.write(st.challenges, 'times', _times);
    st.write(st.challenges, 'personal', personal.map((c) => c.toJson()).toList());
  }

  // ───────── القوائم ─────────
  List<Challenge> byCategory(ChallengeCategory c) {
    version.value;
    if (c == ChallengeCategory.personal) return List.of(personal);
    return ChallengeCatalog.all.where((x) => x.category == c).toList();
  }

  List<Challenge> forStage(String stage) => ChallengeCatalog.forStage(stage);

  Iterable<Challenge> get _everything => [...ChallengeCatalog.all, ...personal];

  // ───────── التقدّم ─────────
  ChallengeProgress progress(Challenge c) {
    version.value;
    act.version.value;
    final s = _states[c.id];
    final today = app.today;
    final todayK = dateKey(today);
    if (s == null) return ChallengeProgress(ChallengeStatus.notStarted, 0, c.target);
    if (c.category == ChallengeCategory.daily && s.startedAt != todayK) {
      return ChallengeProgress(ChallengeStatus.notStarted, 0, c.target);
    }
    final doneToday = s.manualDates.contains(todayK);
    if (s.completed) {
      return ChallengeProgress(ChallengeStatus.completed, c.target, c.target, doneToday: doneToday);
    }

    final start = parseKey(s.startedAt);
    final end = addDays(start, c.durationDays - 1);
    final last = today.isAfter(end) ? end : today;
    var current = 0;
    var broken = false;

    switch (c.type) {
      case ChallengeType.manual:
        current = s.manualCount;
        break;
      case ChallengeType.activitySum:
        for (var d = start; !d.isAfter(last); d = addDays(d, 1)) {
          current += act.countOn(c.activityId!, d);
        }
        break;
      case ChallengeType.activityDays:
        final def = act.defById(c.activityId!);
        for (var d = start; !d.isAfter(last); d = addDays(d, 1)) {
          final done = def != null ? act.isDoneOn(def, d) : act.countOn(c.activityId!, d) > 0;
          if (done) current++;
        }
        break;
      case ChallengeType.activityStreak:
        final def = act.defById(c.activityId!);
        for (var d = start; !d.isAfter(last); d = addDays(d, 1)) {
          final done = def != null ? act.isDoneOn(def, d) : act.countOn(c.activityId!, d) > 0;
          if (done) {
            current++;
          } else if (d.isBefore(today)) {
            broken = true;
            break;
          }
        }
        break;
    }

    // لا إتمام تلقائي: عند بلوغ العدد يصبح الزر متاحاً ويقرّر المستخدم
    if (current >= c.target) {
      return ChallengeProgress(ChallengeStatus.ready, c.target, c.target, doneToday: doneToday);
    }
    if (broken || today.isAfter(end)) {
      return ChallengeProgress(ChallengeStatus.lapsed, current, c.target, doneToday: doneToday);
    }
    return ChallengeProgress(ChallengeStatus.active, current, c.target, doneToday: doneToday);
  }

  /// الإتمام يدوي فقط (زر «أكملت التحدي» بعد بلوغ العدد المطلوب)؛ هنا نحدّث الواجهة فقط.
  void evaluate() {
    version.value++;
  }

  // ───────── الإجراءات ─────────
  void start(Challenge c) {
    _states[c.id] = ChallengeState(startedAt: dateKey(app.today));
    _save();
    version.value++;
    evaluate();
  }

  /// تسجيل إنجاز: +١ في كل ضغطة حتى يبلغ عدد أيام التحدي
  void incrementManual(Challenge c) {
    var s = _states[c.id];
    if (s == null) {
      start(c);
      s = _states[c.id]!;
    }
    if (s.completed || s.manualCount >= c.target) return;
    s.manualCount++;
    final k = dateKey(app.today);
    if (!s.manualDates.contains(k)) s.manualDates.add(k);
    _save();
    version.value++;
  }

  /// تراجع عن آخر تسجيل
  void decrementManual(Challenge c) {
    final s = _states[c.id];
    if (s == null || s.completed || s.manualCount <= 0) return;
    s.manualCount--;
    if (s.manualCount < s.manualDates.length) s.manualDates.removeLast();
    _save();
    version.value++;
  }

  void addPersonal({
    required String title,
    required String description,
    required int days,
    required int difficulty,
    required String icon,
  }) {
    final id = 'p_${DateTime.now().millisecondsSinceEpoch}';
    personal.add(Challenge.personalFromJson({
      'id': id,
      'title': title.trim(),
      'description': description.trim(),
      'durationDays': days < 1 ? 1 : days,
      'difficulty': difficulty,
      'icon': icon,
    }));
    _save();
    version.value++;
  }

  void deletePersonal(String id) {
    personal.removeWhere((c) => c.id == id);
    _states.remove(id);
    _times.remove(id);
    _save();
    version.value++;
  }

  /// المستخدم يعلن إتمام التحدي بنفسه (يُحتسب مكتملاً ويُمنح الوسام)
  void completeNow(Challenge c) {
    final s = _states[c.id];
    if (s == null || s.completed) return;
    if (progress(c).status != ChallengeStatus.ready) {
      toast('لم يكتمل بعد', 'أكمل عدد المرات المطلوب أولاً ثم اضغط «أكملت التحدي».');
      return;
    }
    s.completed = true;
    s.forced = true;
    _times[c.id] = (_times[c.id] ?? 0) + 1;
    _save();
    version.value++;
    toast('ما شاء الله! أتممت التحدي', '${c.title}\n${c.badge}');
  }

  void resetChallenge(String id) {
    if (_states.remove(id) != null) {
      _save();
      version.value++;
    }
  }

  void resetAll() {
    _states.clear();
    _times.clear();
    _save();
    version.value++;
  }

  // ───────── الإحصاءات ─────────
  bool get hasAnyProgress {
    version.value;
    return _states.isNotEmpty || _times.isNotEmpty;
  }

  int get completedTotal {
    version.value;
    return _times.values.fold(0, (a, b) => a + b);
  }

  int get activeCount {
    version.value;
    return _everything.where((c) {
      final st = progress(c).status;
      return st == ChallengeStatus.active || st == ChallengeStatus.ready;
    }).length;
  }

  int timesCompleted(String id) => _times[id] ?? 0;

  void clearAllInMemory() {
    _states.clear();
    _times.clear();
    personal = [];
    version.value++;
  }
}
