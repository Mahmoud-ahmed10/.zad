import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:share_plus/share_plus.dart';

import '../controllers/activity_controller.dart';
import '../controllers/app_controller.dart';
import '../controllers/groups_controller.dart';
import '../core/theme.dart';
import '../core/ui_helpers.dart';
import '../core/utils.dart';
import '../widgets/common.dart';

/// تفاصيل مجموعة: التحديات وتقدّم كل الأعضاء، ولوحة المشرف.
class GroupDetailScreen extends StatelessWidget {
  final String gid;
  const GroupDetailScreen({super.key, required this.gid});

  GroupsController get c => Get.find<GroupsController>();

  Future<void> _run(Future<String?> f, String ok) async {
    final err = await f;
    toast(err == null ? 'تمّ' : 'تعذّر', err ?? ok);
  }

  void _challengeForm(BuildContext context, {Map<String, dynamic>? old}) {
    final act = Get.find<ActivityController>();
    final today = Get.find<AppController>().today;
    final title = TextEditingController(text: old?['title'] as String? ?? '');
    final desc = TextEditingController(text: old?['description'] as String? ?? '');
    final target = TextEditingController(text: '${old?['target'] ?? 5}');
    final days = TextEditingController(text: '30');
    var period = old?['period'] as String? ?? 'daily';
    var link = old?['link'] as String? ?? '';
    final links = act.defs.toList();
    if (link.isNotEmpty && !links.any((d) => d.id == link)) link = '';

    showZSheet(context, (ctx) {
      final z = ctx.z;
      return StatefulBuilder(builder: (ctx, setS) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(old == null ? 'تحدٍّ جديد' : 'تعديل التحدي',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: z.text)),
            const SizedBox(height: 10),
            TextField(
                controller: title,
                maxLength: 60,
                decoration: const InputDecoration(labelText: 'عنوان التحدي', hintText: 'مثال: اقرأ ٥ صفحات')),
            TextField(
                controller: desc,
                maxLength: 200,
                decoration: const InputDecoration(labelText: 'وصف (اختياري)')),
            const SizedBox(height: 6),
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'daily', label: Text('يومي')),
                ButtonSegment(value: 'weekly', label: Text('أسبوعي')),
              ],
              selected: {period},
              onSelectionChanged: (s) => setS(() => period = s.first),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: target,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                        labelText: period == 'daily' ? 'الهدف يومياً' : 'الهدف أسبوعياً'),
                  ),
                ),
                if (old == null) ...[
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: days,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'المدة (أيام)'),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              value: link,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'ربط بعبادة من عباداتي اليومية'),
              items: [
                const DropdownMenuItem(value: '', child: Text('بدون ربط (يحدّث كل عضو تقدّمه يدوياً)')),
                for (final d in links) DropdownMenuItem(value: d.id, child: Text(d.title)),
              ],
              onChanged: (v) => setS(() => link = v ?? ''),
            ),
            const SizedBox(height: 14),
            ElevatedButton(
              onPressed: () async {
                final t = title.text.trim();
                final tg = int.tryParse(normalizeDigits(target.text.trim())) ?? 0;
                final dy = int.tryParse(normalizeDigits(days.text.trim())) ?? 30;
                if (t.isEmpty || tg < 1) {
                  toast('بيانات ناقصة', 'اكتب عنواناً وهدفاً أكبر من صفر.');
                  return;
                }
                Navigator.of(ctx).pop();
                final data = <String, dynamic>{
                  'title': t,
                  'description': desc.text.trim(),
                  'target': tg.clamp(1, 100000),
                  'period': period,
                  'startKey': old?['startKey'] ?? dateKey(today),
                  'endKey': old?['endKey'] ??
                      dateKey(addDays(today, dy.clamp(1, 365) - 1)),
                  if (link.isNotEmpty) 'link': link,
                };
                await _run(c.saveChallenge(gid, old?['id'] as String?, data),
                    old == null ? 'أُضيف التحدي.' : 'عُدّل التحدي.');
              },
              child: Text(old == null ? 'إضافة' : 'حفظ'),
            ),
          ],
        );
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final z = context.z;
    return Obx(() {
      c.version.value;
      final g = c.groups.firstWhereOrNull((e) => e['id'] == gid);
      if (g == null) {
        return Scaffold(
            appBar: AppBar(), body: const Center(child: Text('المجموعة غير متاحة.')));
      }
      final admin = c.isAdminOf(gid);
      final members = c.members[gid] ?? const <Map<String, dynamic>>[];
      final chs = c.challenges[gid] ?? const <Map<String, dynamic>>[];
      final active = chs.where(c.isActive).toList();
      final ended = chs.where((e) => !c.isActive(e)).toList();
      final code = g['code'] as String;

      return Scaffold(
        appBar: AppBar(
          title: Text('${g['icon']} ${g['name']}'),
          actions: [
            PopupMenuButton<String>(
              onSelected: (v) async {
                if (v == 'leave') {
                  if (await confirmDialog('مغادرة المجموعة', 'هل تريد المغادرة؟ يمكنك العودة بالرمز لاحقاً.',
                      okLabel: 'مغادرة')) {
                    final err = await c.leaveGroup(gid);
                    if (err != null) {
                      toast('تعذّر', err);
                    } else {
                      Get.back();
                    }
                  }
                } else if (v == 'delete') {
                  if (await confirmDialog('حذف المجموعة', 'سيُحذف كل شيء للجميع ولا يمكن التراجع.',
                      okLabel: 'حذف')) {
                    final err = await c.deleteGroup(gid);
                    if (err != null) {
                      toast('تعذّر', err);
                    } else {
                      Get.back();
                    }
                  }
                }
              },
              itemBuilder: (_) => [
                if (!admin) const PopupMenuItem(value: 'leave', child: Text('مغادرة المجموعة')),
                if (admin) const PopupMenuItem(value: 'delete', child: Text('حذف المجموعة')),
              ],
            ),
          ],
        ),
        floatingActionButton: admin
            ? FloatingActionButton.extended(
                onPressed: () => _challengeForm(context),
                icon: const Icon(Icons.add_rounded),
                label: const Text('تحدٍّ جديد'),
              )
            : null,
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
          children: [
            // رمز الدعوة
            ZCard(
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('رمز الدعوة', style: TextStyle(color: z.subtext, fontSize: 12.5)),
                        Text(code,
                            textDirection: TextDirection.ltr,
                            style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 1.5,
                                color: z.text)),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'نسخ',
                    icon: const Icon(Icons.copy_rounded),
                    onPressed: () async {
                      await Clipboard.setData(ClipboardData(text: code));
                      toast('تمّ النسخ', 'أرسل الرمز لأصدقائك.');
                    },
                  ),
                  IconButton(
                    tooltip: 'مشاركة',
                    icon: const Icon(Icons.share_rounded),
                    onPressed: () => Share.share(
                        'انضم إلى مجموعتي «${g['name']}» في تطبيق زاد 🌙\nرمز الدعوة: $code'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            _head(z, 'التحديات النشطة'),
            if (active.isEmpty)
              Text(admin ? 'اضغط «تحدٍّ جديد» لإضافة أول تحدٍّ.' : 'لا توجد تحديات نشطة الآن.',
                  style: TextStyle(color: z.subtext)),
            for (final ch in active) _challengeCard(context, z, g, ch, members, admin, true),
            if (ended.isNotEmpty) ...[
              _head(z, 'تحديات منتهية'),
              for (final ch in ended) _challengeCard(context, z, g, ch, members, admin, false),
            ],
            const SizedBox(height: 8),
            _head(z, 'الأعضاء (${ar(members.length)})'),
            for (final m in members)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: IconBubble(m['avatar'] as String, size: 38),
                title: Text(m['name'] as String,
                    style: TextStyle(fontWeight: FontWeight.w700, color: z.text)),
                subtitle: m['uid'] == g['adminId'] ? const Text('مشرف') : null,
                trailing: admin && m['uid'] != c.uid
                    ? IconButton(
                        tooltip: 'إزالة',
                        icon: const Icon(Icons.person_remove_rounded),
                        onPressed: () async {
                          if (await confirmDialog('إزالة عضو', 'إزالة ${m['name']} من المجموعة؟',
                              okLabel: 'إزالة')) {
                            await _run(c.removeMember(gid, m['uid'] as String), 'أُزيل العضو.');
                          }
                        },
                      )
                    : null,
              ),
          ],
        ),
      );
    });
  }

  Widget _head(ZColors z, String t) => Padding(
        padding: const EdgeInsets.fromLTRB(2, 6, 2, 8),
        child: Text(t, style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w900, color: z.text)),
      );

  Widget _challengeCard(BuildContext context, ZColors z, Map<String, dynamic> g,
      Map<String, dynamic> ch, List<Map<String, dynamic>> members, bool admin, bool active) {
    final target = ch['target'] as int;
    final linked = c.isLinked(ch);
    final mine = c.myCount(gid, ch);
    final weekly = ch['period'] == 'weekly';
    // رتّب: أنا أولاً ثم الباقي بالأسماء
    final list = [...members]..sort((a, b) {
        if (a['uid'] == c.uid) return -1;
        if (b['uid'] == c.uid) return 1;
        return (a['name'] as String).compareTo(b['name'] as String);
      });

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Opacity(
        opacity: active ? 1 : 0.65,
        child: ZCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(ch['title'] as String,
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: z.text)),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                        color: z.primary.withOpacity(0.14), borderRadius: BorderRadius.circular(10)),
                    child: Text(weekly ? 'أسبوعي' : 'يومي',
                        style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: z.primary)),
                  ),
                  if (admin)
                    PopupMenuButton<String>(
                      onSelected: (v) async {
                        if (v == 'edit') {
                          _challengeForm(context, old: ch);
                        } else if (await confirmDialog('حذف التحدي', 'سيُحذف التحدي وتقدّم الجميع فيه.',
                            okLabel: 'حذف')) {
                          await _run(c.deleteChallenge(gid, ch['id'] as String), 'حُذف التحدي.');
                        }
                      },
                      itemBuilder: (_) => const [
                        PopupMenuItem(value: 'edit', child: Text('تعديل')),
                        PopupMenuItem(value: 'del', child: Text('حذف')),
                      ],
                    ),
                ],
              ),
              if ((ch['description'] as String).isNotEmpty)
                Text(ch['description'] as String,
                    style: TextStyle(color: z.subtext, height: 1.5, fontSize: 13)),
              const SizedBox(height: 4),
              Text(
                  'الهدف: ${ar(target)} ${weekly ? 'في الأسبوع' : 'في اليوم'} • حتى ${ch['endKey']}',
                  style: TextStyle(color: z.subtext, fontSize: 12)),
              const SizedBox(height: 10),
              // تحديث تقدّمي
              if (active)
                Row(
                  children: [
                    if (linked)
                      Expanded(
                        child: Text('يُحدَّث تلقائياً من عباداتك اليومية: ${ar(mine)} / ${ar(target)}',
                            style: TextStyle(fontSize: 13, color: z.text, fontWeight: FontWeight.w700)),
                      )
                    else ...[
                      IconButton.outlined(
                          onPressed: mine > 0 ? () => c.bump(gid, ch, -1) : null,
                          icon: const Icon(Icons.remove_rounded)),
                      Expanded(
                        child: Text('${ar(mine)} / ${ar(target)}',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: z.text)),
                      ),
                      IconButton.filled(
                          onPressed: () => c.bump(gid, ch, 1), icon: const Icon(Icons.add_rounded)),
                    ],
                  ],
                ),
              const Divider(height: 22),
              for (final m in list) _memberRow(z, ch, m, target),
            ],
          ),
        ),
      ),
    );
  }

  Widget _memberRow(ZColors z, Map<String, dynamic> ch, Map<String, dynamic> m, int target) {
    final n = c.countOf(gid, ch, m['uid'] as String);
    final done = n >= target;
    final me = m['uid'] == c.uid;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          SizedBox(
            width: 92,
            child: Text(me ? 'أنت' : m['name'] as String,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    fontWeight: me ? FontWeight.w900 : FontWeight.w600, color: z.text, fontSize: 13.5)),
          ),
          Expanded(
              child: ZProgressBar((n / target).clamp(0.0, 1.0),
                  color: done ? AppColors.gold : null)),
          const SizedBox(width: 8),
          Text('${ar(n)}/${ar(target)}',
              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: z.subtext)),
          SizedBox(
              width: 24,
              child: done
                  ? const Icon(Icons.check_circle_rounded, size: 18, color: AppColors.gold)
                  : null),
        ],
      ),
    );
  }
}
