import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../controllers/activity_controller.dart';
import '../controllers/adhkar_controller.dart';
import '../data/adhkar_data.dart';
import '../screens/adhkar_screen.dart';
import '../controllers/quran_controller.dart';
import '../core/theme.dart';
import '../core/ui_helpers.dart';
import '../core/utils.dart';
import '../models/activity_def.dart';
import '../screens/quran_screen.dart';
import 'common.dart';

/// بطاقة نشاط يومي: أيقونة، عنوان، وصف، مربع إنجاز، عدّاد اختياري وشريط تقدّم.
class ActivityCard extends StatelessWidget {
  final ActivityDef def;
  const ActivityCard(this.def, {super.key});

  @override
  Widget build(BuildContext context) {
    final act = Get.find<ActivityController>();
    final z = context.z;

    return Obx(() {
      final count = act.countOf(def.id);
      final target = act.targetOf(def);
      final done = count >= target;
      final showCounter = def.counter;

      return AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        margin: const EdgeInsets.only(bottom: 12),
        child: ZCard(
          borderColor: done ? AppColors.gold.withOpacity(0.7) : null,
          color: done ? (z.dark ? const Color(0xFF16382F) : const Color(0xFFFFFBEF)) : null,
          onTap: () => _onTap(act),
          onLongPress: showCounter ? () => _openSheet(context, act) : null,
          child: Column(
            children: [
              Row(
                children: [
                  IconBubble(def.icon, active: done),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(def.title,
                            style: TextStyle(
                                fontSize: 16, fontWeight: FontWeight.w800, color: z.text)),
                        const SizedBox(height: 2),
                        Text(def.description,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 12.5, color: z.subtext, height: 1.4)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (showCounter && !done)
                    _PlusButton(
                      label: '+${ar(def.step)}',
                      onTap: () {
                        HapticFeedback.selectionClick();
                        act.add(def.id, def.step);
                      },
                    ),
                  if (showCounter && !done) const SizedBox(width: 8),
                  _CheckCircle(
                    done: done,
                    // دائرة «تم اليوم»: تُتمّ العبادة بضغطة، والضغط عليها وهي مكتملة يتراجع عنها.
                    onTap: def.id == 'quran'
                        ? () => _onTap(act)
                        : () {
                            HapticFeedback.mediumImpact();
                            final adhkar = Get.find<AdhkarController>();
                            if (done) {
                              act.setCount(def.id, 0);
                              adhkar.clearFor(def.id);
                            } else {
                              act.setCount(def.id, target);
                              if (def.id == 'morning') adhkar.completeAll(AdhkarKind.morning);
                              if (def.id == 'evening') adhkar.completeAll(AdhkarKind.evening);
                              toast('تقبّل الله منك', 'سُجّلت «${def.title}» اليوم، وتبدأ من جديد غداً بإذن الله.');
                            }
                          },
                  ),
                ],
              ),
              if (def.id == 'prayers') const _SunanPanel(),
              if (showCounter) ...[
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(child: ZProgressBar(act.progressOf(def), color: done ? AppColors.gold : null)),
                    const SizedBox(width: 10),
                    Text('${ar(count)} / ${ar(target)}',
                        style: TextStyle(
                            fontSize: 12.5, fontWeight: FontWeight.w700, color: z.subtext)),
                    if (count > 0) ...[
                      const SizedBox(width: 4),
                      _ResetMiniButton(
                        onTap: () {
                          HapticFeedback.mediumImpact();
                          act.setCount(def.id, 0);
                        },
                      ),
                    ],
                  ],
                ),
              ],
            ],
          ),
        ),
      );
    });
  }

  void _onTap(ActivityController act) {
    if (def.id == 'quran') {
      HapticFeedback.selectionClick();
      Get.to(() => const QuranScreen());
      return;
    }
    if (def.id == 'morning' || def.id == 'evening') {
      HapticFeedback.selectionClick();
      Get.to(() => AdhkarScreen(def.id == 'morning' ? AdhkarKind.morning : AdhkarKind.evening));
      return;
    }
    if (def.counter) {
      if (act.countToday(def.id) >= act.targetOf(def)) return;
      HapticFeedback.selectionClick();
      act.add(def.id, def.step);
    } else {
      HapticFeedback.selectionClick();
      act.toggle(def);
    }
  }

  void _openSheet(BuildContext context, ActivityController act) {
    showZSheet(context, (ctx) {
      final z = ctx.z;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(def.title,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: z.text)),
          const SizedBox(height: 14),
          _SheetAction(
            icon: Icons.edit_outlined,
            label: 'تحديد العدد يدوياً',
            onTap: () async {
              Navigator.of(ctx).pop();
              final v = await askNumber(
                title: 'العدد المنجز اليوم',
                initial: act.countToday(def.id),
                max: def.id == 'quran'
                    ? QuranController.totalMushafPages
                    : act.targetOf(def),
              );
              if (v != null) act.setCount(def.id, v);
            },
          ),
          _SheetAction(
            icon: Icons.remove_circle_outline,
            label: 'إنقاص ${ar(def.step)}',
            onTap: () {
              Navigator.of(ctx).pop();
              act.add(def.id, -def.step);
            },
          ),
          _SheetAction(
            icon: Icons.restart_alt_rounded,
            label: 'تصفير عدّاد اليوم',
            onTap: () {
              Navigator.of(ctx).pop();
              act.setCount(def.id, 0);
            },
          ),
        ],
      );
    });
  }
}

