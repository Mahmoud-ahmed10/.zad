import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../controllers/app_controller.dart';
import '../controllers/quran_controller.dart';
import '../core/theme.dart';
import '../core/ui_helpers.dart';
import '../core/utils.dart';
import '../widgets/common.dart';
import 'mushaf_screen.dart';

const _shortDays = ['اثن', 'ثلا', 'أرب', 'خمي', 'جمع', 'سبت', 'أحد'];

class QuranScreen extends StatelessWidget {
  const QuranScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final q = Get.find<QuranController>();
    final app = Get.find<AppController>();
    final z = context.z;

    return Scaffold(
      appBar: AppBar(title: const Text('متتبع القرآن')),
      body: Obx(() {
        final page = q.currentPage.value;
        final goal = q.dailyGoal.value;
        final today = q.todayPages;
        final khatmas = q.khatmaCount.value;
        final juz = q.juzCompleted;
        q.plannerDays.value;
        q.plannerKhatmas.value;

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 40),
          children: [
            // ───── المصحف الشريف ─────
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: ZCard(
                onTap: () => Get.to(() => const MushafScreen()),
                gradient: const LinearGradient(
                  colors: [AppColors.darkGreen, AppColors.emerald],
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                ),
                borderColor: Colors.transparent,
                child: Row(
                  children: [
                    const Icon(Icons.menu_book_rounded, color: AppColors.gold, size: 34),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('المصحف الشريف',
                              style: TextStyle(
                                  color: Colors.white, fontSize: 17, fontWeight: FontWeight.w900)),
                          SizedBox(height: 2),
                          Text('اقرأ القرآن كاملاً وسجّل قراءتك في وردك',
                              style: TextStyle(color: AppColors.goldSoft, fontSize: 12.5)),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_left_rounded, color: Colors.white),
                  ],
                ),
              ),
            ),
            // ───── التقدّم الكلي ─────
            ZCard(
              child: Row(
                children: [
                  ProgressRing(
                    value: q.khatmaProgress,
                    size: 130,
                    stroke: 12,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('${ar((q.khatmaProgress * 100).floor())}٪',
                            style: TextStyle(
                                fontSize: 26,
                                fontWeight: FontWeight.w900,
                                color: z.text)),
                        Text('من الختمة',
                            style: TextStyle(fontSize: 12, color: z.subtext)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 18),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _Line(Icons.auto_stories_rounded, 'الصفحة',
                            '${ar(page)} من ${ar(604)}'),
                        _Line(Icons.layers_rounded, 'الأجزاء المكتملة',
                            '${ar(juz)} من ${ar(30)}'),
                        _Line(Icons.menu_book_rounded, 'الجزء الحالي',
                            ar(q.currentJuz)),
                        _Line(Icons.emoji_events_outlined, 'الختمات',
                            ar(khatmas)),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // ───── ورد اليوم ─────
            SectionTitle(
              'وردك اليوم',
              icon: Icons.today_rounded,
              actionLabel: today > 0 ? 'تصفير اليوم' : null,
              onAction: () => q.addPages(-today),
            ),
            ZCard(
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('${ar(today)} صفحة',
                                style: TextStyle(
                                    fontSize: 24,
                                    fontWeight: FontWeight.w900,
                                    color: z.text)),
                            Text(
                              today >= goal
                                  ? 'ما شاء الله، أتممت وردك'
                                  : 'الهدف اليومي: ${ar(goal)} صفحة',
                              style: TextStyle(color: z.subtext, fontSize: 13),
                            ),
                          ],
                        ),
                      ),
                      _GoalStepper(
                        goal: goal,
                        onMinus: () => q.setGoal(goal - 1),
                        onPlus: () => q.setGoal(goal + 1),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  ZProgressBar(goal == 0 ? 0 : (today / goal),
                      height: 10, color: today >= goal ? AppColors.gold : null),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      _PageBtn('−١', () => q.addPages(-1), subtle: true),
                      _PageBtn('+١', () => q.addPages(1)),
                      _PageBtn('+٥', () => q.addPages(5)),
                      _PageBtn('+١٠', () => q.addPages(10)),
                      _PageBtn('عدد', () async {
                        final v = await askNumber(
                            title: 'كم صفحة قرأت اليوم؟',
                            initial: today,
                            max: 604);
                        if (v != null) q.addPages(v - today);
                      }, subtle: true),
                    ],
                  ),
                  if (today > 0) ...[
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: q.commitToday,
                        icon: const Icon(Icons.playlist_add_check_rounded),
                        label: Text('أتممت وردي — أضف ${ar(today)} إلى الختمة'),
                      ),
                    ),
                  ],
                  if (q.committedToday > 0) ...[
                    const SizedBox(height: 10),
                    Text('أُضيف اليوم إلى ختمتك: ${ar(q.committedToday)} صفحة',
                        style: TextStyle(color: z.subtext, fontSize: 12.5)),
                  ],
                ],
              ),
            ),

            // ───── الأجزاء ─────
            const SectionTitle('الأجزاء', icon: Icons.grid_view_rounded),
            ZCard(
              child: Column(
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    alignment: WrapAlignment.center,
                    children: [
                      for (var j = 1; j <= 30; j++) _JuzDot(j, q),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    alignment: WrapAlignment.center,
                    children: [
                      TextButton.icon(
                        onPressed: () async {
                          final v = await askNumber(
                              title: 'كم صفحة أتممتها من المصحف؟',
                              hint: 'من ٠ إلى ٦٠٣',
                              initial: page,
                              max: 603);
                          if (v != null) q.setPosition(v);
                        },
                        icon: const Icon(Icons.edit_location_alt_outlined),
                        label: const Text('تعديل موضع القراءة'),
                      ),
                      if (page > 0)
                        TextButton.icon(
                          onPressed: () async {
                            final ok = await confirmDialog(
                              'تصفير موضع الختمة',
                              'هل تريد إعادة موضع القراءة في الختمة الحالية إلى ٠؟',
                              okLabel: 'تصفير',
                            );
                            if (ok) q.setPosition(0);
                          },
                          icon:
                              Icon(Icons.restart_alt_rounded, color: z.subtext),
                          label: Text('تصفير الموضع',
                              style: TextStyle(color: z.subtext)),
                        ),
                    ],
                  ),
                ],
              ),
            ),

            // ───── آخر ٧ أيام ─────
            const SectionTitle('آخر ٧ أيام', icon: Icons.bar_chart_rounded),
            ZCard(
              child: Column(
                children: [
                  _Bars(values: q.lastDays(7), goal: goal, app: app),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _MiniStat('هذا الأسبوع', '${ar(q.weekPages)} صفحة'),
                      _MiniStat('أيام متتالية', ar(q.readingStreak)),
                      _MiniStat('الإجمالي', '${ar(q.totalPages.value)} صفحة'),
                    ],
                  ),
                ],
              ),
            ),

            // ───── مخطط الختمة ─────
            SectionTitle(
                app.isRamadan
                    ? 'مخطط ختمة رمضان'
                    : 'مخطط الختمة (استعداداً لرمضان)',
                icon: Icons.event_note_rounded),
            _Planner(q: q, app: app),
          ],
        );
      }),
    );
  }
}

