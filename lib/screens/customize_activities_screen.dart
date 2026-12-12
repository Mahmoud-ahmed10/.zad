import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/activity_controller.dart';
import '../core/theme.dart';
import '../core/ui_helpers.dart';
import '../core/utils.dart';
import '../models/activity_def.dart';
import '../widgets/common.dart';

/// تخصيص عبادات اليوم: تفعيل/تعطيل، إعادة ترتيب، تعديل الأهداف، وإضافة عبادات خاصة.
class CustomizeActivitiesScreen extends StatelessWidget {
  const CustomizeActivitiesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final act = Get.find<ActivityController>();
    final z = context.z;

    return Scaffold(
      appBar: AppBar(title: const Text('تخصيص العبادات')),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: z.primary,
        foregroundColor: Colors.white,
        onPressed: () => _openEditor(context, act),
        icon: const Icon(Icons.add_rounded),
        label: const Text('عبادة جديدة'),
      ),
      body: Obx(() {
        act.version.value;
        final defs = act.defs;
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
              child: Text(
                'فعّل ما يناسبك، واسحب لإعادة الترتيب، واضغط على العبادة لتعديل هدفها.',
                textAlign: TextAlign.center,
                style: TextStyle(color: z.subtext, fontSize: 13),
              ),
            ),
            Expanded(
              child: ReorderableListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
                itemCount: defs.length,
                onReorder: act.reorder,
                buildDefaultDragHandles: false,
                itemBuilder: (ctx, i) {
                  final d = defs[i];
                  return Container(
                    key: ValueKey(d.id),
                    margin: const EdgeInsets.only(bottom: 10),
                    child: ZCard(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      onTap: () => _openEditor(context, act, existing: d),
                      child: Row(
                        children: [
                          ReorderableDragStartListener(
                            index: i,
                            child: Icon(Icons.drag_indicator_rounded, color: z.subtext),
                          ),
                          const SizedBox(width: 8),
                          IconBubble(d.icon, size: 40, active: d.enabled),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(d.title,
                                    style: TextStyle(
                                        fontWeight: FontWeight.w800,
                                        color: d.enabled ? z.text : z.subtext)),
                                if (d.ramadanOnly)
                                  Text('تظهر في رمضان فقط',
                                      style: TextStyle(fontSize: 11.5, color: z.subtext))
                                else if (d.counter)
                                  Text('الهدف: ${ar(act.targetOf(d))}',
                                      style: TextStyle(fontSize: 11.5, color: z.subtext)),
                              ],
                            ),
                          ),
                          if (d.custom)
                            IconButton(
                              icon: Icon(Icons.delete_outline_rounded, color: z.subtext),
                              onPressed: () async {
                                final ok = await confirmDialog(
                                    'حذف العبادة', 'هل تريد حذف "${d.title}"؟',
                                    okLabel: 'حذف');
                                if (ok) act.deleteCustom(d.id);
                              },
                            ),
                          Switch(value: d.enabled, onChanged: (v) => act.setEnabled(d.id, v)),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        );
      }),
    );
  }

  void _openEditor(BuildContext context, ActivityController act, {ActivityDef? existing}) {
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final descCtrl = TextEditingController(text: existing?.description ?? '');
    final targetCtrl = TextEditingController(
        text: existing == null ? '10' : (existing.counter ? existing.target.toString() : ''));
    final stepCtrl = TextEditingController(text: (existing?.step ?? 1).toString());
    var counter = existing?.counter ?? false;
    var icon = existing?.icon ?? 'star';
    final isQuran = existing?.id == 'quran';

    showZSheet(context, (ctx) {
      final z = ctx.z;
      return StatefulBuilder(builder: (ctx, setState) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(existing == null ? 'عبادة جديدة' : 'تعديل العبادة',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: z.text)),
            const SizedBox(height: 14),
            TextField(controller: titleCtrl, decoration: zInput('العنوان')),
            const SizedBox(height: 10),
            TextField(controller: descCtrl, decoration: zInput('وصف قصير')),
            const SizedBox(height: 10),
            if (existing == null)
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('عدّاد (تكرار)'),
                value: counter,
                onChanged: (v) => setState(() => counter = v),
              ),
            if (counter && !isQuran) ...[
              Row(
                children: [
                  Expanded(
                    child: TextField(
                        controller: targetCtrl,
                        keyboardType: TextInputType.number,
                        decoration: zInput('العدد المطلوب')),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                        controller: stepCtrl,
                        keyboardType: TextInputType.number,
                        decoration: zInput('الزيادة لكل ضغطة')),
                  ),
                ],
              ),
              const SizedBox(height: 10),
            ],
            if (isQuran)
              Text('هدف القرآن اليومي يُضبط من شاشة متتبع القرآن.',
                  style: TextStyle(color: z.subtext, fontSize: 12.5)),
            const SizedBox(height: 6),
            Text('الأيقونة', style: TextStyle(fontWeight: FontWeight.w800, color: z.text)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final k in {...kPickableIcons, icon})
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
                final target = int.tryParse(normalizeDigits(targetCtrl.text.trim())) ?? 1;
                final step = int.tryParse(normalizeDigits(stepCtrl.text.trim())) ?? 1;
                if (existing == null) {
                  act.addCustom(
                    title: title,
                    description: descCtrl.text,
                    counter: counter,
                    target: target,
                    step: step,
                    icon: icon,
                  );
                } else {
                  act.updateDef(existing,
                      title: title,
                      description: descCtrl.text,
                      target: target,
                      step: step,
                      icon: icon);
                }
                Navigator.of(ctx).pop();
              },
              child: const Text('حفظ'),
            ),
          ],
        );
      });
    });
  }
}
