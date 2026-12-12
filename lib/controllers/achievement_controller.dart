import 'package:get/get.dart';

import '../core/ui_helpers.dart';
import '../core/utils.dart';
import '../services/storage_service.dart';
import 'activity_controller.dart';
import 'app_controller.dart';
import 'challenge_controller.dart';
import 'journey_controller.dart';
import 'quran_controller.dart';
import 'tasbeeh_controller.dart';

class BadgeDef {
  final String id;
  final String title;
  final String description;
  final String icon;
  const BadgeDef(this.id, this.title, this.description, this.icon);
}

/// الأوسمة والإحصاءات الشخصية (خاصة بالمستخدم فقط، بلا منافسة أو مشاركة عامة).
class AchievementController extends GetxController {
  final StorageService st = Get.find<StorageService>();
  ActivityController get act => Get.find<ActivityController>();
  AppController get app => Get.find<AppController>();

  static const List<BadgeDef> badges = [
    BadgeDef('first_step', 'الخطوة الأولى', 'أنجز أول عبادة في رحلتك', 'flag'),
    BadgeDef('consistent_7', 'عابد مواظب',
        'أنجز نصف عبادات اليوم على الأقل لمدة ٧ أيام متتالية', 'star'),
    BadgeDef('quran_7', 'رفيق القرآن', 'اقرأ القرآن ٧ أيام متتالية', 'quran'),
    BadgeDef('tasbeeh_1000', 'سيّد التسبيح', 'أتمّ ١٠٠٠ ذكر في المسبحة', 'tasbeeh'),
    BadgeDef('challenge_5', 'بطل التحديات', 'أتمّ ٥ تحديات', 'trophy'),
    BadgeDef('ramadan_ready', 'مستعد لرمضان', 'أكمل رحلة التحضير في رجب وشعبان', 'moon'),
    BadgeDef('khatma_1', 'ختمة مباركة', 'أتمّ ختمة كاملة للقرآن', 'book'),
    BadgeDef('streak_30', 'ثبات ٣٠ يوماً', 'حافظ على سلسلة عبادة ٣٠ يوماً متتالياً', 'heart'),
  ];

  final earned = <String, String>{}.obs; // id → التاريخ
  final totalCompleted = 0.obs;
  final streak = 0.obs;
  final consistentStreak = 0.obs;
  final quranStreak = 0.obs;

  bool _firstRun = true;

  @override
  void onInit() {
    super.onInit();
    final raw = st.read(st.meta, 'badges');
    if (raw is Map) {
      earned.assignAll(raw.map((k, v) => MapEntry(k as String, v as String)));
    }
    const d = Duration(milliseconds: 400);
    debounce(act.version, (_) => recompute(), time: d);
    debounce(Get.find<ChallengeController>().version, (_) => recompute(), time: d);
    debounce(Get.find<TasbeehController>().totalAll, (_) => recompute(), time: d);
    debounce(Get.find<QuranController>().khatmaCount, (_) => recompute(), time: d);
    recompute();
  }

  void recompute() {
    totalCompleted.value = act.totalCompletedAllTime();
    streak.value = act.streakWhere((d) => act.doneCountOn(d) >= 1);
    consistentStreak.value = act.streakWhere((d) => act.completionOn(d) >= 0.5);
    quranStreak.value = act.streakWhere((d) => act.countOn('quran', d) > 0);
    _awardBadges();
    _firstRun = false;
  }

  bool _condition(String id) {
    switch (id) {
      case 'first_step':
        return totalCompleted.value >= 1;
      case 'consistent_7':
        return consistentStreak.value >= 7;
      case 'quran_7':
        return quranStreak.value >= 7;
      case 'tasbeeh_1000':
        return Get.find<TasbeehController>().totalAll.value >= 1000;
      case 'challenge_5':
        return Get.find<ChallengeController>().completedTotal >= 5;
      case 'ramadan_ready':
        return Get.find<JourneyController>().preparationComplete;
      case 'khatma_1':
        return Get.find<QuranController>().khatmaCount.value >= 1;
      case 'streak_30':
        return streak.value >= 30;
    }
    return false;
  }

  void _awardBadges() {
    var changed = false;
    for (final b in badges) {
      if (earned.containsKey(b.id)) continue;
      if (_condition(b.id)) {
        earned[b.id] = dateKey(app.today);
        changed = true;
        if (!_firstRun) toast('وسام جديد: ${b.title}', b.description);
      }
    }
    if (changed) st.write(st.meta, 'badges', Map<String, String>.from(earned));
  }

  bool isEarned(String id) => earned.containsKey(id);
  int get earnedCount => earned.length;

  void clearAllInMemory() {
    earned.clear();
    totalCompleted.value = 0;
    streak.value = 0;
    consistentStreak.value = 0;
    quranStreak.value = 0;
  }
}
