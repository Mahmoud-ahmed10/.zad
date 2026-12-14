import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../controllers/challenge_controller.dart';
import '../core/theme.dart';
import '../core/ui_helpers.dart';
import '../core/utils.dart';
import '../models/challenge.dart';
import 'common.dart';

/// بطاقة تحدٍّ: عنوان، وصف، مدة، صعوبة، شريط تقدّم، زر بدء، حالة، ووسام.
/// لا تعرض أي لوم عند التعثّر، بل تشجّع على البدء من جديد.
class ChallengeCard extends StatelessWidget {
  final Challenge challenge;
  const ChallengeCard(this.challenge, {super.key});

  @override
  Widget build(BuildContext context) {
    final ctrl = Get.find<ChallengeController>();
    final z = context.z;
    final c = challenge;

    return Obx(() {
      final p = ctrl.progress(c);
      final completed = p.status == ChallengeStatus.completed;

      return Container(
        margin: const EdgeInsets.only(bottom: 14),
        child: ZCard(
          borderColor: completed ? AppColors.gold.withOpacity(0.8) : null,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  IconBubble(c.icon, active: completed),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(c.title,
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: z.text)),
                  ),
                  if (p.status != ChallengeStatus.notStarted)
                    IconButton(
                      icon: Icon(Icons.restart_alt_rounded, size: 20, color: z.subtext),
                      tooltip: 'تصفير التحدي',
                      visualDensity: VisualDensity.compact,
                      onPressed: () async {
                        final ok = await confirmDialog(
                          'تصفير التحدي',
                          'هل تريد إعادة ضبط "${c.title}"؟',
                          okLabel: 'تصفير',
                        );
                        if (ok) ctrl.resetChallenge(c.id);
                      },
                    ),
                  if (c.custom)
                    PopupMenuButton<String>(
                      icon: Icon(Icons.more_vert, color: z.subtext),
                      onSelected: (v) async {
                        if (v == 'delete') {
                          final ok = await confirmDialog('حذف التحدي', 'هل تريد حذف "${c.title}"؟',
                              okLabel: 'حذف');
                          if (ok) ctrl.deletePersonal(c.id);
                        }
                      },
                      itemBuilder: (_) => const [
                        PopupMenuItem(value: 'delete', child: Text('حذف التحدي')),
                      ],
                    ),
                ],
              ),
              if (c.description.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(c.description,
                    style: TextStyle(fontSize: 13, height: 1.55, color: z.subtext)),
              ],
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  ZChip(daysLabel(c.durationDays), icon: Icons.schedule_rounded, color: z.primary),
                  _StatusChip(p.status),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(child: ZProgressBar(p.fraction, color: completed ? AppColors.gold : null)),
                  const SizedBox(width: 10),
                  Text('${ar(p.current)} / ${ar(p.target)}',
                      style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5, color: z.subtext)),
                ],
              ),
              const SizedBox(height: 12),
              _Footer(challenge: c, progress: p),
            ],
          ),
        ),
      );
    });
  }
}

class _Footer extends StatelessWidget {
  final Challenge challenge;
  final ChallengeProgress progress;
  const _Footer({required this.challenge, required this.progress});

