import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/app_controller.dart';
import '../controllers/challenge_controller.dart';
import '../controllers/journey_controller.dart';
import '../core/theme.dart';
import '../core/utils.dart';
import '../widgets/challenge_card.dart';
import '../widgets/common.dart';

const _gMonths = [
  'يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو',
  'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر',
];

String _gDate(DateTime d) => '${ar(d.day)} ${_gMonths[d.month - 1]} ${ar(d.year)}';

/// «رحلتي إلى رمضان»: خط زمني من ثلاث مراحل، تواريخها محسوبة ديناميكياً.
class JourneyScreen extends StatelessWidget {
  const JourneyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final journey = Get.find<JourneyController>();
    final app = Get.find<AppController>();
    final ch = Get.find<ChallengeController>();
    final z = context.z;

    return Obx(() {
      app.todayKey.value;
      ch.version.value;
      final stages = journey.stageStatuses;
      final overall = journey.overallProgress;

      return ListView(
        padding: EdgeInsets.zero,
        children: [
          GradientHeader(
            ramadan: app.isRamadan,
            padding: EdgeInsets.fromLTRB(20, MediaQuery.of(context).padding.top + 14, 20, 70),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('رحلتي إلى رمضان',
                    style: TextStyle(
                        color: Colors.white, fontSize: 26, fontWeight: FontWeight.w900)),
                const SizedBox(height: 4),
                Text('من رجب إلى آخر أيام رمضان، خطوةً بخطوة',
                    style: TextStyle(color: Colors.white.withOpacity(0.8), fontSize: 13.5)),
                const SizedBox(height: 18),
                Row(
                  children: [
                    ProgressRing(
                      value: overall,
                      size: 92,
                      stroke: 9,
                      track: Colors.white24,
                      child: Text('${ar((overall * 100).round())}٪',
                          style: const TextStyle(
                              color: Colors.white, fontWeight: FontWeight.w900, fontSize: 20)),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('تقدّمك في الرحلة كاملة',
                              style: TextStyle(color: AppColors.goldSoft, fontSize: 13)),
                          const SizedBox(height: 4),
                          Text(app.countdownText,
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800)),
                          const SizedBox(height: 4),
                          Text('يُحتسب يوم العبادة إذا أنجزت نصف عباداتك على الأقل',
                              style: TextStyle(
                                  color: Colors.white.withOpacity(0.7), fontSize: 11.5)),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 110),
            child: Column(
              children: [
                for (var i = 0; i < stages.length; i++)
                  _StageTile(status: stages[i], isLast: i == stages.length - 1, z: z),
              ],
            ),
          ),
        ],
      );
    });
  }
}

class _StageTile extends StatelessWidget {
  final StageStatus status;
  final bool isLast;
  final ZColors z;
  const _StageTile({required this.status, required this.isLast, required this.z});

  @override
  Widget build(BuildContext context) {
    final info = status.info;
    final current = status.state == StageState.current;
    final upcoming = status.state == StageState.upcoming;
    final ch = Get.find<ChallengeController>();
    final challenges = ch.forStage(info.key);

    final nodeColor = status.complete
        ? AppColors.gold
        : (current ? z.primary : z.border);

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // العمود الزمني
          SizedBox(
            width: 44,
            child: Column(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: nodeColor,
                    boxShadow: current
                        ? [BoxShadow(color: z.primary.withOpacity(0.4), blurRadius: 14)]
                        : null,
                  ),
                  child: Icon(
                    status.complete ? Icons.check_rounded : iconOf2(info.icon),
                    color: (current || status.complete) ? Colors.white : z.subtext,
                    size: 20,
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 3,
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      decoration: BoxDecoration(
                        color: status.state == StageState.done ? AppColors.gold : z.border,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : 18),
              child: ZCard(
                borderColor: current ? z.primary : null,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('${info.title} — ${info.subtitle}',
                                  style: TextStyle(
                                      fontSize: 18, fontWeight: FontWeight.w900, color: z.text)),
                              const SizedBox(height: 2),
                              Text(
                                  'يبدأ تقريباً ${_gDate(status.start)}',
                                  style: TextStyle(fontSize: 12, color: z.subtext)),
                            ],
                          ),
                        ),
                        if (current)
                          ZChip('الآن', icon: Icons.bolt_rounded, color: z.primary)
                        else if (upcoming)
                          ZChip('بعد ${daysLabel(status.daysUntilStart)}', color: z.subtext)
                        else if (status.complete)
                          const ZChip('مكتملة', icon: Icons.check_circle_rounded)
                        else
                          ZChip('انتهت', color: z.subtext, filled: false),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(child: ZProgressBar(status.progress,
                            color: status.complete ? AppColors.gold : null)),
                        const SizedBox(width: 10),
                        Text('${ar(status.worshipDays)} / ${ar(info.targetDays)} يوم عبادة',
                            style: TextStyle(
                                fontSize: 12, fontWeight: FontWeight.w700, color: z.subtext)),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Text('محاور المرحلة',
                        style: TextStyle(fontWeight: FontWeight.w800, color: z.primary)),
                    const SizedBox(height: 6),
                    for (final f in info.focus)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 3),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Padding(
                              padding: EdgeInsets.only(top: 6),
                              child: Icon(Icons.brightness_1, size: 7, color: AppColors.gold),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                                child: Text(f,
                                    style: TextStyle(fontSize: 13.5, color: z.text, height: 1.4))),
                          ],
                        ),
                      ),
                    if (challenges.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      Theme(
                        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                        child: ExpansionTile(
                          tilePadding: EdgeInsets.zero,
                          childrenPadding: EdgeInsets.zero,
                          initiallyExpanded: current,
                          title: Text(
                              'تحديات ${info.title} (${ar(challenges.length)})',
                              style: TextStyle(fontWeight: FontWeight.w800, color: z.text)),
                          children: [for (final c in challenges) ChallengeCard(c)],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

IconData iconOf2(String k) {
  switch (k) {
    case 'leaf':
      return Icons.eco_outlined;
    case 'moon':
      return Icons.nights_stay_outlined;
    default:
      return Icons.star_rounded;
  }
}
