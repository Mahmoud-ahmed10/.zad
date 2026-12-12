import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/activity_controller.dart';
import '../controllers/app_controller.dart';
import '../controllers/challenge_controller.dart';
import '../controllers/charity_controller.dart';
import '../controllers/quran_controller.dart';
import '../controllers/reminder_controller.dart';
import '../core/theme.dart';
import '../core/ui_helpers.dart';
import '../core/utils.dart';
import '../data/daily_content.dart';
import '../widgets/challenge_card.dart';
import '../widgets/common.dart';
import 'quran_screen.dart';

/// ركن رمضان: أهداف اليوم، ختمة القرآن، دعاء اليوم، الصدقة، العشر الأواخر وليلة القدر.
class RamadanScreen extends StatelessWidget {
  const RamadanScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = Get.find<AppController>();
    final act = Get.find<ActivityController>();
    final q = Get.find<QuranController>();
    final charity = Get.find<CharityController>();
    final rem = Get.find<ReminderController>();
    final ch = Get.find<ChallengeController>();
    final z = context.z;

    return Scaffold(
      appBar: AppBar(title: const Text('ركن رمضان')),
      body: Obx(() {
        app.todayKey.value;
        act.version.value;
        final day = app.ramadanDay;
        final inRamadan = app.isRamadan;
        final dua = DailyContent.duaOf(app.today);
        final entries = charity.entries;
        final ramadanChallenges = ch.forStage('ramadan');
        final lastTen = app.isLastTen;

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 40),
          children: [
            // رأس رمضان
            ZCard(
              gradient: const LinearGradient(
                colors: [AppColors.deepNight, AppColors.emerald],
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
              ),
              borderColor: Colors.transparent,
              child: Row(
                children: [
                  SizedBox(
                      width: 64, height: 64, child: CustomPaint(painter: const CrescentPainter())),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(inRamadan ? 'اليوم ${ar(day)} من رمضان' : 'رمضان على الأبواب',
                            style: const TextStyle(
                                color: Colors.white, fontSize: 20, fontWeight: FontWeight.w900)),
                        const SizedBox(height: 4),
                        Text(
                          inRamadan
                              ? 'تبقّى ${daysLabel((30 - day).clamp(0, 30))} على نهاية الشهر'
                              : app.countdownText,
                          style: const TextStyle(color: AppColors.goldSoft, fontSize: 13.5),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // أهداف اليوم
            SectionTitle(
              'أهداف اليوم في رمضان',
              icon: Icons.flag_rounded,
              actionLabel: act.todayHasProgress ? 'تصفير اليوم' : null,
              onAction: () async {
                final ok = await confirmDialog(
                  'تصفير عبادات اليوم',
                  'هل تريد تصفير جميع عدّادات اليوم؟',
                  okLabel: 'تصفير',
                );
                if (ok) act.resetToday();
              },
            ),
            ZCard(
              child: Row(
                children: [
                  ProgressRing(
                    value: act.percentToday,
                    size: 84,
                    stroke: 9,
                    child: Text('${ar((act.percentToday * 100).round())}٪',
                        style: TextStyle(fontWeight: FontWeight.w900, color: z.text)),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('أنجزت ${ar(act.completedToday)} من ${ar(act.totalToday)} عبادة',
                            style: TextStyle(fontWeight: FontWeight.w800, color: z.text)),
                        const SizedBox(height: 4),
                        Text('الصيام والتراويح تظهران في قائمة عبادات اليوم طوال رمضان.',
                            style: TextStyle(fontSize: 12.5, color: z.subtext, height: 1.5)),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // ختمة القرآن
            const SectionTitle('ختمة القرآن', icon: Icons.menu_book_rounded),
            ZCard(
              onTap: () => Get.to(() => const QuranScreen()),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                            'الجزء ${ar(q.currentJuz)} — صفحة ${ar(q.currentPage.value)} من ٦٠٤',
                            style: TextStyle(fontWeight: FontWeight.w800, color: z.text)),
                      ),
                      Icon(Icons.chevron_left_rounded, color: z.subtext),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ZProgressBar(q.khatmaProgress, height: 10, color: AppColors.gold),
                  const SizedBox(height: 10),
                  Text(
                    inRamadan
                        ? 'لإتمام ختمة قبل نهاية الشهر تحتاج ${ar((q.remainingPages / q.daysLeftInRamadan).ceil())} صفحة يومياً.'
                        : 'افتح مخطط الختمة لتحدّد وردك استعداداً لرمضان.',
                    style: TextStyle(fontSize: 12.5, color: z.subtext, height: 1.5),
                  ),
                ],
              ),
            ),

            // دعاء اليوم
            const SectionTitle('دعاء اليوم', icon: Icons.front_hand_outlined),
            ZCard(
              child: Column(
                children: [
                  Text(dua.text,
                      textAlign: TextAlign.center, style: ZTheme.quranStyle(context, size: 21)),
                  const SizedBox(height: 8),
                  Text(dua.source,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          color: AppColors.gold, fontWeight: FontWeight.w800, fontSize: 12.5)),
                ],
              ),
            ),

            // العشر الأواخر
            SectionTitle(lastTen ? 'العشر الأواخر — نحن فيها الآن' : 'العشر الأواخر وليلة القدر',
                icon: Icons.star_rounded),
            ZCard(
              borderColor: lastTen ? AppColors.gold : null,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'قال النبي ﷺ: «تَحَرَّوْا لَيْلَةَ الْقَدْرِ فِي الْوِتْرِ مِنَ الْعَشْرِ الْأَوَاخِرِ مِنْ رَمَضَانَ»',
                    style: TextStyle(fontWeight: FontWeight.w700, height: 1.8, color: z.text),
                  ),
                  const SizedBox(height: 4),
                  const Text('رواه البخاري (٢٠١٧)',
                      style: TextStyle(
                          color: AppColors.gold, fontWeight: FontWeight.w800, fontSize: 12.5)),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final n in [21, 23, 25, 27, 29])
                        _NightDot(night: n, today: day, active: inRamadan),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text('الأرقام هي الليالي الوترية، وتبدأ كل ليلة بعد مغرب اليوم السابق.',
                      style: TextStyle(fontSize: 12, color: z.subtext, height: 1.5)),
                  const SizedBox(height: 6),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('تذكير ليالي ليلة القدر'),
                    subtitle: Text('تنبيه مسائي في الليالي الوترية (${formatTimeAr(rem.timeOf('qadr'))})'),
                    value: rem.isOn('qadr'),
                    onChanged: (v) => rem.setEnabled('qadr', v),
                  ),
                  Text(
                    'دعاء ليلة القدر: «اللَّهُمَّ إِنَّكَ عَفُوٌّ تُحِبُّ الْعَفْوَ فَاعْفُ عَنِّي» (رواه الترمذي ٣٥١٣)',
                    style: TextStyle(fontSize: 13, height: 1.7, color: z.text),
                  ),
                ],
              ),
            ),

            // تحديات رمضان
            const SectionTitle('تحديات رمضان', icon: Icons.emoji_events_outlined),
            for (final c in ramadanChallenges) ChallengeCard(c),

            // تتبّع الصدقة
            SectionTitle('تتبّع الصدقة', icon: Icons.volunteer_activism_outlined,
                actionLabel: 'تسجيل صدقة', onAction: () => _addCharity(context, charity)),
            ZCard(
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _Num('أيام الصدقة', ar(entries.map((e) => e.date).toSet().length)),
                      _Num('عدد المرات', ar(entries.length)),
                      _Num('المجموع', ar(charity.total.toStringAsFixed(charity.total % 1 == 0 ? 0 : 2))),
                    ],
                  ),
                  if (entries.isNotEmpty) const Divider(height: 24),
                  for (var i = 0; i < entries.length && i < 8; i++)
                    ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.favorite_rounded, color: AppColors.gold, size: 20),
                      title: Text(
                          '${ar(entries[i].amount.toStringAsFixed(entries[i].amount % 1 == 0 ? 0 : 2))}'
                          '${entries[i].note.isEmpty ? '' : ' — ${entries[i].note}'}',
                          style: TextStyle(fontWeight: FontWeight.w700, color: z.text)),
                      subtitle: Text(ar(entries[i].date),
                          style: TextStyle(fontSize: 11.5, color: z.subtext)),
                      trailing: IconButton(
                        icon: Icon(Icons.close_rounded, size: 18, color: z.subtext),
                        onPressed: () => charity.remove(i),
                      ),
                    ),
                  if (entries.isEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Text('سجّلها لنفسك فقط، فالصدقة بينك وبين ربك.',
                          style: TextStyle(color: z.subtext, fontSize: 12.5)),
                    ),
                ],
              ),
            ),
          ],
        );
      }),
    );
  }

  void _addCharity(BuildContext context, CharityController charity) {
    final amountCtrl = TextEditingController();
    final noteCtrl = TextEditingController();
    showZSheet(context, (ctx) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('تسجيل صدقة',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: ctx.z.text)),
          const SizedBox(height: 14),
          TextField(
              controller: amountCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: zInput('المبلغ أو القيمة (اختياري)')),
          const SizedBox(height: 10),
          TextField(controller: noteCtrl, decoration: zInput('ملاحظة (اختياري)')),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: () {
              final a = double.tryParse(normalizeDigits(amountCtrl.text.trim())) ?? 0;
              charity.add(a, noteCtrl.text);
              Navigator.of(ctx).pop();
              toast('تقبّل الله منك', 'سُجّلت صدقتك ضمن عبادات اليوم.');
            },
            child: const Text('حفظ'),
          ),
        ],
      );
    });
  }
}

class _NightDot extends StatelessWidget {
  final int night;
  final int today;
  final bool active;
  const _NightDot({required this.night, required this.today, required this.active});

  @override
  Widget build(BuildContext context) {
    final z = context.z;
    // الليلة n تبدأ مساء اليوم n-1
    final isNow = active && today == night - 1;
    final passed = active && today >= night;
    return Container(
      width: 56,
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: isNow ? AppColors.gold : (passed ? z.primary.withOpacity(0.15) : z.cardAlt),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: isNow ? AppColors.gold : z.border),
      ),
      child: Column(
        children: [
          Text(ar(night),
              style: TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 17,
                  color: isNow ? AppColors.darkGreen : z.text)),
          Text(isNow ? 'الليلة' : 'ليلة',
              style: TextStyle(fontSize: 10.5, color: isNow ? AppColors.darkGreen : z.subtext)),
        ],
      ),
    );
  }
}

class _Num extends StatelessWidget {
  final String label;
  final String value;
  const _Num(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    final z = context.z;
    return Column(
      children: [
        Text(value, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: z.text)),
        Text(label, style: TextStyle(fontSize: 11.5, color: z.subtext)),
      ],
    );
  }
}
