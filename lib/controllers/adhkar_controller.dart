import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../core/ui_helpers.dart';
import '../data/adhkar_data.dart';
import '../services/storage_service.dart';
import 'activity_controller.dart';
import 'app_controller.dart';

/// عدّادات أذكار الصباح والمساء لليوم الحالي (تبدأ من الصفر كل يوم جديد).
/// عند إتمام كل أذكار الجلسة تُسجَّل عبادة «أذكار الصباح/المساء» تلقائياً.
class AdhkarController extends GetxController {
  final StorageService st = Get.find<StorageService>();
  ActivityController get act => Get.find<ActivityController>();
  AppController get app => Get.find<AppController>();

  final version = 0.obs;
  String _day = '';
  final Map<String, Map<String, int>> _counts = {'morning': {}, 'evening': {}};

  @override
  void onInit() {
    super.onInit();
    _load();
    ever(app.todayKey, (_) {
      _ensureToday();
      version.value++;
    });
  }

  String _k(AdhkarKind k) => k == AdhkarKind.morning ? 'morning' : 'evening';

  void _load() {
    final raw = st.read(st.meta, 'adhkar');
    if (raw is Map && raw['day'] == app.todayKey.value) {
      _day = raw['day'] as String;
      for (final key in ['morning', 'evening']) {
        final m = raw[key];
        if (m is Map) {
          _counts[key] = m.map((a, b) => MapEntry(a as String, (b as num).toInt()));
        }
      }
    } else {
      _day = app.todayKey.value;
    }
  }

  void _ensureToday() {
    if (_day != app.todayKey.value) {
      _day = app.todayKey.value;
      _counts['morning'] = {};
      _counts['evening'] = {};
      _save();
    }
  }

  void _save() {
    st.write(st.meta, 'adhkar', {
      'day': _day,
      'morning': _counts['morning'],
      'evening': _counts['evening'],
    });
  }

  // ───────── القراءة ─────────
  int countOf(AdhkarKind k, AdhkarItem a) {
    version.value;
    _ensureToday();
    return _counts[_k(k)]![a.id] ?? 0;
  }

  bool isItemDone(AdhkarKind k, AdhkarItem a) => countOf(k, a) >= a.count;

  List<AdhkarItem> items(AdhkarKind k) => AdhkarData.forKind(k);

  int doneItems(AdhkarKind k) => items(k).where((a) => isItemDone(k, a)).length;

  bool isAllDone(AdhkarKind k) => doneItems(k) == items(k).length;

  double progress(AdhkarKind k) {
    final list = items(k);
    if (list.isEmpty) return 0;
    var got = 0;
    var total = 0;
    for (final a in list) {
      got += countOf(k, a).clamp(0, a.count);
      total += a.count;
    }
    return total == 0 ? 0 : got / total;
  }

  String _activityId(AdhkarKind k) => k == AdhkarKind.morning ? 'morning' : 'evening';

  // ───────── الإجراءات ─────────
  void tap(AdhkarKind k, AdhkarItem a) {
    _ensureToday();
    final cur = _counts[_k(k)]![a.id] ?? 0;
    if (cur >= a.count) return;
    final next = cur + 1;
    _counts[_k(k)]![a.id] = next;
    if (next >= a.count) {
      HapticFeedback.mediumImpact();
    } else {
      HapticFeedback.selectionClick();
    }
    _afterChange(k);
  }

  /// إتمام ذكر واحد دفعة واحدة
  void completeItem(AdhkarKind k, AdhkarItem a) {
    _ensureToday();
    _counts[_k(k)]![a.id] = a.count;
    _afterChange(k);
  }

  /// «أتممتُ كل الأذكار»
  void completeAll(AdhkarKind k) {
    _ensureToday();
    for (final a in items(k)) {
      _counts[_k(k)]![a.id] = a.count;
    }
    _afterChange(k);
  }

  /// تصفير ذكر واحد
  void resetItem(AdhkarKind k, AdhkarItem a) {
    _counts[_k(k)]!.remove(a.id);
    _afterChange(k);
  }

  /// تصفير كل أذكار الجلسة (ويتراجع تسجيل العبادة)
  void resetAll(AdhkarKind k) {
    _counts[_k(k)] = {};
    _afterChange(k);
  }

  void _afterChange(AdhkarKind k) {
    _save();
    version.value++;
    final id = _activityId(k);
    final done = isAllDone(k);
    final wasDone = act.countToday(id) >= 1;
    if (done && !wasDone) {
      act.setCount(id, 1);
      toast('تقبّل الله منك', 'أتممت ${k == AdhkarKind.morning ? 'أذكار الصباح' : 'أذكار المساء'}، وتبدأ من جديد غداً.');
    } else if (!done && wasDone) {
      act.setCount(id, 0);
    }
  }

  /// يُستدعى عند التراجع عن العبادة من قائمة اليوم
  void clearFor(String activityId) {
    if (activityId == 'morning') {
      _counts['morning'] = {};
    } else if (activityId == 'evening') {
      _counts['evening'] = {};
    } else {
      return;
    }
    _save();
    version.value++;
  }

  void clearAllInMemory() {
    _counts['morning'] = {};
    _counts['evening'] = {};
    version.value++;
  }
}
