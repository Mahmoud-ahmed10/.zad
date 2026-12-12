import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/challenge_controller.dart';
import '../core/theme.dart';
import '../core/ui_helpers.dart';
import '../core/utils.dart';
import '../models/activity_def.dart';
import '../models/challenge.dart';
import '../widgets/challenge_card.dart';
import '../widgets/common.dart';

class ChallengesScreen extends StatelessWidget {
  const ChallengesScreen({super.key});

  static const _tabs = [
    ('يومية', ChallengeCategory.daily),
    ('أسبوعية', ChallengeCategory.weekly),
    ('خاصة', ChallengeCategory.special),
    ('شخصية', ChallengeCategory.personal),
  ];

  @override
  Widget build(BuildContext context) {
    final ctrl = Get.find<ChallengeController>();
    final z = context.z;

    return DefaultTabController(
      length: _tabs.length,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: const Text('التحديات'),
          automaticallyImplyLeading: false,
          bottom: TabBar(
            isScrollable: false,
            labelColor: z.primary,
            unselectedLabelColor: z.subtext,
            indicatorColor: AppColors.gold,
            labelStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
            tabs: [for (final t in _tabs) Tab(text: t.$1)],
          ),
        ),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: _Summary(ctrl),
            ),
            Expanded(
              child: TabBarView(
                children: [
                  for (final t in _tabs) _CategoryList(category: t.$2),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Summary extends StatelessWidget {
  final ChallengeController ctrl;
  const _Summary(this.ctrl);

  @override
  Widget build(BuildContext context) {
    final z = context.z;
    return Obx(() => ZCard(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _item(z, Icons.bolt_rounded, ar(ctrl.activeCount), 'جارية'),
                  Container(width: 1, height: 30, color: z.border),
                  _item(z, Icons.emoji_events_rounded, ar(ctrl.completedTotal), 'مكتملة'),
                ],
              ),
              if (ctrl.hasAnyProgress) ...[
                const SizedBox(height: 6),
                TextButton.icon(
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    foregroundColor: z.subtext,
                  ),
                  onPressed: () async {
                    final ok = await confirmDialog(
                      'تصفير التحديات',
                      'هل تريد تصفير تقدّم جميع التحديات؟',
                      okLabel: 'تصفير',
                    );
                    if (ok) ctrl.resetAll();
                  },
                  icon: const Icon(Icons.restart_alt_rounded, size: 18),
                  label: const Text('تصفير التحديات'),
                ),
              ],
            ],
          ),
        ));
  }

  Widget _item(ZColors z, IconData i, String v, String l) => Row(
        children: [
          Icon(i, color: AppColors.gold),
          const SizedBox(width: 8),
          Text(v, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: z.text)),
          const SizedBox(width: 6),
          Text(l, style: TextStyle(color: z.subtext, fontSize: 13)),
        ],
      );
}

class _CategoryList extends StatelessWidget {
  final ChallengeCategory category;
  const _CategoryList({required this.category});

  @override
  Widget build(BuildContext context) {
    final ctrl = Get.find<ChallengeController>();
    final z = context.z;

    return Obx(() {
      final list = ctrl.byCategory(category);
      final isPersonal = category == ChallengeCategory.personal;
      return ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 110),
        children: [
          if (isPersonal)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: ElevatedButton.icon(
                onPressed: () => _createChallenge(context, ctrl),
                icon: const Icon(Icons.add_rounded),
                label: const Text('أنشئ تحدّياً خاصاً بك'),
              ),
            ),
          if (list.isEmpty && isPersonal)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 40),
              child: Column(
                children: [
                  Icon(Icons.flag_outlined, size: 54, color: z.subtext),
                  const SizedBox(height: 12),
                  Text('لم تنشئ أي تحدٍّ بعد',
                      style: TextStyle(fontWeight: FontWeight.w800, color: z.text, fontSize: 16)),
                  const SizedBox(height: 6),
                  Text('ضع لنفسك هدفاً صغيراً، ثم سجّل إنجازك كل يوم.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: z.subtext)),
                ],
              ),
            ),
          for (final c in list) ChallengeCard(c),
        ],
      );
    });
  }

  void _createChallenge(BuildContext context, ChallengeController ctrl) {
    final titleCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    final daysCtrl = TextEditingController(text: '7');
    var difficulty = 1;
    var icon = 'star';

    showZSheet(context, (ctx) {
      final z = ctx.z;
      return StatefulBuilder(builder: (ctx, setState) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('تحدٍّ جديد',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: z.text)),
            const SizedBox(height: 14),
            TextField(controller: titleCtrl, decoration: zInput('عنوان التحدي', hint: 'مثال: صلاة الضحى كل يوم')),
            const SizedBox(height: 10),
            TextField(controller: descCtrl, decoration: zInput('وصف (اختياري)')),
            const SizedBox(height: 10),
            TextField(
              controller: daysCtrl,
              keyboardType: TextInputType.number,
              decoration: zInput('المدة بالأيام'),
            ),
            const SizedBox(height: 14),
            Text('الصعوبة', style: TextStyle(fontWeight: FontWeight.w800, color: z.text)),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              children: [
                for (var i = 1; i <= 3; i++)
                  ChoiceChip(
                    label: Text(const ['', 'سهل', 'متوسط', 'صعب'][i]),
                    selected: difficulty == i,
                    onSelected: (_) => setState(() => difficulty = i),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            Text('الأيقونة', style: TextStyle(fontWeight: FontWeight.w800, color: z.text)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final k in kPickableIcons)
                  GestureDetector(
                    onTap: () => setState(() => icon = k),
                    child: Container(
                      padding: const EdgeInsets.all(2),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                            color: icon == k ? AppColors.gold : Colors.transparent, width: 2),
                      ),
                      child: IconBubble(k, size: 40),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 18),
            ElevatedButton(
              onPressed: () {
                final title = titleCtrl.text.trim();
                if (title.isEmpty) return;
                final days = int.tryParse(normalizeDigitsLocal(daysCtrl.text.trim())) ?? 7;
                ctrl.addPersonal(
                  title: title,
                  description: descCtrl.text,
                  days: days.clamp(1, 365),
                  difficulty: difficulty,
                  icon: icon,
                );
                Navigator.of(ctx).pop();
              },
              child: const Text('إنشاء التحدي'),
            ),
          ],
        );
      });
    });
  }
}

String normalizeDigitsLocal(String s) {
  const arD = '٠١٢٣٤٥٦٧٨٩';
  final b = StringBuffer();
  for (final ch in s.split('')) {
    final i = arD.indexOf(ch);
    b.write(i >= 0 ? i.toString() : ch);
  }
  return b.toString();
}
