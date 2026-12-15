import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/achievement_controller.dart';
import '../controllers/activity_controller.dart';
import '../controllers/app_controller.dart';
import '../core/theme.dart';
import '../core/ui_helpers.dart';
import '../core/utils.dart';
import '../data/daily_content.dart';
import '../models/activity_def.dart';
import '../widgets/activity_card.dart';
import '../widgets/common.dart';
import 'customize_activities_screen.dart';
import 'daily_content_screen.dart';
import 'eid_screen.dart';
import 'mushaf_screen.dart';
import 'prayer_screen.dart';
import 'friends_screen.dart';
import '../controllers/reminder_controller.dart';
import 'duas_screen.dart';
import 'fasting_screen.dart';
import 'groups_screen.dart';
import '../controllers/friends_controller.dart';
import '../controllers/prayer_controller.dart';
import '../core/prayer_calc.dart';
import 'ramadan_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = Get.find<AppController>();
    final act = Get.find<ActivityController>();
    final z = context.z;

    return ListView(
      padding: EdgeInsets.zero,
      children: [
        // ───── الترويسة ─────
        _Header(app: app),

        Padding(
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 110),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Obx(() {
                if (app.isEid) {
                  return _SpecialBanner(
                    icon: Icons.celebration_rounded,
                    title: 'عيدكم مبارك',
                    subtitle: 'اطّلع على حصاد رحلتك وتهنئة العيد',
                    onTap: () => Get.to(() => const EidScreen()),
                  );
                }
                if (app.isRamadan) {
                  return _SpecialBanner(
                    icon: Icons.nightlight_round,
                    title: app.isLastTen ? 'العشر الأواخر من رمضان' : 'ركن رمضان',
                    subtitle: app.isLastTen
                        ? 'اجتهد في الليالي الوترية وتحرَّ ليلة القدر'
                        : 'ختمتك، صدقتك، وأهدافك اليومية في مكان واحد',
                    onTap: () => Get.to(() => const RamadanScreen()),
                  );
                }
                return const SizedBox.shrink();
              }),

              // ───── الرسالة اليومية ─────
              Obx(() {
                app.todayKey.value;
                return _DailyMessage(text: DailyContent.motivationOf(app.today));
              }),
              const SizedBox(height: 14),

              // ───── تقدّم اليوم ─────
              // ───── تنبيه: الإشعارات متوقفة ─────
              Obx(() {
                final rem = Get.find<ReminderController>();
                if (rem.notifAllowed.value && rem.exactAllowed.value) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: ZCard(
                    borderColor: AppColors.gold,
                    child: Row(
                      children: [
                        const Icon(Icons.notifications_off_rounded, color: AppColors.gold, size: 28),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            rem.notifAllowed.value
                                ? 'التوقيت الدقيق غير مفعّل، قد تتأخر التنبيهات.'
                                : 'الإشعارات متوقفة، لن تصلك تذكيرات العبادات ولا الصلاة.',
                            style: TextStyle(fontSize: 13, height: 1.5, color: z.text),
                          ),
                        ),
                        TextButton(
                          onPressed: () async {
                            await rem.requestPermission();
                            await rem.refreshStatus();
                            await rem.reschedule();
                          },
                          child: const Text('تفعيل'),
                        ),
                      ],
                    ),
                  ),
                );
              }),
              // ───── الصلاة القادمة ─────
              Obx(() {
                final pc = Get.find<PrayerController>();
                pc.version.value;
                final (nk, nt) = pc.next;
                final left = nt.difference(pc.now.value);
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: ZCard(
                    onTap: () => Get.to(() => const PrayerScreen()),
                    child: Row(
                      children: [
                        const Icon(Icons.access_time_filled_rounded, color: AppColors.gold, size: 32),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('الصلاة القادمة: ${PrayerCalc.names[nk]} ${prayerTimeAr(nt)}',
                                  style: TextStyle(
                                      fontSize: 15.5, fontWeight: FontWeight.w900, color: z.text)),
                              Text('بعد ${countdownAr(left)} • ${pc.city.name}',
                                  style: TextStyle(fontSize: 12.5, color: z.subtext)),
                            ],
                          ),
                        ),
                        Icon(Icons.chevron_left_rounded, color: z.subtext),
                      ],
                    ),
                  ),
                );
              }),
              _ProgressCard(act: act),
              const SizedBox(height: 10),
              _CloseDayCard(act: act),

              ZCard(
                onTap: () => Get.to(() => const MushafScreen()),
                child: Row(
                  children: [
                    const IconBubble('quran'),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('المصحف الشريف',
                              style: TextStyle(
                                  fontSize: 16, fontWeight: FontWeight.w900, color: z.text)),
                          Text('اقرأ القرآن من التطبيق، وتابع من حيث وقفت',
                              style: TextStyle(fontSize: 12.5, color: z.subtext)),
                        ],
                      ),
                    ),
                    Icon(Icons.chevron_left_rounded, color: z.subtext),
                  ],
                ),
              ),
              const SizedBox(height: 4),
              // ───── الأدعية ─────
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: ZCard(
                  onTap: () => Get.to(() => const DuasScreen()),
                  child: Row(
                    children: [
                      const Icon(Icons.front_hand_rounded, color: AppColors.gold, size: 32),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('الأدعية',
                                style: TextStyle(
                                    fontSize: 15.5, fontWeight: FontWeight.w900, color: z.text)),
                            Text('أدعية عامة وأدعية المواقف مع المصدر',
                                style: TextStyle(fontSize: 12.5, color: z.subtext)),
                          ],
                        ),
                      ),
                      Icon(Icons.chevron_left_rounded, color: z.subtext),
                    ],
                  ),
                ),
              ),
              // ───── صحبة الخير ─────
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: ZCard(
                  onTap: () => Get.to(() => const GroupsScreen()),
                  child: Row(
                    children: [
                      const Icon(Icons.diversity_3_rounded, color: AppColors.gold, size: 32),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('صحبة الخير',
                                style: TextStyle(
                                    fontSize: 15.5, fontWeight: FontWeight.w900, color: z.text)),
                            Text('مجموعات خاصة بتحديات عبادة مشتركة',
                                style: TextStyle(fontSize: 12.5, color: z.subtext)),
                          ],
                        ),
                      ),
                      Icon(Icons.chevron_left_rounded, color: z.subtext),
                    ],
                  ),
                ),
              ),
              // ───── أيام الصيام ─────
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: ZCard(
                  onTap: () => Get.to(() => const FastingScreen()),
                  child: Row(
                    children: [
                      const Icon(Icons.wb_twilight_rounded, color: AppColors.gold, size: 32),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('أيام الصيام المستحبة',
                                style: TextStyle(
                                    fontSize: 15.5, fontWeight: FontWeight.w900, color: z.text)),
                            Text('المناسبات القادمة وأيام الصيام طوال السنة بأدلتها',
                                style: TextStyle(fontSize: 12.5, color: z.subtext)),
                          ],
                        ),
                      ),
                      Icon(Icons.chevron_left_rounded, color: z.subtext),
                    ],
                  ),
                ),
              ),
              // ───── رفقاء الرحلة ─────
              Obx(() {
                final fc = Get.find<FriendsController>();
                final n = fc.requests.length;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: ZCard(
                    onTap: () => Get.to(() => const FriendsScreen()),
                    child: Row(
                      children: [
                        const Icon(Icons.groups_rounded, color: AppColors.gold, size: 32),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('رفقاء الرحلة',
                                  style: TextStyle(
                                      fontSize: 15.5, fontWeight: FontWeight.w900, color: z.text)),
                              Text(
                                  n > 0
                                      ? 'لديك ${ar(n)} ${n == 1 ? 'طلب صداقة' : 'طلبات صداقة'}'
                                      : (fc.friends.isEmpty
                                          ? 'شارك تقدّمك مع صديق وشجّعوا بعضكم'
                                          : '${ar(fc.friends.length)} من رفقائك'),
                                  style: TextStyle(fontSize: 12.5, color: z.subtext)),
                            ],
                          ),
                        ),
                        Icon(Icons.chevron_left_rounded, color: z.subtext),
                      ],
                    ),
                  ),
                );
              }),
              // ───── عبادات اليوم ─────
              SectionTitle(
                'عبادات اليوم',
                icon: Icons.checklist_rounded,
                actionLabel: 'تخصيص',
                onAction: () => Get.to(() => const CustomizeActivitiesScreen()),
              ),
              Obx(() {
                final list = act.todayDefs;
                if (list.isEmpty) {
                  return ZCard(
                    child: Center(
                      child: Text('لا توجد عبادات مفعّلة. فعّل ما يناسبك من «تخصيص».',
                          style: TextStyle(color: z.subtext)),
                    ),
                  );
                }
                return Column(children: [for (final d in list) ActivityCard(d)]);
              }),

              // ───── محتوى اليوم ─────
              SectionTitle(
                'آية اليوم',
                icon: Icons.auto_stories_rounded,
                actionLabel: 'محتوى اليوم',
                onAction: () => Get.to(() => const DailyContentScreen()),
              ),
              Obx(() {
                app.todayKey.value;
                return _VersePreview(verse: DailyContent.verseOf(app.today));
              }),
            ],
          ),
        ),
      ],
    );
  }
}

