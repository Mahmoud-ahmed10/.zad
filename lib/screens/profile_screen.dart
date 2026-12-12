import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/achievement_controller.dart';
import '../controllers/app_controller.dart';
import '../controllers/challenge_controller.dart';
import '../controllers/journey_controller.dart';
import '../controllers/quran_controller.dart';
import '../core/theme.dart';
import '../core/utils.dart';
import '../models/activity_def.dart';
import '../widgets/common.dart';
import 'settings_screen.dart';

const kAvatars = ['mosque', 'quran', 'moon', 'star', 'heart', 'leaf'];

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = Get.find<AppController>();
    final ach = Get.find<AchievementController>();
    final ch = Get.find<ChallengeController>();
    final q = Get.find<QuranController>();
    final journey = Get.find<JourneyController>();
    final z = context.z;

    return Obx(() {
      final name = app.userName.value.isEmpty ? 'ضيف الرحمن' : app.userName.value;
      ch.version.value;
      final overall = journey.overallProgress;

      return ListView(
        padding: EdgeInsets.zero,
        children: [
          GradientHeader(
            ramadan: app.isRamadan,
            padding: EdgeInsets.fromLTRB(20, MediaQuery.of(context).padding.top + 10, 20, 62),
            child: Column(
              children: [
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: IconButton(
                    onPressed: () => Get.to(() => const SettingsScreen()),
                    icon: const Icon(Icons.settings_rounded, color: Colors.white),
                  ),
                ),
                GestureDetector(
                  onTap: () => _editProfile(context, app),
                  child: Container(
                    width: 88,
                    height: 88,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withOpacity(0.12),
                      border: Border.all(color: AppColors.gold, width: 2.4),
                    ),
                    child: Icon(iconOf(app.avatar.value), color: AppColors.gold, size: 42),
                  ),
                ),
                const SizedBox(height: 10),
                Text(name,
                    style: const TextStyle(
                        color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900)),
                TextButton.icon(
                  onPressed: () => _editProfile(context, app),
                  icon: const Icon(Icons.edit_rounded, size: 16, color: AppColors.goldSoft),
                  label: const Text('تعديل الاسم والصورة',
                      style: TextStyle(color: AppColors.goldSoft)),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 110),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // الإحصاءات
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: 1.3,
                  children: [
                    StatTile(
                        icon: Icons.check_circle_outline_rounded,
                        value: ar(ach.totalCompleted.value),
                        label: 'عبادة منجزة'),
                    StatTile(
                        icon: Icons.local_fire_department_rounded,
                        value: ar(ach.streak.value),
                        label: 'أيام متتالية',
                        color: AppColors.gold),
                    StatTile(
                        icon: Icons.emoji_events_outlined,
                        value: ar(ch.completedTotal),
                        label: 'تحدٍّ مكتمل'),
                    StatTile(
                        icon: Icons.workspace_premium_rounded,
                        value: ar(ach.earnedCount),
                        label: 'وسام',
                        color: AppColors.gold),
                  ],
                ),

                // القرآن
                const SectionTitle('قراءة القرآن', icon: Icons.menu_book_rounded),
                ZCard(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _N('الصفحات', ar(q.totalPages.value)),
                      _N('الأجزاء', ar(q.juzCompleted)),
                      _N('الختمات', ar(q.khatmaCount.value)),
                      _N('تتالي القراءة', ar(ach.quranStreak.value)),
                    ],
                  ),
                ),

                // الرحلة
                const SectionTitle('رحلتي إلى رمضان', icon: Icons.route_rounded),
                ZCard(
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                              child: Text('التقدّم الكلي',
                                  style: TextStyle(fontWeight: FontWeight.w800, color: z.text))),
                          Text('${ar((overall * 100).round())}٪',
                              style: TextStyle(fontWeight: FontWeight.w900, color: z.primary)),
                        ],
                      ),
                      const SizedBox(height: 10),
                      ZProgressBar(overall, height: 10, color: AppColors.gold),
                    ],
                  ),
                ),

                // الأوسمة
                const SectionTitle('أوسمتي', icon: Icons.military_tech_outlined),
                Text('هذه الأوسمة لك وحدك، لا تُعرض لأحد ولا منافسة فيها.',
                    style: TextStyle(color: z.subtext, fontSize: 12.5)),
                const SizedBox(height: 10),
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: 1.0,
                  children: [
                    for (final b in AchievementController.badges) _BadgeTile(b, ach.isEarned(b.id)),
                  ],
                ),
              ],
            ),
          ),
        ],
      );
    });
  }

  void _editProfile(BuildContext context, AppController app) {
    final ctrl = TextEditingController(text: app.userName.value);
    showZSheet(context, (ctx) {
      final z = ctx.z;
      return Obx(() => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('الملف الشخصي',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: z.text)),
              const SizedBox(height: 14),
              TextField(controller: ctrl, decoration: zInput('اسمك')),
              const SizedBox(height: 14),
              Text('الصورة الرمزية',
                  style: TextStyle(fontWeight: FontWeight.w800, color: z.text)),
              const SizedBox(height: 10),
              Wrap(
                spacing: 12,
                runSpacing: 10,
                children: [
                  for (final k in kAvatars)
                    GestureDetector(
                      onTap: () => app.setAvatar(k),
                      child: Container(
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                              color: app.avatar.value == k ? AppColors.gold : Colors.transparent,
                              width: 2.4),
                        ),
                        child: IconBubble(k, size: 48),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 18),
              ElevatedButton(
                onPressed: () {
                  app.setName(ctrl.text);
                  Navigator.of(ctx).pop();
                },
                child: const Text('حفظ'),
              ),
            ],
          ));
    });
  }
}

class _N extends StatelessWidget {
  final String label;
  final String value;
  const _N(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    final z = context.z;
    return Column(
      children: [
        Text(value, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: z.text)),
        const SizedBox(height: 2),
        Text(label, style: TextStyle(fontSize: 11, color: z.subtext)),
      ],
    );
  }
}

class _BadgeTile extends StatelessWidget {
  final BadgeDef badge;
  final bool earned;
  const _BadgeTile(this.badge, this.earned);

  @override
  Widget build(BuildContext context) {
    final z = context.z;
    return ZCard(
      padding: const EdgeInsets.all(12),
      borderColor: earned ? AppColors.gold : null,
      child: Opacity(
        opacity: earned ? 1 : 0.5,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: earned
                    ? const LinearGradient(colors: [AppColors.gold, Color(0xFFE8C877)])
                    : null,
                color: earned ? null : z.cardAlt,
              ),
              child: Icon(earned ? iconOf(badge.icon) : Icons.lock_outline_rounded,
                  color: earned ? AppColors.darkGreen : z.subtext),
            ),
            const SizedBox(height: 8),
            Text(badge.title,
                textAlign: TextAlign.center,
                style: TextStyle(fontWeight: FontWeight.w900, fontSize: 13.5, color: z.text)),
            const SizedBox(height: 3),
            Text(badge.description,
                textAlign: TextAlign.center,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 10.5, height: 1.4, color: z.subtext)),
          ],
        ),
      ),
    );
  }
}