class _Line extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  const _Line(this.icon, this.label, this.value);

  @override
  Widget build(BuildContext context) {
    final z = context.z;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Icon(icon, size: 17, color: AppColors.gold),
          const SizedBox(width: 8),
          Expanded(
              child: Text(label,
                  style: TextStyle(fontSize: 13, color: z.subtext))),
          Text(value,
              style: TextStyle(
                  fontSize: 13.5, fontWeight: FontWeight.w800, color: z.text)),
        ],
      ),
    );
  }
}

class _GoalStepper extends StatelessWidget {
  final int goal;
  final VoidCallback onMinus;
  final VoidCallback onPlus;
  const _GoalStepper(
      {required this.goal, required this.onMinus, required this.onPlus});

  @override
  Widget build(BuildContext context) {
    final z = context.z;
    return Container(
      decoration: BoxDecoration(
          color: z.cardAlt, borderRadius: BorderRadius.circular(30)),
      child: Row(
        children: [
          IconButton(
              visualDensity: VisualDensity.compact,
              onPressed: onMinus,
              icon: Icon(Icons.remove_rounded, color: z.primary)),
          Text(ar(goal),
              style: TextStyle(
                  fontWeight: FontWeight.w900, color: z.text, fontSize: 16)),
          IconButton(
              visualDensity: VisualDensity.compact,
              onPressed: onPlus,
              icon: Icon(Icons.add_rounded, color: z.primary)),
        ],
      ),
    );
  }
}

class _PageBtn extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  final bool subtle;
  const _PageBtn(this.label, this.onTap, {this.subtle = false});

  @override
  Widget build(BuildContext context) {
    final z = context.z;
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 3),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () {
            HapticFeedback.selectionClick();
            onTap();
          },
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 13),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: subtle ? z.cardAlt : z.primary,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(label,
                style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: subtle ? z.text : Colors.white)),
          ),
        ),
      ),
    );
  }
}