  @override
  Widget build(BuildContext context) {
    final ctrl = Get.find<ChallengeController>();
    final z = context.z;
    final c = challenge;
    final p = progress;

    switch (p.status) {
      case ChallengeStatus.notStarted:
        return SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: () {
              HapticFeedback.mediumImpact();
              ctrl.start(c);
            },
            icon: const Icon(Icons.play_arrow_rounded),
            label: const Text('ابدأ التحدي'),
          ),
        );
      case ChallengeStatus.active:
      case ChallengeStatus.ready:
        final ready = p.status == ChallengeStatus.ready;
        return Column(children: [
          if (c.type == ChallengeType.manual)
            Row(
              children: [
                if (p.current > 0)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: OutlinedButton(
                      onPressed: () => ctrl.decrementManual(c),
                      style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14)),
                      child: const Icon(Icons.remove_rounded),
                    ),
                  ),
                if (!ready)
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () {
                        HapticFeedback.mediumImpact();
                        ctrl.incrementManual(c);
                      },
                      icon: const Icon(Icons.add_rounded),
                      label: Text('سجّلت إنجاز اليوم (${ar(p.current)} من ${ar(p.target)})'),
                    ),
                  )
                else
                  Expanded(
                    child: Text('اكتمل العدد المطلوب، ما شاء الله!',
                        style: TextStyle(fontWeight: FontWeight.w800, color: z.primary)),
                  ),
              ],
            )
          else
            Row(
              children: [
                Icon(Icons.auto_graph_rounded, size: 18, color: z.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text('يُحتسب تقدّمك تلقائياً من عباداتك اليومية',
                      style: TextStyle(fontSize: 12.5, color: z.subtext)),
                ),
              ],
            ),
          _CompleteButton(c, ready: ready, remaining: p.target - p.current),
        ]);
      case ChallengeStatus.completed:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.gold.withOpacity(0.15),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  const Icon(Icons.workspace_premium_rounded, color: AppColors.gold),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text('أتممت التحدي — ${c.badge}',
                        style: TextStyle(fontWeight: FontWeight.w800, color: z.text, fontSize: 13)),
                  ),
                ],
              ),
            ),
            if (c.category != ChallengeCategory.daily)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton.icon(
                  onPressed: () => ctrl.start(c),
                  icon: const Icon(Icons.replay_rounded, size: 18),
                  label: const Text('كرّره من جديد'),
                ),
              ),
          ],
        );
      case ChallengeStatus.lapsed:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'لا بأس، المهم أنك بدأت. كل صباحٍ فرصةٌ جديدة، فابدأ من جديد بإذن الله.',
              style: TextStyle(fontSize: 13, height: 1.5, color: z.subtext),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () {
                  HapticFeedback.mediumImpact();
                  ctrl.start(c);
                },
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('ابدأ من جديد'),
              ),
            ),
          ],
        );
    }
  }
}

/// زر «أكملت التحدي»: يُنهي التحدي يدوياً بعد تأكيد.
class _CompleteButton extends StatelessWidget {
  final Challenge challenge;
  final bool ready;
  final int remaining;
  const _CompleteButton(this.challenge, {required this.ready, required this.remaining});

  @override
  Widget build(BuildContext context) {
    final ctrl = Get.find<ChallengeController>();
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: SizedBox(
        width: double.infinity,
        child: OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.gold,
            side: const BorderSide(color: AppColors.gold),
            padding: const EdgeInsets.symmetric(vertical: 12),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
          onPressed: !ready
              ? null
              : () async {
            final ok = await confirmDialog(
              'إتمام التحدي',
              'هل أتممت «${challenge.title}» فعلاً؟ سيُسجَّل كمكتمل ويُمنح الوسام.',
              okLabel: 'نعم، أكملته',
            );
            if (ok) {
              HapticFeedback.heavyImpact();
              ctrl.completeNow(challenge);
            }
          },
          icon: const Icon(Icons.verified_rounded),
          label: Text(ready ? 'أكملت التحدي' : 'أكملت التحدي (متبقٍ ${ar(remaining)})'),
        ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  final ChallengeStatus status;
  const _StatusChip(this.status);

  @override
  Widget build(BuildContext context) {
    final z = context.z;
    switch (status) {
      case ChallengeStatus.notStarted:
        return ZChip('لم يبدأ', color: z.subtext, filled: false);
      case ChallengeStatus.ready:
        return const ZChip('جاهز للإتمام', icon: Icons.flag_rounded, color: AppColors.gold);
      case ChallengeStatus.active:
        return ZChip('جارٍ', icon: Icons.bolt_rounded, color: z.primary);
      case ChallengeStatus.completed:
        return const ZChip('مكتمل', icon: Icons.check_circle_rounded, color: AppColors.gold);
      case ChallengeStatus.lapsed:
        return ZChip('فرصة جديدة', icon: Icons.refresh_rounded, color: z.subtext);
    }
  }
}
