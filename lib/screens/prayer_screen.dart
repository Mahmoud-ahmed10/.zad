import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/prayer_controller.dart';
import '../core/prayer_calc.dart';
import '../core/theme.dart';
import '../core/utils.dart';
import '../data/cities.dart';
import '../widgets/common.dart';

String prayerTimeAr(DateTime t) => formatTimeAr('${two(t.hour)}:${two(t.minute)}');

String countdownAr(Duration d) {
  final h = d.inHours;
  final m = d.inMinutes % 60;
  if (h == 0) return '${ar(m)} دقيقة';
  return '${ar(h)} س ${ar(m)} د';
}

/// مواقيت الصلاة وإشعار لكل صلاة
class PrayerScreen extends StatelessWidget {
  const PrayerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = Get.find<PrayerController>();
    final z = context.z;

    return Scaffold(
      appBar: AppBar(title: const Text('مواقيت الصلاة')),
      body: Obx(() {
        c.version.value;
        final day = c.today;
        final (nk, nt) = c.next;
        final left = nt.difference(c.now.value);

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 40),
          children: [
            ZCard(
              gradient: const LinearGradient(
                colors: [AppColors.darkGreen, AppColors.emerald],
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
              ),
              borderColor: Colors.transparent,
              child: Column(
                children: [
                  Text('الصلاة القادمة: ${PrayerCalc.names[nk]}',
                      style: const TextStyle(
                          color: AppColors.goldSoft, fontSize: 14, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  Text(prayerTimeAr(nt),
                      style: const TextStyle(
                          color: Colors.white, fontSize: 34, fontWeight: FontWeight.w900)),
                  Text('بعد ${countdownAr(left)}  •  ${c.city.name}',
                      style: const TextStyle(color: Colors.white70, fontSize: 13)),
                ],
              ),
            ),
            const SectionTitle('مواقيت اليوم', icon: Icons.access_time_rounded),
            ZCard(
              child: Column(
                children: [
                  for (final k in PrayerCalc.keys)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(PrayerCalc.names[k]!,
                                style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: k == nk ? FontWeight.w900 : FontWeight.w600,
                                    color: k == nk ? z.primary : z.text)),
                          ),
                          Text(prayerTimeAr(day.times[k]!),
                              style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: k == nk ? z.primary : z.text)),
                          const SizedBox(width: 6),
                          if (k == 'sunrise')
                            const SizedBox(width: 48)
                          else
                            Switch(
                              value: c.notifOn[k] == true,
                              onChanged: (v) => c.setNotif(k, v),
                            ),
                        ],
                      ),
                    ),
                  Text('المفتاح بجانب كل صلاة لتشغيل إشعار الأذان في موعدها.',
                      style: TextStyle(fontSize: 12, color: z.subtext)),
                ],
              ),
            ),
            const SectionTitle('الإعدادات', icon: Icons.tune_rounded),
            ZCard(
              child: Column(
                children: [
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(Icons.location_city_rounded, color: z.primary),
                    title: const Text('المدينة'),
                    subtitle: Text('${c.city.name} — ${c.city.country}'),
                    trailing: const Icon(Icons.chevron_left_rounded),
                    onTap: () => _pickCity(context, c),
                  ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(Icons.calculate_rounded, color: z.primary),
                    title: const Text('طريقة الحساب'),
                    subtitle: Text(c.method.name),
                    trailing: const Icon(Icons.chevron_left_rounded),
                    onTap: () => _pickMethod(context, c),
                  ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(Icons.more_time_rounded, color: z.primary),
                    title: const Text('ضبط دقائق الاحتياط'),
                    subtitle: const Text('قدّم أو أخّر كل صلاة لتطابق مسجدك'),
                    trailing: const Icon(Icons.chevron_left_rounded),
                    onTap: () => _offsets(context, c),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'تُحسب المواقيت فلكياً على جهازك بلا إنترنت وبتوقيت الجهاز. قد تختلف دقيقة أو دقيقتين عن التقويم الرسمي لمدينتك، فاضبط الدقائق عند الحاجة.',
              style: TextStyle(fontSize: 12, height: 1.6, color: z.subtext),
            ),
          ],
        );
      }),
    );
  }

  void _pickCity(BuildContext context, PrayerController c) {
    showZSheet(context, (ctx) {
      return SizedBox(
        height: MediaQuery.of(ctx).size.height * 0.6,
        child: ListView(
          children: [
            for (final city in Cities.all)
              ListTile(
                title: Text(city.name),
                subtitle: Text(city.country),
                trailing: city.id == c.cityId.value
                    ? const Icon(Icons.check_circle_rounded, color: AppColors.gold)
                    : null,
                onTap: () {
                  c.setCity(city);
                  Navigator.of(ctx).pop();
                },
              ),
          ],
        ),
      );
    });
  }

  void _pickMethod(BuildContext context, PrayerController c) {
    showZSheet(context, (ctx) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final m in PrayerMethod.all)
            ListTile(
              title: Text(m.name),
              trailing: m.key == c.methodKey.value
                  ? const Icon(Icons.check_circle_rounded, color: AppColors.gold)
                  : null,
              onTap: () {
                c.setMethod(m.key);
                Navigator.of(ctx).pop();
              },
            ),
        ],
      );
    });
  }

  void _offsets(BuildContext context, PrayerController c) {
    showZSheet(context, (ctx) {
      return Obx(() => Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final k in PrayerCalc.keys)
                Row(
                  children: [
                    Expanded(child: Text(PrayerCalc.names[k]!, style: const TextStyle(fontSize: 16))),
                    IconButton(
                        onPressed: () => c.setOffset(k, (c.offsets[k] ?? 0) - 1),
                        icon: const Icon(Icons.remove_circle_outline)),
                    SizedBox(
                        width: 56,
                        child: Text('${(c.offsets[k] ?? 0) > 0 ? '+' : ''}${ar(c.offsets[k] ?? 0)} د',
                            textAlign: TextAlign.center)),
                    IconButton(
                        onPressed: () => c.setOffset(k, (c.offsets[k] ?? 0) + 1),
                        icon: const Icon(Icons.add_circle_outline)),
                  ],
                ),
            ],
          ));
    });
  }
}
