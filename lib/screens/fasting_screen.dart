import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/app_controller.dart';
import '../core/hijri.dart';
import '../core/theme.dart';
import '../core/utils.dart';
import '../data/fasting_data.dart';
import '../widgets/common.dart';

/// أيام الصيام المستحبة في السنة: المناسبات القادمة + الفئات مع الأدلة.
class FastingScreen extends StatelessWidget {
  const FastingScreen({super.key});

  String _fmt(DateTime g) {
    final h = HijriService.fromGregorian(g);
    return '${ar(g.day)}/${ar(g.month)}/${ar(g.year)} م  •  ${ar(h.day)} ${HijriService.monthName(h.month)} ${ar(h.year)} هـ';
  }

  @override
  Widget build(BuildContext context) {
    final z = context.z;
    final today = Get.find<AppController>().today;
    final events = upcomingFasts(today);
    final good = fastingCategories.where((c) => !c.forbidden).toList();
    final bad = fastingCategories.where((c) => c.forbidden).toList();

    Widget head(String t) => Padding(
          padding: const EdgeInsets.fromLTRB(4, 16, 4, 8),
          child: Text(t,
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: z.text)),
        );

    Widget cat(FastingCategory c) => Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: ZCard(
            borderColor: c.forbidden ? Colors.redAccent.withOpacity(0.5) : null,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(c.title,
                    style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w900, color: z.text)),
                const SizedBox(height: 2),
                Text(c.when,
                    style: TextStyle(
                        fontSize: 12.5, fontWeight: FontWeight.w700, color: z.primary)),
                const SizedBox(height: 6),
                Text(c.detail, style: TextStyle(fontSize: 13.5, height: 1.7, color: z.text)),
                const SizedBox(height: 6),
                Text('المصدر: ${c.source}',
                    style: TextStyle(fontSize: 12, height: 1.5, color: z.subtext)),
              ],
            ),
          ),
        );

    return Scaffold(
      backgroundColor: z.bg,
      appBar: AppBar(title: const Text('أيام الصيام المستحبة')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          head('المناسبات القادمة'),
          for (final e in events)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: ZCard(
                borderColor: e.highlight ? AppColors.gold.withOpacity(0.8) : null,
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(e.title,
                              style: TextStyle(
                                  fontSize: 15, fontWeight: FontWeight.w800, color: z.text)),
                          Text(e.note, style: TextStyle(fontSize: 12.5, color: z.subtext)),
                          const SizedBox(height: 2),
                          Text(_fmt(e.date), style: TextStyle(fontSize: 12, color: z.subtext)),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      e.daysFrom(today) == 0
                          ? 'اليوم'
                          : e.daysFrom(today) == 1
                              ? 'غداً'
                              : 'بعد ${ar(e.daysFrom(today))} يوم',
                      style: TextStyle(
                          fontSize: 13, fontWeight: FontWeight.w800, color: z.primary),
                    ),
                  ],
                ),
              ),
            ),
          Text('التواريخ الهجرية محسوبة وقد تختلف يوماً بحسب رؤية الهلال في بلدك.',
              style: TextStyle(fontSize: 12, color: z.subtext)),
          head('أيام الصيام المستحبة وأدلتها'),
          for (final c in good) cat(c),
          head('أيام يُنهى عن صيامها'),
          for (final c in bad) cat(c),
        ],
      ),
    );
  }
}
