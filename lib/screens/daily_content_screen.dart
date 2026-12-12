import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/app_controller.dart';
import '../core/theme.dart';
import '../data/daily_content.dart';
import '../widgets/common.dart';

/// المحتوى اليومي: آية، حديث صحيح، دعاء، تذكير، ورسالة تحفيزية، كلها بمراجعها.
class DailyContentScreen extends StatelessWidget {
  const DailyContentScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = Get.find<AppController>();
    final z = context.z;

    return Scaffold(
      appBar: AppBar(title: const Text('محتوى اليوم')),
      body: Obx(() {
        app.todayKey.value;
        final d = app.today;
        final shaban = app.hijri.value.month == 8;
        final verse = DailyContent.verseOf(d);
        final hadith = DailyContent.hadithOf(d, shaban: shaban);
        final dua = DailyContent.duaOf(d);

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 40),
          children: [
            _Block(
              title: 'آية اليوم',
              icon: Icons.auto_stories_rounded,
              child: Column(
                children: [
                  Text(verse.text,
                      textAlign: TextAlign.center, style: ZTheme.quranStyle(context, size: 23)),
                  const SizedBox(height: 10),
                  Text('﴿ ${verse.reference} ﴾',
                      style: const TextStyle(
                          color: AppColors.gold, fontWeight: FontWeight.w800)),
                ],
              ),
            ),
            _Block(
              title: 'حديث اليوم',
              icon: Icons.format_quote_rounded,
              child: Column(
                children: [
                  Text(hadith.text,
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 18, height: 1.9, fontWeight: FontWeight.w700, color: z.text)),
                  const SizedBox(height: 10),
                  Text(hadith.narrator, style: TextStyle(color: z.subtext, fontSize: 13)),
                  const SizedBox(height: 4),
                  Text(hadith.source,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          color: AppColors.gold, fontWeight: FontWeight.w800, fontSize: 13)),
                ],
              ),
            ),
            _Block(
              title: 'دعاء اليوم',
              icon: Icons.front_hand_outlined,
              child: Column(
                children: [
                  Text(dua.text,
                      textAlign: TextAlign.center, style: ZTheme.quranStyle(context, size: 21)),
                  const SizedBox(height: 10),
                  Text(dua.source,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          color: AppColors.gold, fontWeight: FontWeight.w800, fontSize: 13)),
                ],
              ),
            ),
            _Block(
              title: 'تذكير اليوم',
              icon: Icons.notifications_active_outlined,
              child: Text(DailyContent.reminderOf(d),
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 16, height: 1.8, fontWeight: FontWeight.w700, color: z.text)),
            ),
            _Block(
              title: 'رسالة اليوم',
              icon: Icons.favorite_border_rounded,
              child: Text(DailyContent.motivationOf(d),
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 16, height: 1.8, fontWeight: FontWeight.w700, color: z.text)),
            ),
            Padding(
              padding: const EdgeInsets.all(8),
              child: Text(
                'الآيات والأحاديث والأدعية مأخوذة من القرآن الكريم ومن الصحيحين والسنن مع ذكر مراجعها. التذكيرات والرسائل التحفيزية عبارات إرشادية وليست منسوبة للنبي ﷺ.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 11.5, height: 1.6, color: z.subtext),
              ),
            ),
          ],
        );
      }),
    );
  }
}

class _Block extends StatelessWidget {
  final String title;
  final IconData icon;
  final Widget child;
  const _Block({required this.title, required this.icon, required this.child});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: ZCard(
        padding: const EdgeInsets.all(18),
        child: Column(
          children: [
            Row(
              children: [
                Icon(icon, color: AppColors.gold, size: 20),
                const SizedBox(width: 8),
                Text(title,
                    style: TextStyle(
                        fontWeight: FontWeight.w900, fontSize: 15, color: context.z.primary)),
              ],
            ),
            const SizedBox(height: 12),
            child,
          ],
        ),
      ),
    );
  }
}