class _SheetAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _SheetAction({required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final z = context.z;
    return ListTile(
      leading: Icon(icon, color: z.primary),
      title: Text(label, style: TextStyle(fontWeight: FontWeight.w700, color: z.text)),
      onTap: onTap,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    );
  }
}

class _PlusButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const _PlusButton({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final z = context.z;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: z.primary.withOpacity(0.12),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(label,
            style: TextStyle(fontWeight: FontWeight.w800, color: z.primary, fontSize: 13)),
      ),
    );
  }
}

class _ResetMiniButton extends StatelessWidget {
  final VoidCallback onTap;
  const _ResetMiniButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    final z = context.z;
    return Tooltip(
      message: 'تصفير العدّاد',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: Icon(Icons.restart_alt_rounded, size: 18, color: z.subtext),
        ),
      ),
    );
  }
}

class _CheckCircle extends StatelessWidget {
  final bool done;
  final VoidCallback onTap;
  const _CheckCircle({required this.done, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final z = context.z;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: _circle(z),
      ),
    );
  }

  Widget _circle(ZColors z) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      width: 30,
      height: 30,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: done ? AppColors.gold : Colors.transparent,
        border: Border.all(color: done ? AppColors.gold : z.border, width: 2),
      ),
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 200),
        transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
        child: done
            ? const Icon(Icons.check_rounded, key: ValueKey('on'), color: Colors.white, size: 19)
            : const SizedBox(key: ValueKey('off')),
      ),
    );
  }
}

/// السنن الرواتب: اختيارية، تظهر داخل بطاقة الصلوات ولا تُشترط لإتمامها.
class _SunanPanel extends StatefulWidget {
  const _SunanPanel();
  @override
  State<_SunanPanel> createState() => _SunanPanelState();
}

class _SunanPanelState extends State<_SunanPanel> {
  bool open = false;

  @override
  Widget build(BuildContext context) {
    final z = context.z;
    final act = Get.find<ActivityController>();
    return Obx(() {
      final done = act.sunanToday();
      final n = act.sunanRakaatToday();
      return Padding(
        padding: const EdgeInsets.only(top: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: () => setState(() => open = !open),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    Icon(Icons.auto_awesome, size: 16, color: z.gold),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text('السنن الرواتب (اختيارية) — ${ar(n)} من ${ar(12)} ركعة',
                          style: TextStyle(
                              fontSize: 13, fontWeight: FontWeight.w700, color: z.text)),
                    ),
                    Icon(open ? Icons.expand_less : Icons.expand_more, color: z.subtext),
                  ],
                ),
              ),
            ),
            if (open) ...[
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final s in ActivityController.sunanList)
                    FilterChip(
                      selected: done.contains(s.id),
                      showCheckmark: true,
                      label: Text('${s.label} (${ar(s.rakaat)})'),
                      onSelected: (_) {
                        HapticFeedback.selectionClick();
                        act.toggleSunnah(s.id);
                      },
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'قال ﷺ: «مَنْ صَلَّى اثْنَتَيْ عَشْرَةَ رَكْعَةً فِي يَوْمٍ وَلَيْلَةٍ بُنِيَ لَهُ بِهِنَّ بَيْتٌ فِي الْجَنَّةِ» (رواه مسلم ٧٢٨). وقال في سنة الفجر: «خَيْرٌ مِنَ الدُّنْيَا وَمَا فِيهَا» (مسلم ٧٢٥). والسنن غير واجبة، وتُحسب صلاتك مكتملة بالفروض الخمس.',
                style: TextStyle(fontSize: 12, height: 1.6, color: z.subtext),
              ),
            ],
          ],
        ),
      );
    });
  }
}
