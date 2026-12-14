import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/adhkar_controller.dart';
import '../core/theme.dart';
import '../core/ui_helpers.dart';
import '../core/utils.dart';
import '../data/adhkar_data.dart';
import '../widgets/common.dart';

/// أذكار الصباح أو المساء: اضغط على الذكر لتعدّه، وعند اكتمال الكل تُسجَّل العبادة اليوم.
class AdhkarScreen extends StatelessWidget {
  final AdhkarKind kind;
  const AdhkarScreen(this.kind, {super.key});

  bool get _morning => kind == AdhkarKind.morning;

  @override
  Widget build(BuildContext context) {
    final ctrl = Get.find<AdhkarController>();
    final z = context.z;

    return Scaffold(
      appBar: AppBar(title: Text(_morning ? 'أذكار الصباح' : 'أذكار المساء')),
      body: Obx(() {
        ctrl.version.value;
        final items = ctrl.items(kind);
        final done = ctrl.doneItems(kind);
        final all = ctrl.isAllDone(kind);

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 40),
          children: [
            ZCard(
              borderColor: all ? AppColors.gold : null,
              child: Column(
                children: [
                  Row(
                    children: [
                      ProgressRing(
                        value: ctrl.progress(kind),
                        size: 84,
                        stroke: 9,
                        child: Icon(
                            all
                                ? Icons.check_rounded
                                : (_morning ? Icons.wb_sunny_outlined : Icons.nights_stay_outlined),
                            color: AppColors.gold,
                            size: 30),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(all ? 'أتممت الأذكار، تقبّل الله منك' : 'أتممت ${ar(done)} من ${ar(items.length)} ذكراً',
                                style: TextStyle(
                                    fontWeight: FontWeight.w900, fontSize: 16, color: z.text)),
                            const SizedBox(height: 4),
                            Text(
                                _morning
                                    ? 'وقتها من طلوع الفجر إلى ما بعد الضحى'
                                    : 'وقتها من العصر إلى ما بعد المغرب',
                                style: TextStyle(color: z.subtext, fontSize: 12.5)),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: all ? null : () => ctrl.completeAll(kind),
                          icon: const Icon(Icons.done_all_rounded),
                          label: const Text('أتممت كل الأذكار'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton.icon(
                        onPressed: () async {
                          final ok = await confirmDialog(
                              'تصفير الأذكار', 'سيبدأ عدّ أذكار اليوم من الصفر. متابعة؟',
                              okLabel: 'تصفير');
                          if (ok) ctrl.resetAll(kind);
                        },
                        icon: const Icon(Icons.restart_alt_rounded),
                        label: const Text('تصفير'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            for (final a in items) _AdhkarCard(kind: kind, item: a),
            Padding(
              padding: const EdgeInsets.all(8),
              child: Text(
                'الأذكار مأخوذة من القرآن الكريم والصحيحين والسنن مع ذكر مصدر كل ذكر. التعداد يبدأ من الصفر كل يوم.',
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

class _AdhkarCard extends StatelessWidget {
  final AdhkarKind kind;
  final AdhkarItem item;
  const _AdhkarCard({required this.kind, required this.item});

  @override
  Widget build(BuildContext context) {
    final ctrl = Get.find<AdhkarController>();
    final z = context.z;
    final count = ctrl.countOf(kind, item);
    final done = count >= item.count;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: ZCard(
        borderColor: done ? AppColors.gold.withOpacity(0.8) : null,
        color: done ? (z.dark ? const Color(0xFF16382F) : const Color(0xFFFFFBEF)) : null,
        onTap: done ? null : () => ctrl.tap(kind, item),
        child: Column(
          children: [
            Text(item.textFor(kind),
                textAlign: TextAlign.center,
                style: ZTheme.quranStyle(context, size: item.text.length > 200 ? 18 : 21)),
            if (item.virtue != null) ...[
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.gold.withOpacity(0.10),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text.rich(
                  TextSpan(children: [
                    const TextSpan(
                        text: 'الفائدة: ',
                        style: TextStyle(fontWeight: FontWeight.w900, color: AppColors.gold)),
                    TextSpan(text: item.virtue!),
                  ]),
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12.5, height: 1.7, color: z.subtext),
                ),
              ),
            ],
            const SizedBox(height: 8),
            Text(item.source,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    color: AppColors.gold, fontWeight: FontWeight.w800, fontSize: 12)),
            const SizedBox(height: 12),
            Row(
              children: [
                if (count > 0)
                  IconButton(
                    tooltip: 'تصفير هذا الذكر',
                    onPressed: () => ctrl.resetItem(kind, item),
                    icon: Icon(Icons.restart_alt_rounded, color: z.subtext),
                  )
                else
                  const SizedBox(width: 48),
                Expanded(
                  child: ZProgressBar(item.count == 0 ? 0 : count / item.count,
                      color: done ? AppColors.gold : null),
                ),
                const SizedBox(width: 10),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: done ? AppColors.gold : z.primary.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: done
                      ? const Icon(Icons.check_rounded, color: Colors.white, size: 20)
                      : Text('${ar(count)} / ${ar(item.count)}',
                          style: TextStyle(fontWeight: FontWeight.w900, color: z.primary)),
                ),
                if (!done && item.count > 3)
                  IconButton(
                    tooltip: 'إتمام هذا الذكر',
                    onPressed: () => ctrl.completeItem(kind, item),
                    icon: Icon(Icons.done_all_rounded, color: z.primary),
                  )
                else
                  const SizedBox(width: 8),
              ],
            ),
            if (!done)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text('اضغط على الذكر للعدّ',
                    style: TextStyle(fontSize: 11, color: z.subtext)),
              ),
          ],
        ),
      ),
    );
  }
}
