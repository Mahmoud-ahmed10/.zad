import 'dart:math';

import 'package:get/get.dart';

import '../core/hijri.dart';
import '../core/utils.dart';
import 'activity_controller.dart';
import 'app_controller.dart';

enum StageState { upcoming, current, done }

class StageInfo {
  final String key;
  final int month;
  final String title;
  final String subtitle;
  final String icon;
  final List<String> focus;
  final int targetDays; // عدد أيام العبادة المطلوبة لإكمال المرحلة

  const StageInfo({
    required this.key,
    required this.month,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.focus,
    required this.targetDays,
  });
}

class StageStatus {
  final StageInfo info;
  final DateTime start;
  final DateTime end;
  final StageState state;
  final int worshipDays;
  final int daysUntilStart;

  const StageStatus(this.info, this.start, this.end, this.state, this.worshipDays, this.daysUntilStart);

  double get progress => (worshipDays / info.targetDays).clamp(0.0, 1.0);
  bool get complete => worshipDays >= info.targetDays;
}

/// رحلتي إلى رمضان: ثلاث مراحل تُحسب تواريخها ديناميكياً من التقويم الهجري.
class JourneyController extends GetxController {
  AppController get app => Get.find<AppController>();
  ActivityController get act => Get.find<ActivityController>();

  static const List<StageInfo> stages = [
    StageInfo(
      key: 'rajab',
      month: 7,
      title: 'رجب',
      subtitle: 'شهر التغيير',
      icon: 'leaf',
      targetDays: 20,
      focus: [
        'التوبة والاستغفار',
        'المحافظة على الصلوات الخمس',
        'القراءة اليومية من القرآن',
        'تحسين العادات الشخصية',
        'الصدقة',
      ],
    ),
    StageInfo(
      key: 'shaban',
      month: 8,
      title: 'شعبان',
      subtitle: 'شهر الاستعداد',
      icon: 'moon',
      targetDays: 20,
      focus: [
        'زيادة وردك من القرآن',
        'الصيام تطوعاً',
        'قيام الليل',
        'أذكار الصباح والمساء',
        'إعداد خطتك الشخصية لرمضان',
      ],
    ),
    StageInfo(
      key: 'ramadan',
      month: 9,
      title: 'رمضان',
      subtitle: 'شهر العبادة',
      icon: 'star',
      targetDays: 25,
      focus: [
        'القرآن يومياً وختمه',
        'التراويح والتهجد',
        'الصدقة والدعاء',
        'اغتنام العشر الأواخر وليلة القدر',
        'الثبات على العبادة كل يوم',
      ],
    ),
  ];

  /// سنة الرحلة الحالية: بعد شوّال ننتظر رحلة العام القادم
  int get journeyYear {
    final h = app.hijri.value;
    return h.month <= 10 ? h.year : h.year + 1;
  }

  /// اليوم "يوم عبادة" إذا أُنجز نصف الأنشطة المفعّلة على الأقل
  bool isWorshipDay(DateTime d) => act.completionOn(d) >= 0.5;

  List<StageStatus> get stageStatuses {
    app.hijri.value;
    app.hijriVersion.value;
    act.version.value;
    final today = app.today;
    final jy = journeyYear;
    final out = <StageStatus>[];
    for (final s in stages) {
      final start = HijriService.toGregorian(jy, s.month, 1);
      final nextStart = HijriService.toGregorian(jy, s.month + 1, 1);
      final end = addDays(nextStart, -1);
      StageState state;
      if (today.isBefore(start)) {
        state = StageState.upcoming;
      } else if (today.isBefore(nextStart)) {
        state = StageState.current;
      } else {
        state = StageState.done;
      }
      var wd = 0;
      if (!today.isBefore(start)) {
        final last = today.isAfter(end) ? end : today;
        for (var d = start; !d.isAfter(last); d = addDays(d, 1)) {
          if (isWorshipDay(d)) wd++;
        }
      }
      out.add(StageStatus(s, start, end, state, wd, max(0, daysBetween(today, start))));
    }
    return out;
  }

  double get overallProgress {
    final list = stageStatuses;
    var got = 0;
    var total = 0;
    for (final s in list) {
      got += min(s.worshipDays, s.info.targetDays);
      total += s.info.targetDays;
    }
    return total == 0 ? 0 : got / total;
  }

  /// مرحلتا رجب وشعبان مكتملتان = "مستعد لرمضان"
  bool get preparationComplete {
    final l = stageStatuses;
    return l[0].complete && l[1].complete;
  }

  /// ملخص رمضان لشاشة العيد
  ({int worshipDays, int activities, int charityDays, int pages}) get ramadanSummary {
    final st = stageStatuses[2];
    var activities = 0;
    var charity = 0;
    var pages = 0;
    final today = app.today;
    final last = today.isAfter(st.end) ? st.end : today;
    for (var d = st.start; !d.isAfter(last); d = addDays(d, 1)) {
      activities += act.doneCountOn(d);
      if (act.countOn('charity', d) > 0) charity++;
      pages += act.countOn('quran', d);
    }
    return (
      worshipDays: st.worshipDays,
      activities: activities,
      charityDays: charity,
      pages: pages,
    );
  }
}