// ═════════════════════ الترويسة ═════════════════════
class _Header extends StatelessWidget {
  final AppController app;
  const _Header({required this.app});

  @override
  Widget build(BuildContext context) {
    return Obx(() => _content(context));
  }

  Widget _content(BuildContext context) {
    final name = app.userName.value.isEmpty ? 'ضيف الرحمن' : app.userName.value;
    final ramadan = app.isRamadan;
    app.hijriVersion.value;
    app.todayKey.value;

    return GradientHeader(
      ramadan: ramadan,
      padding: EdgeInsets.fromLTRB(20, MediaQuery.of(context).padding.top + 14, 20, 74),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(app.greeting,
                        style: const TextStyle(color: AppColors.goldSoft, fontSize: 14)),
                    const SizedBox(height: 2),
                    Text(name,
                        style: const TextStyle(
                            color: Colors.white, fontSize: 24, fontWeight: FontWeight.w900)),
                  ],
                ),
              ),
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withOpacity(0.12),
                  border: Border.all(color: AppColors.gold, width: 1.6),
                ),
                child: Icon(iconOf(app.avatar.value), color: AppColors.gold),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              _GlassChip(Icons.calendar_month_rounded,
                  '${app.weekdayName}، ${app.hijriString}'),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _GlassChip(Icons.brightness_3_rounded, app.phaseTitle),
            ],
          ),
          const SizedBox(height: 16),
          // بطاقة العدّ التنازلي
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.10),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.white.withOpacity(0.18)),
            ),
            child: Row(
              children: [
                SizedBox(
                  width: 54,
                  height: 54,
                  child: CustomPaint(painter: const CrescentPainter()),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        ramadan
                            ? 'رمضان كريم'
                            : (app.isEid ? 'عيد مبارك' : 'العدّ التنازلي إلى رمضان'),
                        style: const TextStyle(color: AppColors.goldSoft, fontSize: 12.5),
                      ),
                      const SizedBox(height: 2),
                      Text(app.countdownText,
                          style: const TextStyle(
                              color: Colors.white, fontSize: 17, fontWeight: FontWeight.w800)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _GlassChip extends StatelessWidget {
  final IconData icon;
  final String text;
  const _GlassChip(this.icon, this.text);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.12),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: AppColors.gold),
          const SizedBox(width: 6),
          Text(text,
              style: const TextStyle(
                  color: Colors.white, fontSize: 13, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}

// ═════════════════════ لافتة خاصة (رمضان / العيد) ═════════════════════
class _SpecialBanner extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  const _SpecialBanner(
      {required this.icon, required this.title, required this.subtitle, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: ZCard(
        onTap: onTap,
        gradient: const LinearGradient(
          colors: [AppColors.gold, Color(0xFFDDB964)],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        borderColor: Colors.transparent,
        child: Row(
          children: [
            Icon(icon, color: AppColors.darkGreen, size: 34),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: const TextStyle(
                          fontSize: 17, fontWeight: FontWeight.w900, color: AppColors.darkGreen)),
                  const SizedBox(height: 2),
                  Text(subtitle,
                      style: const TextStyle(fontSize: 12.5, color: AppColors.darkGreen)),
                ],
              ),
            ),
            const Icon(Icons.chevron_left_rounded, color: AppColors.darkGreen),
          ],
        ),
      ),
    );
  }
}

