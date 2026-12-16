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
            // معاينة حيّة
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                    colors: [Color(0xFF1E8A6C), Color(0xFF0A3D31)],
                    begin: Alignment.topRight,
                    end: Alignment.bottomLeft),
                borderRadius: BorderRadius.circular(24),
              ),
              child: Row(
                children: [
                  Container(
                    width: 66,
                    height: 66,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.14),
                        borderRadius: BorderRadius.circular(22)),
                    child: Text(icon, style: const TextStyle(fontSize: 36)),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: ValueListenableBuilder<TextEditingValue>(
                      valueListenable: name,
                      builder: (_, v, __) => Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(v.text.trim().isEmpty ? 'اسم مجموعتك' : v.text.trim(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontSize: 20, fontWeight: FontWeight.w900, color: Colors.white)),
                          const SizedBox(height: 4),
                          const Text('أنت المشرف • رمز الدعوة يُولَّد تلقائياً',
                              style: TextStyle(color: Color(0xFFE6D3A3), fontSize: 12.5)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: name,
              maxLength: 40,
              textInputAction: TextInputAction.done,
              decoration: const InputDecoration(
                  labelText: 'اسم المجموعة', hintText: 'مثال: صحبة الخير 🌙'),
            ),
            Text('اختر صورة المجموعة',
                style: TextStyle(fontWeight: FontWeight.w800, color: z.text)),
            const SizedBox(height: 10),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final e in kGroupIcons)
                  InkWell(
                    onTap: () => setS(() => icon = e),
                    borderRadius: BorderRadius.circular(16),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      width: 52,
                      height: 52,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: icon == e ? z.primary.withOpacity(0.16) : z.cardAlt,
                        border: Border.all(
                            color: icon == e ? z.primary : Colors.transparent, width: 2.5),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Text(e, style: TextStyle(fontSize: icon == e ? 30 : 26)),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 18),
            ElevatedButton.icon(
              icon: const Icon(Icons.check_rounded),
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
              label: const Text('إنشاء المجموعة'),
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
                        width: 58,
                        height: 58,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                            gradient: const LinearGradient(
                                colors: [Color(0xFF1E8A6C), Color(0xFF0A3D31)],
                                begin: Alignment.topRight,
                                end: Alignment.bottomLeft),
                            borderRadius: BorderRadius.circular(18)),
                        child: Text(g['icon'] as String, style: const TextStyle(fontSize: 30)),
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
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 5,
                              runSpacing: 5,
                              children: [
                                for (final m in (c.members[g['id']] ?? const <Map<String, dynamic>>[]).take(4))
                                  MemberChip(m['name'] as String,
                                      memberColor(m['uid'] as String, c.members[g['id']]!),
                                      fontSize: 11.5),
                                if ((c.members[g['id']] ?? const []).length > 4)
                                  Text('+${ar((c.members[g['id']] ?? const []).length - 4)}',
                                      style: TextStyle(color: z.subtext, fontSize: 12)),
                              ],
                            ),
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
