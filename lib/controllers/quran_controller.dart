import 'dart:math';

import 'package:get/get.dart';

import '../core/ui_helpers.dart';
import '../core/utils.dart';
import '../services/storage_service.dart';
import 'activity_controller.dart';
import 'app_controller.dart';
import 'reader_controller.dart';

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
    _loadCommitted();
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

  /// يضيف/يحذف صفحات من ورد اليوم فقط (لا يغيّر الختمة حتى الضغط على «أتممت وردي»).
  void addPages(int n) {
    final old = act.countToday('quran');
    final newDay = max(0, old + n);
    if (newDay == old) return;
    act.writeRaw('quran', newDay);
    final total = newDay + act.bankedOn('quran', app.today);
    if (n > 0 && total >= dailyGoal.value && total - n < dailyGoal.value) {
      toast('أحسنت!', 'بلغت وردك اليوم. اضغط «أتممت وردي» لإضافته إلى ختمتك.');
    }
  }

  // ───────── إضافة الورد إلى الختمة ─────────
  String _cDay = '';
  int _cCount = 0;

  /// الصفحات التي أُضيفت إلى الختمة اليوم
  int get committedToday {
    if (_cDay != app.todayKey.value) return 0;
    return _cCount;
  }

  void _saveCommitted() {
    st.write(st.quran, 'committed', {'day': _cDay, 'n': _cCount});
  }

  void _loadCommitted() {
    final raw = st.read(st.quran, 'committed');
    if (raw is Map) {
      _cDay = (raw['day'] ?? '') as String;
      _cCount = ((raw['n'] ?? 0) as num).toInt();
    }
  }

  /// يحرّك موضع الختمة بمقدار delta (موجب أو سالب). يعيد true إن اكتملت ختمة.
  bool _advance(int delta) {
    var p = currentPage.value + delta;
    var k = khatmaCount.value;
    var completed = false;
    while (p >= totalMushafPages) {
      p -= totalMushafPages;
      k++;
      completed = true;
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
    return completed;
  }

  void _clearMarks() {
    if (Get.isRegistered<QuranReaderController>()) {
      Get.find<QuranReaderController>().clearMarkedPages();
    }
  }

  int get pendingPages => act.countToday('quran');

  /// «أتممت وردي»: يضيف صفحات اليوم إلى الختمة ويصفّر عدّاد الورد
  /// (تبقى محتسبة في الإحصاءات والتحديات).
  void commitToday({bool silent = false}) {
    final n = act.countToday('quran');
    if (n <= 0) return;
    final completed = _advance(n);
    _cDay = app.todayKey.value;
    _cCount = committedToday + n;
    _saveCommitted();
    act.bank('quran', n);
    _clearMarks();
    if (silent) return;
    if (completed) {
      toast('ما شاء الله، ختمة مباركة!', 'أتممت ختمة كاملة للقرآن الكريم. تقبّل الله منك.');
    } else {
      toast('تقبّل الله', 'أُضيفت ${ar(n)} صفحة إلى ختمتك.');
    }
  }

  /// يتراجع عن كل ما أُضيف اليوم إلى الختمة (عند «تصفير اليوم»)
  void resetCommittedToday() {
    final n = committedToday;
    if (n > 0) _advance(-n);
    _cCount = 0;
    _cDay = app.todayKey.value;
    _saveCommitted();
    _clearMarks();
  }

  /// بعد «أنهيت اليوم»: يبدأ يوم جديد بعدّاد فارغ دون المساس بالختمة
  void forgetCommittedToday() {
    _cCount = 0;
    _cDay = app.todayKey.value;
    _saveCommitted();
    _clearMarks();
  }

  /// عند التراجع عن «أنهيت اليوم»: يسحب n صفحة من الختمة لتعود كلها ورداً قيد الإضافة
  void restoreCommitted(int n) {
    if (n > 0) _advance(-n);
    _cCount = 0;
    _cDay = app.todayKey.value;
    _saveCommitted();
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
