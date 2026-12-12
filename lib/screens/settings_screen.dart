import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/achievement_controller.dart';
import '../controllers/activity_controller.dart';
import '../controllers/app_controller.dart';
import '../controllers/challenge_controller.dart';
import '../controllers/charity_controller.dart';
import '../controllers/quran_controller.dart';
import '../controllers/reminder_controller.dart';
import '../controllers/tasbeeh_controller.dart';
import '../core/theme.dart';
import '../core/ui_helpers.dart';
import '../core/utils.dart';
import '../services/storage_service.dart';
import '../widgets/common.dart';
import 'customize_activities_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = Get.find<AppController>();
    final rem = Get.find<ReminderController>();
    final act = Get.find<ActivityController>();
    final z = context.z;

    return Scaffold(
      appBar: AppBar(title: const Text('الإعدادات')),
      body: Obx(() {
        rem.enabled.length;
        rem.times.length;
        final mode = app.themeMode.value;

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 40),
          children: [
            // المظهر
            const SectionTitle('المظهر', icon: Icons.palette_outlined),
            ZCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SegmentedButton<ThemeMode>(
                    segments: const [
                      ButtonSegment(
                          value: ThemeMode.light,
                          icon: Icon(Icons.light_mode_outlined),
                          label: Text('فاتح')),
                      ButtonSegment(
                          value: ThemeMode.dark,
                          icon: Icon(Icons.dark_mode_outlined),
                          label: Text('داكن')),
                      ButtonSegment(
                          value: ThemeMode.system,
                          icon: Icon(Icons.phone_android_rounded),
                          label: Text('النظام')),
                    ],
                    selected: {mode},
                    onSelectionChanged: (s) => app.setThemeMode(s.first),
                  ),
                  const SizedBox(height: 12),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(Icons.language_rounded, color: z.primary),
                    title: const Text('اللغة'),
                    subtitle: const Text('العربية (الاتجاه من اليمين إلى اليسار)'),
                  ),
                ],
              ),
            ),

            // التذكيرات
            const SectionTitle('التذكيرات', icon: Icons.notifications_active_outlined),
            ZCard(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              child: Column(
                children: [
                  for (final d in ReminderController.defs)
                    ListTile(
                      leading: IconBubble(d.icon, size: 38),
                      title: Text(d.title, style: const TextStyle(fontWeight: FontWeight.w800)),
                      subtitle: d.key == 'qadr'
                          ? Text('الليالي الوترية من العشر الأواخر — ${formatTimeAr(rem.timeOf(d.key))}')
                          : Text(formatTimeAr(rem.timeOf(d.key))),
                      onTap: () => _pickTime(context, rem, d.key),
                      trailing: Switch(
                        value: rem.isOn(d.key),
                        onChanged: (v) => rem.setEnabled(d.key, v),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
              child: Text(
                'اضغط على أي تذكير لتغيير وقته. التذكيرات تعمل بدون إنترنت. قد يتطلب أندرويد/آيفون السماح بالإشعارات من إعدادات الجهاز.',
                style: TextStyle(color: z.subtext, fontSize: 12, height: 1.6),
              ),
            ),

            // العبادات
            const SectionTitle('العبادات', icon: Icons.checklist_rounded),
            ZCard(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Column(
                children: [
                  ListTile(
                    leading: Icon(Icons.tune_rounded, color: z.primary),
                    title: const Text('تخصيص عبادات اليوم'),
                    trailing: const Icon(Icons.chevron_left_rounded),
                    onTap: () => Get.to(() => const CustomizeActivitiesScreen()),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: Icon(Icons.restart_alt_rounded, color: z.primary),
                    title: const Text('إعادة ضبط تقدّم اليوم'),
                    onTap: () async {
                      final ok = await confirmDialog('إعادة ضبط اليوم',
                          'سيُمسح تقدّم عبادات اليوم فقط، ولن يتأثر بقية سجلّك.',
                          okLabel: 'إعادة الضبط');
                      if (ok) {
                        act.resetToday();
                        toast('تمّ', 'بدأت صفحة جديدة لهذا اليوم.');
                      }
                    },
                  ),
                ],
              ),
            ),

            // التاريخ الهجري
            const SectionTitle('التاريخ الهجري', icon: Icons.calendar_month_rounded),
            ZCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('اليوم: ${app.hijriString}',
                      style: TextStyle(fontWeight: FontWeight.w800, color: z.text)),
                  const SizedBox(height: 6),
                  Text(
                    'يُحسب التاريخ تلقائياً بالتقويم الحسابي، وقد يختلف يوماً عن الرؤية المحلية. عدّله هنا ليتوافق مع بلدك.',
                    style: TextStyle(fontSize: 12.5, color: z.subtext, height: 1.6),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      IconButton.filledTonal(
                        onPressed: () => app.setHijriOffset(app.hijriOffset.value - 1),
                        icon: const Icon(Icons.remove_rounded),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 18),
                        child: Text(
                          app.hijriOffset.value == 0
                              ? 'بدون تعديل'
                              : (app.hijriOffset.value > 0
                                  ? '+${ar(app.hijriOffset.value)} يوم'
                                  : '−${ar(app.hijriOffset.value.abs())} يوم'),
                          style: TextStyle(fontWeight: FontWeight.w900, color: z.text),
                        ),
                      ),
                      IconButton.filledTonal(
                        onPressed: () => app.setHijriOffset(app.hijriOffset.value + 1),
                        icon: const Icon(Icons.add_rounded),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // الخصوصية
            const SectionTitle('الخصوصية', icon: Icons.lock_outline_rounded),
            ZCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'كل بياناتك محفوظة على جهازك فقط. لا توجد حسابات ولا خوادم، ولا يُنشر أي من عباداتك لأحد.',
                    style: TextStyle(height: 1.7, color: z.text),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(foregroundColor: Colors.red.shade700),
                    onPressed: () => _wipe(context),
                    icon: const Icon(Icons.delete_forever_outlined),
                    label: const Text('مسح كل بياناتي'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Center(
              child: Text('زاد — رحلتك الروحية إلى رمضان\nالإصدار ١٫٠٫٠',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: z.subtext, fontSize: 12, height: 1.7)),
            ),
          ],
        );
      }),
    );
  }

  Future<void> _pickTime(BuildContext context, ReminderController rem, String key) async {
    final (h, m) = parseTime(rem.timeOf(key));
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: h, minute: m),
      helpText: 'وقت التذكير',
      cancelText: 'إلغاء',
      confirmText: 'تأكيد',
    );
    if (t != null) await rem.setTime(key, '${two(t.hour)}:${two(t.minute)}');
  }

  Future<void> _wipe(BuildContext context) async {
    final ok = await confirmDialog(
      'مسح كل البيانات',
      'سيُحذف كل تقدّمك وتحدياتك وأوسمتك وإعداداتك نهائياً ولا يمكن التراجع. هل أنت متأكد؟',
      okLabel: 'مسح نهائياً',
    );
    if (!ok) return;

    final app = Get.find<AppController>();
    final rem = Get.find<ReminderController>();
    await Get.find<StorageService>().wipeAll();

    Get.find<ActivityController>().clearAllInMemory();
    Get.find<QuranController>().clearAllInMemory();
    Get.find<TasbeehController>().clearAllInMemory();
    Get.find<ChallengeController>().clearAllInMemory();
    Get.find<CharityController>().clearAllInMemory();
    Get.find<AchievementController>().clearAllInMemory();

    for (final d in ReminderController.defs) {
      rem.enabled[d.key] = true;
      rem.times[d.key] = d.defaultTime;
    }
    await rem.reschedule();

    app.userName.value = '';
    app.avatar.value = 'mosque';
    app.hijriOffset.value = 0;
    app.setHijriOffset(0);
    await app.setThemeMode(ThemeMode.light);
    app.onboarded.value = false;
    Get.until((r) => r.isFirst);
  }
}
