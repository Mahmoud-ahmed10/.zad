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

/// لون ثابت لكل عضو (يُحسب من ترتيب المعرّفات فيظهر نفس اللون عند الجميع)
const List<Color> kMemberColors = [
  Color(0xFF0F6B53), // زمردي
  Color(0xFFC9A24B), // ذهبي
  Color(0xFF2E86C1), // أزرق
  Color(0xFFC0392B), // أحمر
  Color(0xFF8E44AD), // بنفسجي
  Color(0xFFE67E22), // برتقالي
  Color(0xFF16A085), // فيروزي
  Color(0xFFD81B60), // وردي
];

Color memberColor(String uid, List<Map<String, dynamic>> members) {
  final ids = members.map((m) => m['uid'] as String).toList()..sort();
  final i = ids.indexOf(uid);
  return kMemberColors[(i < 0 ? 0 : i) % kMemberColors.length];
}

/// دائرة العضو: الحرف الأول من اسمه بلونه
class MemberDot extends StatelessWidget {
  final String name;
  final Color color;
  final double size;
  const MemberDot(this.name, this.color, {super.key, this.size = 34});

  @override
  Widget build(BuildContext context) {
    final t = name.trim().isEmpty ? '؟' : name.trim().characters.first;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      child: Text(t,
          style: TextStyle(
              color: Colors.white, fontWeight: FontWeight.w900, fontSize: size * 0.46)),
    );
  }
}

/// اسم العضو كاملاً داخل حبة بلونه
class MemberChip extends StatelessWidget {
  final String name;
  final Color color;
  final double fontSize;
  const MemberChip(this.name, this.color, {super.key, this.fontSize = 13});

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 150),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(14)),
      child: Text(name.trim().isEmpty ? 'عضو' : name.trim(),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: fontSize)),
    );
  }
}

