import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/tasbeeh_controller.dart';
import '../core/theme.dart';
import '../core/ui_helpers.dart';
import '../core/utils.dart';
import '../widgets/common.dart';

class TasbeehScreen extends StatefulWidget {
  const TasbeehScreen({super.key});

  @override
  State<TasbeehScreen> createState() => _TasbeehScreenState();
}

class _TasbeehScreenState extends State<TasbeehScreen> {
  bool _pressed = false;
  final t = Get.find<TasbeehController>();

  Future<void> _tap() async {
    t.tap();
    setState(() => _pressed = true);
    await Future<void>.delayed(const Duration(milliseconds: 110));
    if (mounted) setState(() => _pressed = false);
  }

  @override
  Widget build(BuildContext context) {
    final z = context.z;

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: const Text('التسبيح'), automaticallyImplyLeading: false),
      body: Obx(() {
        final dhikr = t.selected;
        final count = t.count;
        final target = t.target.value;
        final progress = target == 0 ? 0.0 : count / target;

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 110),
          children: [
            // اختيار الذكر
            SizedBox(
              height: 44,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  for (final d in t.allDhikr)
                    Padding(
                      padding: const EdgeInsetsDirectional.only(end: 8),
                      child: GestureDetector(
                        onLongPress: d.custom
                            ? () async {
                                final ok = await confirmDialog(
                                    'حذف الذكر', 'هل تريد حذف هذا الذكر؟',
                                    okLabel: 'حذف');
                                if (ok) t.removeCustom(d.id);
                              }
                            : null,
                        child: ChoiceChip(
                          label: Text(d.text.length > 22 ? '${d.text.substring(0, 22)}…' : d.text),
                          selected: d.id == t.selectedId.value,
                          onSelected: (_) => t.select(d.id),
                        ),
                      ),
                    ),
                  ActionChip(
                    avatar: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('ذكر جديد'),
                    onPressed: () => _addDhikr(context),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),

            // نص الذكر
            Text(dhikr.text,
                textAlign: TextAlign.center,
                style: ZTheme.quranStyle(context, size: 28)),
            const SizedBox(height: 22),

            // العدّاد
            Center(
              child: GestureDetector(
                onTap: _tap,
                child: AnimatedScale(
                  scale: _pressed ? 0.94 : 1,
                  duration: const Duration(milliseconds: 110),
                  child: ProgressRing(
                    value: progress,
                    size: 270,
                    stroke: 12,
                    child: Container(
                      width: 226,
                      height: 226,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: const LinearGradient(
                          colors: [AppColors.emeraldLight, AppColors.darkGreen],
                          begin: Alignment.topRight,
                          end: Alignment.bottomLeft,
                        ),
                        boxShadow: [
                          BoxShadow(
                              color: AppColors.darkGreen.withOpacity(0.35),
                              blurRadius: 24,
                              offset: const Offset(0, 10)),
                        ],
                      ),
                      child: ClipOval(
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            Positioned.fill(
                              child: CustomPaint(
                                painter: StarPatternPainter(
                                    color: AppColors.gold.withOpacity(0.12), cell: 46),
                              ),
                            ),
                            Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                AnimatedSwitcher(
                                  duration: const Duration(milliseconds: 150),
                                  transitionBuilder: (c, a) =>
                                      ScaleTransition(scale: a, child: FadeTransition(opacity: a, child: c)),
                                  child: Text(ar(count),
                                      key: ValueKey(count),
                                      style: const TextStyle(
                                          fontSize: 66,
                                          fontWeight: FontWeight.w900,
                                          color: Colors.white)),
                                ),
                                Text('من ${ar(target)}',
                                    style: const TextStyle(
                                        color: AppColors.goldSoft, fontSize: 15)),
                                const SizedBox(height: 6),
                                const Text('اضغط للتسبيح',
                                    style: TextStyle(color: Colors.white60, fontSize: 12)),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 22),

            // الأهداف السريعة
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (final p in [33, 100, 1000])
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: ChoiceChip(
                      label: Text(ar(p)),
                      selected: target == p,
                      onSelected: (_) => t.setTarget(p),
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: ActionChip(
                    avatar: const Icon(Icons.tune_rounded, size: 16),
                    label: Text(![33, 100, 1000].contains(target) ? ar(target) : 'مخصّص'),
                    onPressed: () async {
                      final v = await askNumber(
                          title: 'العدد المستهدف', initial: target, min: 1, max: 100000);
                      if (v != null) t.setTarget(v);
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Center(
              child: OutlinedButton.icon(
                onPressed: t.reset,
                icon: const Icon(Icons.restart_alt_rounded),
                label: const Text('إعادة العدّاد'),
              ),
            ),
            const SizedBox(height: 18),

            // الإحصاء
            ZCard(
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _Stat('الدورات المكتملة', ar(t.rounds.value)),
                      Container(width: 1, height: 34, color: z.border),
                      _Stat('إجمالي التسبيح', ar(t.totalAll.value)),
                    ],
                  ),
                  if (t.rounds.value > 0 || t.totalAll.value > 0) ...[
                    const SizedBox(height: 8),
                    TextButton.icon(
                      onPressed: () async {
                        final ok = await confirmDialog(
                          'تصفير إحصاء التسبيح',
                          'هل تريد تصفير الدورات وإجمالي التسبيح؟',
                          okLabel: 'تصفير',
                        );
                        if (ok) t.resetStats();
                      },
                      icon: Icon(Icons.restart_alt_rounded, size: 18, color: z.subtext),
                      label: Text('تصفير الإحصاء', style: TextStyle(color: z.subtext)),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'ما تسبّح به هنا يُحتسب تلقائياً في عبادات اليوم (الاستغفار، الصلاة على النبي ﷺ، التسبيح).',
              textAlign: TextAlign.center,
              style: TextStyle(color: z.subtext, fontSize: 12, height: 1.6),
            ),
          ],
        );
      }),
    );
  }

  void _addDhikr(BuildContext context) {
    final ctrl = TextEditingController();
    showZSheet(context, (ctx) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('ذكر جديد',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: ctx.z.text)),
          const SizedBox(height: 14),
          TextField(
              controller: ctrl,
              autofocus: true,
              decoration: zInput('نص الذكر', hint: 'مثال: لا إله إلا الله')),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: () {
              t.addCustom(ctrl.text);
              Navigator.of(ctx).pop();
            },
            child: const Text('إضافة'),
          ),
        ],
      );
    });
  }
}

class _Stat extends StatelessWidget {
  final String label;
  final String value;
  const _Stat(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    final z = context.z;
    return Column(
      children: [
        Text(value, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: z.text)),
        const SizedBox(height: 2),
        Text(label, style: TextStyle(fontSize: 12, color: z.subtext)),
      ],
    );
  }
}
