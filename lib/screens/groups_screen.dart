import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/groups_controller.dart';
import '../core/theme.dart';
import '../core/ui_helpers.dart';
import '../core/utils.dart';
import '../widgets/common.dart';
import 'group_detail_screen.dart';

const List<String> kGroupIcons = ['🌙', '🕌', '📖', '🤲', '🌿', '⭐', '🕋', '💚', '🌸', '☀️', '🫶', '🏡'];

/// «صحبة الخير»: قائمة مجموعاتي + إنشاء مجموعة + الانضمام بكود.
class GroupsScreen extends StatefulWidget {
  const GroupsScreen({super.key});

  @override
  State<GroupsScreen> createState() => _GroupsScreenState();
}

class _GroupsScreenState extends State<GroupsScreen> {
  final c = Get.find<GroupsController>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => c.ensureConnected());
  }

  void _create() {
    final name = TextEditingController();
    var icon = kGroupIcons.first;
    showZSheet(context, (ctx) {
      final z = ctx.z;
      return StatefulBuilder(builder: (ctx, setS) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('إنشاء مجموعة',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: z.text)),
            const SizedBox(height: 12),
            TextField(
                controller: name,
                maxLength: 40,
                decoration: const InputDecoration(labelText: 'اسم المجموعة')),
            Text('صورة المجموعة', style: TextStyle(fontWeight: FontWeight.w700, color: z.subtext)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final e in kGroupIcons)
                  InkWell(
                    onTap: () => setS(() => icon = e),
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      width: 46,
                      height: 46,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: icon == e ? z.primary.withOpacity(0.18) : z.cardAlt,
                        border: Border.all(color: icon == e ? z.primary : z.border, width: 1.5),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text(e, style: const TextStyle(fontSize: 24)),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            ElevatedButton(
              onPressed: () async {
                final n = name.text.trim();
                if (n.isEmpty) {
                  toast('اكتب اسم المجموعة', 'الاسم مطلوب.');
                  return;
                }
                Navigator.of(ctx).pop();
                final err = await c.createGroup(n, icon);
                if (err != null) {
                  toast('تعذّر الإنشاء', err);
                } else {
                  toast('تمّ', 'أُنشئت المجموعة، شارك رمز الدعوة مع أصدقائك.');
                }
              },
              child: const Text('إنشاء'),
            ),
          ],
        );
      });
    });
  }

  void _join() {
    final code = TextEditingController();
    showZSheet(context, (ctx) {
      final z = ctx.z;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('الانضمام بكود',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: z.text)),
          const SizedBox(height: 12),
          TextField(
            controller: code,
            textAlign: TextAlign.center,
            textDirection: TextDirection.ltr,
            decoration: const InputDecoration(labelText: 'رمز الدعوة', hintText: 'GRP-123456'),
          ),
          const SizedBox(height: 14),
          ElevatedButton(
            onPressed: () async {
              Navigator.of(ctx).pop();
              final err = await c.joinGroup(code.text);
              if (err != null) {
                toast('تعذّر الانضمام', err);
              } else {
                toast('أهلاً بك', 'انضممت إلى المجموعة.');
              }
            },
            child: const Text('انضمام'),
          ),
        ],
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final z = context.z;
    return Scaffold(
      appBar: AppBar(title: const Text('صحبة الخير')),
      body: Obx(() {
        c.version.value;
        final st = c.status.value;
        final groups = c.groups;
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
          children: [
            Text('مجموعات خاصة تتفقون فيها على تحديات عبادة، ويرى كلٌّ منكم تقدّم الآخر.',
                style: TextStyle(color: z.subtext, height: 1.6)),
            const SizedBox(height: 12),
            if (st == GroupsStatus.notConfigured)
              _note(z, 'ميزة المجموعات تحتاج إعداد Firebase (راجع FRIENDS_SETUP.md).')
            else if (st == GroupsStatus.offline)
              _note(z, 'لا يوجد اتصال بالإنترنت. تظهر آخر بيانات محفوظة، وتتزامن عند عودة الاتصال.')
            else if (st == GroupsStatus.error)
              _note(z, c.errorText.value, retry: c.ensureConnected),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: c.busy.value ? null : _create,
                    icon: const Icon(Icons.add_rounded),
                    label: const Text('إنشاء مجموعة'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: c.busy.value ? null : _join,
                    icon: const Icon(Icons.vpn_key_rounded),
                    label: const Text('انضمام بكود'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            if (groups.isEmpty)
              Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  st == GroupsStatus.connecting ? 'جارٍ التحميل…' : 'لا توجد مجموعات بعد. أنشئ مجموعتك الأولى أو انضم بكود من صديق.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: z.subtext, height: 1.6),
                ),
              ),
            for (final g in groups)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: ZCard(
                  onTap: () => Get.to(() => GroupDetailScreen(gid: g['id'] as String)),
                  child: Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                            color: z.cardAlt, borderRadius: BorderRadius.circular(14)),
                        child: Text(g['icon'] as String, style: const TextStyle(fontSize: 26)),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(g['name'] as String,
                                style: TextStyle(
                                    fontSize: 16, fontWeight: FontWeight.w900, color: z.text)),
                            Text(
                                '${ar((c.members[g['id']] ?? const []).length)} أعضاء • ${ar((c.challenges[g['id']] ?? const []).where(c.isActive).length)} تحديات نشطة',
                                style: TextStyle(fontSize: 12.5, color: z.subtext)),
                          ],
                        ),
                      ),
                      if (g['adminId'] == c.uid)
                        const Icon(Icons.shield_rounded, size: 18, color: AppColors.gold),
                      Icon(Icons.chevron_left_rounded, color: z.subtext),
                    ],
                  ),
                ),
              ),
          ],
        );
      }),
    );
  }

  Widget _note(ZColors z, String t, {VoidCallback? retry}) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: ZCard(
          child: Row(
            children: [
              Icon(Icons.info_outline_rounded, color: z.gold),
              const SizedBox(width: 10),
              Expanded(child: Text(t, style: TextStyle(color: z.text, height: 1.5))),
              if (retry != null) TextButton(onPressed: retry, child: const Text('إعادة')),
            ],
          ),
        ),
      );
}