// ═════════════════════ الرسالة اليومية ═════════════════════
class _DailyMessage extends StatelessWidget {
  final String text;
  const _DailyMessage({required this.text});

  @override
  Widget build(BuildContext context) {
    final z = context.z;
    return ZCard(
      borderColor: AppColors.gold.withOpacity(0.55),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.format_quote_rounded, color: AppColors.gold, size: 32),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('رسالة اليوم',
                    style: TextStyle(
                        fontSize: 12, fontWeight: FontWeight.w700, color: z.subtext)),
                const SizedBox(height: 6),
                Text(text,
                    style: TextStyle(
                        fontSize: 16, height: 1.7, fontWeight: FontWeight.w800, color: z.text)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ═════════════════════ بطاقة التقدّم ═════════════════════
class _ProgressCard extends StatelessWidget {
  final ActivityController act;
  const _ProgressCard({required this.act});

  @override
  Widget build(BuildContext context) {
    return Obx(() => _content(context));
  }

  Widget _content(BuildContext context) {
    final z = context.z;
    final ach = Get.find<AchievementController>();
    final pct = act.percentToday;
    final done = act.completedToday;
    final rem = act.remainingToday;
    final streak = ach.streak.value;

    String msg;
    if (act.totalToday == 0) {
      msg = 'فعّل بعض العبادات لتبدأ رحلتك.';
    } else if (done == 0) {
      msg = 'ابدأ بخطوة صغيرة، فالبدايات الهادئة تصنع الثبات.';
    } else if (pct < 0.5) {
      msg = 'بداية طيبة، واصل بإذن الله.';
    } else if (pct < 1) {
      msg = 'اقتربت كثيراً، بارك الله في جهدك.';
    } else {
      msg = 'ما شاء الله، أتممت عبادات يومك. تقبّل الله منك.';
    }

    return ZCard(
      child: Row(
        children: [
          ProgressRing(
            value: pct,
            size: 118,
            stroke: 11,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('${ar((pct * 100).round())}٪',
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: z.text)),
                Text('اليوم', style: TextStyle(fontSize: 12, color: z.subtext)),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(child: _Count('منجزة', ar(done), z.primary)),
                    Expanded(child: _Count('متبقية', ar(rem), AppColors.gold)),
                  ],
                ),
                const SizedBox(height: 10),
                Text(msg, style: TextStyle(fontSize: 12.5, height: 1.5, color: z.subtext)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    ZChip('${ar(streak)} ${streak == 1 ? 'يوم' : 'أيام'} متتالية',
                        icon: Icons.local_fire_department_rounded),
                    if (act.todayHasProgress)
                      ActionChip(
                        avatar: Icon(Icons.restart_alt_rounded, size: 16, color: z.subtext),
                        label: Text('تصفير اليوم',
                            style: TextStyle(
                                fontSize: 12, fontWeight: FontWeight.w700, color: z.subtext)),
                        visualDensity: VisualDensity.compact,
                        backgroundColor: z.cardAlt,
                        side: BorderSide(color: z.border),
                        onPressed: () async {
                          final ok = await confirmDialog(
                            'تصفير عبادات اليوم',
                            'هل تريد تصفير جميع عدّادات اليوم؟',
                            okLabel: 'تصفير',
                          );
                          if (ok) act.resetToday();
                        },
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Count extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  const _Count(this.label, this.value, this.color);

  @override
  Widget build(BuildContext context) {
    final z = context.z;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(value, style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: color)),
        Text(label, style: TextStyle(fontSize: 12, color: z.subtext)),
      ],
    );
  }
}

// ═════════════════════ معاينة الآية ═════════════════════
class _VersePreview extends StatelessWidget {
  final VerseItem verse;
  const _VersePreview({required this.verse});

  @override
  Widget build(BuildContext context) {
    final z = context.z;
    return ZCard(
      onTap: () => Get.to(() => const DailyContentScreen()),
      child: Column(
        children: [
          Text(verse.text,
              textAlign: TextAlign.center, style: ZTheme.quranStyle(context, size: 21)),
          const SizedBox(height: 8),
          Text('﴿ ${verse.reference} ﴾',
              style: TextStyle(color: AppColors.gold, fontWeight: FontWeight.w800, fontSize: 13)),
          const SizedBox(height: 2),
          Text('اضغط لقراءة حديث اليوم ودعائه',
              style: TextStyle(color: z.subtext, fontSize: 12)),
        ],
      ),
    );
  }
}


// ═════════════════════ إنهاء اليوم ═════════════════════
class _CloseDayCard extends StatelessWidget {
  final ActivityController act;
  const _CloseDayCard({required this.act});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final z = context.z;
      final closed = act.isClosedToday;
      final can = act.canCloseToday;
      final streak = act.closedStreak;

      if (closed) {
        return ZCard(
          child: Row(
            children: [
              const Icon(Icons.verified_rounded, color: AppColors.gold, size: 30),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('أنهيت يومك — ${ar(streak)} ${streak == 1 ? 'يوم' : 'أيام'} متتالية',
                        style: TextStyle(
                            fontSize: 15, fontWeight: FontWeight.w900, color: z.text)),
                    Text('تقبّل الله منك. عبادات اليوم عادت للصفر إن أردت المزيد.',
                        style: TextStyle(fontSize: 12.5, color: z.subtext)),
                  ],
                ),
              ),
              TextButton(
                onPressed: () async {
                  final ok = await confirmDialog(
                    'التراجع عن إنهاء اليوم',
                    'ستعود عبادات اليوم كما كانت قبل الإنهاء، وتُسحب أيام السلسلة التي أُضيفت له.',
                    okLabel: 'تراجع',
                  );
                  if (ok) act.undoCloseToday();
                },
                child: const Text('تراجع'),
              ),
            ],
          ),
        );
      }

      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ElevatedButton.icon(
            onPressed: can
                ? () async {
                    final ok = await confirmDialog(
                      'أنهيت اليوم',
                      'ستُسجَّل هذا اليوم في سلسلة أيامك المتتالية، وتبدأ عبادات اليوم من الصفر. وسيُضاف ورد القرآن غير المضاف إلى ختمتك.',
                      okLabel: 'نعم، أنهيت',
                    );
                    if (ok) {
                      act.closeToday();
                      toast('تقبّل الله', 'سُجّل يومك — ${ar(act.closedStreak)} متتالية.');
                    }
                  }
                : null,
            icon: const Icon(Icons.flag_rounded),
            label: const Text('أنهيت اليوم'),
          ),
          if (!can)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                'يُفعَّل الزر عند إتمام كل عبادات اليوم (${ar(act.completedToday)} من ${ar(act.totalToday)}). ${streak > 0 ? 'سلسلتك الحالية: ${ar(streak)}.' : ''}',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: z.subtext),
              ),
            ),
        ],
      );
    });
  }
}