class _ColorBar extends StatelessWidget {
  final double value;
  final Color color;
  const _ColorBar(this.value, this.color);

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: value.clamp(0.0, 1.0)),
      duration: const Duration(milliseconds: 450),
      curve: Curves.easeOut,
      builder: (_, v, __) => ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Stack(children: [
          Container(height: 12, color: color.withOpacity(0.15)),
          FractionallySizedBox(
              widthFactor: v, child: Container(height: 12, color: color)),
        ]),
      ),
    );
  }
}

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
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                      gradient: const LinearGradient(colors: [AppColors.emerald, AppColors.darkGreen]),
                      borderRadius: BorderRadius.circular(14)),
                  child: const Icon(Icons.flag_rounded, color: AppColors.gold),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(old == null ? 'تحدٍّ جديد للمجموعة' : 'تعديل التحدي',
                      style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900, color: z.text)),
                ),
              ],
            ),
            const SizedBox(height: 14),
            _formCard(z, [
              TextField(
                  controller: title,
                  maxLength: 60,
                  decoration: const InputDecoration(
                      labelText: 'عنوان التحدي',
                      hintText: 'مثال: اقرأ ٥ صفحات',
                      counterText: '')),
              const SizedBox(height: 10),
              TextField(
                  controller: desc,
                  maxLength: 200,
                  maxLines: 2,
                  decoration: const InputDecoration(labelText: 'وصف (اختياري)', counterText: '')),
            ]),
            const SizedBox(height: 10),
            _formCard(z, [
              _label(z, 'نوع التحدي'),
              Row(
                children: [
                  for (final e in const [('daily', 'يومي', Icons.today_rounded), ('weekly', 'أسبوعي', Icons.date_range_rounded)])
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsetsDirectional.only(end: 8),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(14),
                          onTap: () => setS(() => period = e.$1),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            decoration: BoxDecoration(
                              color: period == e.$1 ? z.primary.withOpacity(0.14) : z.cardAlt,
                              border: Border.all(
                                  color: period == e.$1 ? z.primary : Colors.transparent, width: 2),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(e.$3, size: 20, color: period == e.$1 ? z.primary : z.subtext),
                                const SizedBox(width: 6),
                                Text(e.$2,
                                    style: TextStyle(
                                        fontWeight: FontWeight.w800,
                                        color: period == e.$1 ? z.primary : z.subtext)),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              _label(z, period == 'daily' ? 'الهدف في اليوم' : 'الهدف في الأسبوع'),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton.filledTonal(
                    onPressed: () {
                      final v = int.tryParse(normalizeDigits(target.text.trim())) ?? 1;
                      setS(() => target.text = '${(v - 1).clamp(1, 100000)}');
                    },
                    icon: const Icon(Icons.remove_rounded),
                  ),
                  SizedBox(
                    width: 110,
                    child: TextField(
                      controller: target,
                      textAlign: TextAlign.center,
                      keyboardType: TextInputType.number,
                      style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900),
                      decoration: const InputDecoration(border: InputBorder.none),
                    ),
                  ),
                  IconButton.filled(
                    onPressed: () {
                      final v = int.tryParse(normalizeDigits(target.text.trim())) ?? 0;
                      setS(() => target.text = '${(v + 1).clamp(1, 100000)}');
                    },
                    icon: const Icon(Icons.add_rounded),
                  ),
                ],
              ),
              if (old == null) ...[
                const SizedBox(height: 10),
                _label(z, 'مدة التحدي'),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final d in const [1, 3, 7, 14, 21, 30, 60, 90])
                      ChoiceChip(
                        label: Text(d == 1 ? 'يوم واحد' : '${ar(d)} يوم'),
                        selected: normalizeDigits(days.text.trim()) == '$d',
                        onSelected: (_) => setS(() => days.text = '$d'),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Text('أو اكتب عدداً آخر:',
                        style: TextStyle(fontSize: 13, color: z.subtext)),
                    const SizedBox(width: 10),
                    SizedBox(
                      width: 90,
                      child: TextField(
                        controller: days,
                        textAlign: TextAlign.center,
                        keyboardType: TextInputType.number,
                        onChanged: (_) => setS(() {}),
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
                        decoration: const InputDecoration(isDense: true, suffixText: 'يوم'),
                      ),
                    ),
                  ],
                ),
              ],
            ]),
            const SizedBox(height: 10),
            _formCard(z, [
              Row(
                children: [
                  Icon(Icons.link_rounded, size: 20, color: z.primary),
                  const SizedBox(width: 6),
                  Expanded(child: _label(z, 'ربط بعبادة من عباداتي اليومية', pad: false)),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                'عند الربط يتحدّث تقدّم كل عضو تلقائياً من عبادته اليومية، ويقف عند الهدف.',
                style: TextStyle(fontSize: 12.5, height: 1.5, color: z.subtext),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _linkChip(z, 'بدون ربط', Icons.touch_app_rounded, link.isEmpty,
                      () => setS(() => link = '')),
                  for (final d in links)
                    _linkChip(z, d.title, null, link == d.id, () => setS(() => link = d.id),
                        iconKey: d.icon),
                ],
              ),
              if (link.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text('بدون ربط: يضغط كل عضو + لتحديث تقدّمه بنفسه.',
                      style: TextStyle(fontSize: 12.5, color: z.subtext)),
                ),
            ]),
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

  Widget _formCard(ZColors z, List<Widget> children) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: z.card,
          border: Border.all(color: z.border),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
      );

  Widget _label(ZColors z, String t, {bool pad = true}) => Padding(
        padding: EdgeInsets.only(bottom: pad ? 8 : 0),
        child: Text(t, style: TextStyle(fontWeight: FontWeight.w800, color: z.text, fontSize: 14)),
      );

  Widget _linkChip(ZColors z, String t, IconData? icon, bool on, VoidCallback tap,
      {String? iconKey}) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: tap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: on ? z.primary.withOpacity(0.14) : z.cardAlt,
          border: Border.all(color: on ? z.primary : Colors.transparent, width: 2),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (iconKey != null)
              IconBubble(iconKey, size: 26)
            else if (icon != null)
              Icon(icon, size: 20, color: on ? z.primary : z.subtext),
            const SizedBox(width: 6),
            Text(t,
                style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: on ? z.primary : z.text)),
            if (on) ...[
              const SizedBox(width: 4),
              Icon(Icons.check_circle_rounded, size: 16, color: z.primary),
            ],
          ],
        ),
      ),
    );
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
            // رأس المجموعة
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                    colors: [Color(0xFF1E8A6C), Color(0xFF0A3D31)],
                    begin: Alignment.topRight,
                    end: Alignment.bottomLeft),
                borderRadius: BorderRadius.circular(26),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 62,
                        height: 62,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.14),
                            borderRadius: BorderRadius.circular(20)),
                        child: Text(g['icon'] as String, style: const TextStyle(fontSize: 34)),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(g['name'] as String,
                                style: const TextStyle(
                                    fontSize: 21, fontWeight: FontWeight.w900, color: Colors.white)),
                            const SizedBox(height: 4),
                            Text(
                                '${ar(members.length)} أعضاء • ${ar(active.length)} تحديات نشطة',
                                style: const TextStyle(color: Color(0xFFE6D3A3), fontSize: 13)),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final m in members)
                        MemberChip(m['name'] as String, memberColor(m['uid'] as String, members)),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(16)),
                    child: Row(
                      children: [
                        const Icon(Icons.vpn_key_rounded, color: Color(0xFFE6D3A3), size: 18),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(code,
                              textDirection: TextDirection.ltr,
                              textAlign: TextAlign.start,
                              style: const TextStyle(
                                  fontSize: 19,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 1.5,
                                  color: Colors.white)),
                        ),
                        IconButton(
                          tooltip: 'نسخ',
                          visualDensity: VisualDensity.compact,
                          icon: const Icon(Icons.copy_rounded, color: Colors.white, size: 20),
                          onPressed: () async {
                            await Clipboard.setData(ClipboardData(text: code));
                            toast('تمّ النسخ', 'أرسل الرمز لأصدقائك.');
                          },
                        ),
                        IconButton(
                          tooltip: 'مشاركة',
                          visualDensity: VisualDensity.compact,
                          icon: const Icon(Icons.share_rounded, color: Colors.white, size: 20),
                          onPressed: () => Share.share(
                              'انضم إلى مجموعتي «${g['name']}» في تطبيق زاد 🌙\nرمز الدعوة: $code'),
                        ),
                      ],
                    ),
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
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: ZCard(
                  child: Row(
                    children: [
                      Container(
                        width: 6,
                        height: 38,
                        decoration: BoxDecoration(
                            color: memberColor(m['uid'] as String, members),
                            borderRadius: BorderRadius.circular(4)),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(m['uid'] == c.uid ? '${m['name']} (أنت)' : m['name'] as String,
                                style: TextStyle(
                                    fontWeight: FontWeight.w800, color: z.text, fontSize: 15)),
                            if (m['uid'] == g['adminId'])
                              Text('مشرف المجموعة',
                                  style: TextStyle(color: z.gold, fontSize: 12.5)),
                          ],
                        ),
                      ),
                      if (admin && m['uid'] != c.uid)
                        IconButton(
                          tooltip: 'إزالة',
                          icon: const Icon(Icons.person_remove_rounded),
                          onPressed: () async {
                            if (await confirmDialog('إزالة عضو', 'إزالة ${m['name']} من المجموعة؟',
                                okLabel: 'إزالة')) {
                              await _run(c.removeMember(gid, m['uid'] as String), 'أُزيل العضو.');
                            }
                          },
                        ),
                    ],
                  ),
                ),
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
      Map<String, dynamic> ch, List<Map<String, dynamic>> members, bool admin, bool active_) {
    final target = ch['target'] as int;
    final linked = c.isLinked(ch);
    final mine = c.myCount(gid, ch);
    final weekly = ch['period'] == 'weekly';
    final myColor = memberColor(c.uid ?? '', members);
    // رتّب: أنا أولاً ثم الباقي بالأسماء
    final list = [...members]..sort((a, b) {
        if (a['uid'] == c.uid) return -1;
        if (b['uid'] == c.uid) return 1;
        return (a['name'] as String).compareTo(b['name'] as String);
      });
    final doneCount =
        members.where((m) => c.countOf(gid, ch, m['uid'] as String) >= target).length;

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Opacity(
        opacity: active_ ? 1 : 0.65,
        child: ZCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(ch['title'] as String,
                        style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: z.text)),
                  ),
                  if (admin)
                    PopupMenuButton<String>(
                      padding: EdgeInsets.zero,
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
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  _tag(z, weekly ? 'أسبوعي' : 'يومي', z.primary),
                  _tag(z, 'الهدف ${ar(target)}', z.gold),
                  _tag(z, 'حتى ${ch['endKey']}', z.subtext),
                  if (linked) _tag(z, 'مربوط بعبادتك', const Color(0xFF2E86C1)),
                  _tag(z, '${ar(doneCount)}/${ar(members.length)} أكملوا',
                      doneCount == members.length && members.isNotEmpty
                          ? const Color(0xFF2E7D32)
                          : z.subtext),
                ],
              ),
              if (active_) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  decoration: BoxDecoration(
                      color: myColor.withOpacity(0.10),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: myColor.withOpacity(0.35))),
                  child: Row(
                    children: [
                      if (!linked)
                        IconButton.outlined(
                            style: IconButton.styleFrom(foregroundColor: myColor),
                            onPressed: mine > 0 ? () => c.bump(gid, ch, -1) : null,
                            icon: const Icon(Icons.remove_rounded)),
                      Expanded(
                        child: Column(
                          children: [
                            Text('${ar(mine)} / ${ar(target)}',
                                style: TextStyle(
                                    fontSize: 22, fontWeight: FontWeight.w900, color: myColor)),
                            if (linked)
                              Text('يتحدّث تلقائياً من عباداتك',
                                  style: TextStyle(fontSize: 12, color: z.subtext)),
                          ],
                        ),
                      ),
                      if (!linked)
                        IconButton.filled(
                            style: IconButton.styleFrom(backgroundColor: myColor),
                            onPressed: mine < target ? () => c.bump(gid, ch, 1) : null,
                            icon: const Icon(Icons.add_rounded)),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 10),
              for (final m in list) _memberRow(z, ch, m, target, members),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tag(ZColors z, String t, Color color) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
            color: color.withOpacity(0.12), borderRadius: BorderRadius.circular(10)),
        child: Text(t, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: color)),
      );

  Widget _memberRow(ZColors z, Map<String, dynamic> ch, Map<String, dynamic> m, int target,
      List<Map<String, dynamic>> members) {
    final n = c.countOf(gid, ch, m['uid'] as String);
    final done = n >= target;
    final me = m['uid'] == c.uid;
    final color = memberColor(m['uid'] as String, members);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Container(
            width: 5,
            height: 34,
            decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(4)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(me ? '${m['name']} (أنت)' : m['name'] as String,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              fontWeight: me ? FontWeight.w900 : FontWeight.w800,
                              color: color,
                              fontSize: 14.5)),
                    ),
                    Text('${ar(n)}/${ar(target)}',
                        style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: color)),
                    if (done) ...[
                      const SizedBox(width: 4),
                      Icon(Icons.check_circle_rounded, size: 18, color: color),
                    ],
                  ],
                ),
                const SizedBox(height: 4),
                _ColorBar(n / target, color),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
