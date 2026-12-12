import 'dart:math';

import 'package:get/get.dart';

import '../core/ui_helpers.dart';
import '../core/utils.dart';
import '../services/storage_service.dart';
import 'activity_controller.dart';
import 'app_controller.dart';

/// متتبع القرآن: صفحات اليوم، الجزء، الختمة، ومخطط ختمة رمضان.
class QuranController extends GetxController {
  static const int totalMushafPages = 604;

  /// صفحة بداية كل جزء في مصحف المدينة (١ → ٣٠)
  static const List<int> juzStarts = [
    1, 22, 42, 62, 82, 102, 121, 142, 162, 182,
    201, 222, 242, 262, 282, 302, 322, 342, 362, 382,
    402, 422, 442, 462, 482, 502, 522, 542, 562, 582,
  ];

  final StorageService st = Get.find<StorageService>();
  ActivityController get act => Get.find<ActivityController>();
  AppController get app => Get.find<AppController>();

  final dailyGoal = 5.obs;
  final currentPage = 0.obs; // عدد الصفحات المكتملة من الختمة الحالية (0..603)
  final khatmaCount = 0.obs;
  final totalPages = 0.obs;
  final plannerKhatmas = 1.obs;
  final plannerDays = 30.obs;

  @override
  void onInit() {
    super.onInit();
    final raw = st.read(st.quran, 'state');
    if (raw is Map) {
      dailyGoal.value = (raw['goal'] ?? 5) as int;
      currentPage.value = (raw['page'] ?? 0) as int;
      khatmaCount.value = (raw['khatma'] ?? 0) as int;
      totalPages.value = (raw['total'] ?? 0) as int;
      plannerKhatmas.value = (raw['pk'] ?? 1) as int;
      plannerDays.value = (raw['pd'] ?? 30) as int;
    }
  }

  void _save() {
    st.write(st.quran, 'state', {
      'goal': dailyGoal.value,
      'page': currentPage.value,
      'khatma': khatmaCount.value,
      'total': totalPages.value,
      'pk': plannerKhatmas.value,
      'pd': plannerDays.value,
    });
  }

  // ───────── القراءة ─────────
  int get todayPages => act.countOf('quran');
  int pagesOn(DateTime d) => act.countOn('quran', d);

  void addPages(int n) {
    final old = act.countToday('quran');
    final newDay = max(0, old + n);
    final delta = newDay - old;
    if (delta == 0) return;

    var p = currentPage.value + delta;
    var k = khatmaCount.value;
    var completedKhatma = false;
    while (p >= totalMushafPages) {
      p -= totalMushafPages;
      k++;
      completedKhatma = true;
    }
    while (p < 0) {
      if (k > 0) {
        p += totalMushafPages;
        k--;
      } else {
        p = 0;
      }
    }
    currentPage.value = p;
    khatmaCount.value = k;
    totalPages.value = max(0, totalPages.value + delta);
    _save();
    act.writeRaw('quran', newDay);

    if (completedKhatma) {
      toast('ما شاء الله، ختمة مباركة!', 'أتممت ختمة كاملة للقرآن الكريم. تقبّل الله منك.');
    } else if (delta > 0 && old < dailyGoal.value && newDay >= dailyGoal.value) {
      toast('أحسنت!', 'أتممت وردك اليوم. زادك الله نوراً.');
    }
  }

  void setPosition(int page) {
    currentPage.value = page.clamp(0, totalMushafPages - 1);
    _save();
  }

  void setGoal(int g) {
    dailyGoal.value = g.clamp(1, 100);
    _save();
    act.touch();
  }

  // ───────── الأجزاء ─────────
  int juzEnd(int juz) => juz >= 30 ? totalMushafPages : juzStarts[juz] - 1;

  bool isJuzComplete(int juz) => currentPage.value >= juzEnd(juz);

  int get juzCompleted {
    var c = 0;
    for (var j = 1; j <= 30; j++) {
      if (isJuzComplete(j)) c++;
    }
    return c;
  }

  /// الجزء الذي توجد فيه الصفحة التالية للقراءة
  int get currentJuz {
    final next = min(currentPage.value + 1, totalMushafPages);
    var j = 1;
    for (var i = 0; i < 30; i++) {
      if (next >= juzStarts[i]) j = i + 1;
    }
    return j;
  }

  double get khatmaProgress => currentPage.value / totalMushafPages;
  int get remainingPages => totalMushafPages - currentPage.value;

  // ───────── الإحصاءات ─────────
  int get weekPages {
    var s = 0;
    for (var i = 0; i < 7; i++) {
      s += pagesOn(addDays(app.today, -i));
    }
    return s;
  }

  int get readingStreak => act.streakWhere((d) => pagesOn(d) > 0);

  List<int> lastDays(int n) =>
      List.generate(n, (i) => pagesOn(addDays(app.today, -(n - 1 - i))));

  // ───────── مخطط الختمة ─────────
  int get plannerPagesPerDay =>
      (totalMushafPages * plannerKhatmas.value / max(1, plannerDays.value)).ceil();

  /// الأيام المتبقية في رمضان (٣٠ يوماً)
  int get daysLeftInRamadan => max(1, 30 - app.ramadanDay + 1);

  void setPlanner({int? khatmas, int? days}) {
    if (khatmas != null) plannerKhatmas.value = khatmas.clamp(1, 5);
    if (days != null) plannerDays.value = days.clamp(1, 365);
    _save();
  }

  void applyPlannerAsGoal() {
    setGoal(plannerPagesPerDay);
    toast('تم اعتماد الخطة', 'وردك اليومي الآن ${ar(plannerPagesPerDay)} صفحة.');
  }

  void clearAllInMemory() {
    dailyGoal.value = 5;
    currentPage.value = 0;
    khatmaCount.value = 0;
    totalPages.value = 0;
    plannerKhatmas.value = 1;
    plannerDays.value = 30;
  }
}