class _JuzDot extends StatelessWidget {
  final int juz;
  final QuranController q;
  const _JuzDot(this.juz, this.q);

  @override
  Widget build(BuildContext context) {
    final z = context.z;
    final done = q.isJuzComplete(juz);
    final current = juz == q.currentJuz && !done;
    return Container(
      width: 40,
      height: 40,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: done ? z.primary : Colors.transparent,
        border: Border.all(
          color: done ? z.primary : (current ? AppColors.gold : z.border),
          width: current ? 2.4 : 1.5,
        ),
      ),
      child: done
          ? const Icon(Icons.check_rounded, color: Colors.white, size: 20)
          : Text(ar(juz),
              style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: current ? AppColors.gold : z.subtext)),
    );
  }
}

class _Bars extends StatelessWidget {
  final List<int> values;
  final int goal;
  final AppController app;
  const _Bars({required this.values, required this.goal, required this.app});

  @override
  Widget build(BuildContext context) {
    final z = context.z;
    final maxV = values.fold<int>(goal, (a, b) => b > a ? b : a);
    return SizedBox(
      height: 130,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < values.length; i++)
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text(values[i] == 0 ? '' : ar(values[i]),
                      style: TextStyle(
                          fontSize: 11,
                          color: z.subtext,
                          fontWeight: FontWeight.w700)),
                  const SizedBox(height: 3),
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 500),
                    curve: Curves.easeOut,
                    width: 20,
                    height: maxV == 0 ? 4 : (6 + 78 * values[i] / maxV),
                    decoration: BoxDecoration(
                      color: values[i] >= goal
                          ? AppColors.gold
                          : z.primary.withOpacity(0.75),
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _shortDays[
                        addDays(app.today, -(values.length - 1 - i)).weekday -
                            1],
                    style: TextStyle(fontSize: 11, color: z.subtext),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  final String label;
  final String value;
  const _MiniStat(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    final z = context.z;
    return Column(
      children: [
        Text(value,
            style: TextStyle(
                fontWeight: FontWeight.w900, color: z.text, fontSize: 15)),
        const SizedBox(height: 2),
        Text(label, style: TextStyle(fontSize: 11.5, color: z.subtext)),
      ],
    );
  }
}

class _Planner extends StatelessWidget {
  final QuranController q;
  final AppController app;
  const _Planner({required this.q, required this.app});

  @override
  Widget build(BuildContext context) {
    final z = context.z;
    final khatmas = q.plannerKhatmas.value;
    final days = q.plannerDays.value;
    final perDay = q.plannerPagesPerDay;
    final options = <int>{15, 30, 60};
    if (app.isRamadan) options.add(q.daysLeftInRamadan);
    final sorted = options.toList()..sort();

    return ZCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('كم ختمة تريد؟',
              style: TextStyle(fontWeight: FontWeight.w800, color: z.text)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              for (final k in [1, 2, 3])
                ChoiceChip(
                  label: Text(
                      k == 1 ? 'ختمة' : (k == 2 ? 'ختمتان' : '${ar(k)} ختمات')),
                  selected: khatmas == k,
                  onSelected: (_) => q.setPlanner(khatmas: k),
                ),
            ],
          ),
          const SizedBox(height: 14),
          Text('خلال كم يوماً؟',
              style: TextStyle(fontWeight: FontWeight.w800, color: z.text)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final d in sorted)
                ChoiceChip(
                  label: Text(app.isRamadan && d == q.daysLeftInRamadan
                      ? '${ar(d)} (بقية رمضان)'
                      : ar(d)),
                  selected: days == d,
                  onSelected: (_) => q.setPlanner(days: d),
                ),
              ActionChip(
                label: const Text('عدد آخر'),
                avatar: const Icon(Icons.edit_outlined, size: 16),
                onPressed: () async {
                  final v = await askNumber(
                      title: 'عدد الأيام', initial: days, min: 1, max: 365);
                  if (v != null) q.setPlanner(days: v);
                },
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.gold.withOpacity(0.14),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              children: [
                Text('وردك: ${ar(perDay)} صفحة يومياً',
                    style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        color: z.text)),
                const SizedBox(height: 4),
                Text(
                  perDay <= 5
                      ? 'أي صفحة واحدة تقريباً بعد كل صلاة'
                      : 'أي نحو ${ar((perDay / 5).ceil())} صفحات بعد كل صلاة',
                  style: TextStyle(color: z.subtext, fontSize: 13),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: q.applyPlannerAsGoal,
              icon: const Icon(Icons.flag_rounded),
              label: const Text('اعتمدها هدفاً يومياً'),
            ),
          ),
        ],
      ),
    );
  }
}
