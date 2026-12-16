import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';

import '../controllers/app_controller.dart';
import '../controllers/friends_controller.dart';
import '../core/theme.dart';
import '../core/ui_helpers.dart';
import '../core/utils.dart';
import '../widgets/common.dart';
import 'profile_screen.dart' show kAvatars;

String _ago(DateTime? t) {
  if (t == null) return 'لم تتم بعد';
  final d = DateTime.now().difference(t);
  if (d.inMinutes < 1) return 'الآن';
  if (d.inMinutes < 60) return 'منذ ${ar(d.inMinutes)} دقيقة';
  if (d.inHours < 24) return 'منذ ${ar(d.inHours)} ساعة';
  return 'منذ ${ar(d.inDays)} يوم';
}

/// «رفقاء الرحلة»: شاهد تقدّم أصدقائك اليومي وشجّعهم.
class FriendsScreen extends StatefulWidget {
  const FriendsScreen({super.key});

  @override
  State<FriendsScreen> createState() => _FriendsScreenState();
}

class _FriendsScreenState extends State<FriendsScreen> {
  final c = Get.find<FriendsController>();
  final app = Get.find<AppController>();
  final _code = TextEditingController();
  bool _showQr = false;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final z = context.z;
    return Scaffold(
      appBar: AppBar(title: const Text('رفقاء الرحلة')),
      body: RefreshIndicator(
        onRefresh: c.refreshNow,
        child: Obx(() {
          return ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 40),
            children: [
              _statusBanner(z),
              _profileCard(context, z),
              if (c.status.value != FriendsStatus.notConfigured) ...[
                _addCard(z),
                if (c.requests.isNotEmpty) ...[
                  const SectionTitle('طلبات الصداقة', icon: Icons.mark_email_unread_outlined),
                  for (final r in c.requests) _requestTile(r, z),
                ],
                SectionTitle('رفقائي (${ar(c.friends.length)})', icon: Icons.groups_rounded),
                if (c.friends.isEmpty)
                  ZCard(
                    child: Column(
                      children: [
                        Icon(Icons.group_add_rounded, size: 40, color: z.subtext),
                        const SizedBox(height: 8),
                        Text('لا يوجد رفقاء بعد. شارك كودك مع صديق أو أضف كوده لتتشاركا الأجر بإذن الله.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: z.subtext, height: 1.6)),
                      ],
                    ),
                  )
                else
                  for (final f in c.friends) _FriendCard(f),
              ],
            ],
          );
        }),
      ),
    );
  }

  // ───── شريط الحالة ─────
  Widget _statusBanner(ZColors z) {
    String? text;
    IconData icon = Icons.info_outline_rounded;
    Color color = z.subtext;
    switch (c.status.value) {
      case FriendsStatus.notConfigured:
        text = 'الميزة غير مفعّلة بعد: يلزم ضبط إعدادات Firebase (راجع ملف FRIENDS_SETUP.md). بقية التطبيق يعمل طبيعياً.';
        break;
      case FriendsStatus.connecting:
        text = 'جارٍ الاتصال...';
        icon = Icons.sync_rounded;
        break;
      case FriendsStatus.offline:
        text = 'أنت غير متصل. تظهر آخر بيانات تمت مزامنتها، وتُرفع تقدّمك عند عودة الإنترنت.';
        icon = Icons.cloud_off_rounded;
        color = AppColors.gold;
        break;
      case FriendsStatus.error:
        text = c.errorText.value.isEmpty ? 'تعذّر الاتصال بالخادم.' : c.errorText.value;
        icon = Icons.error_outline_rounded;
        color = AppColors.gold;
        break;
      case FriendsStatus.ready:
        if (!c.online.value) {
          text = 'أنت غير متصل. تظهر آخر بيانات تمت مزامنتها.';
          icon = Icons.cloud_off_rounded;
          color = AppColors.gold;
        } else if (c.dirty.value || c.syncing.value) {
          text = 'تقدّمك قيد المزامنة...';
          icon = Icons.cloud_upload_outlined;
          color = AppColors.gold;
        }
        break;
    }
    final last = c.lastSync.value;
    return Column(
      children: [
        if (text != null)
          Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                Icon(icon, color: color, size: 20),
                const SizedBox(width: 10),
                Expanded(child: Text(text, style: TextStyle(fontSize: 12.5, height: 1.5, color: z.text))),
              ],
            ),
          ),
        if (c.status.value == FriendsStatus.ready)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text('آخر مزامنة: ${_ago(last)}',
                textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: z.subtext)),
          ),
      ],
    );
  }

  // ───── ملفي ─────
  Widget _profileCard(BuildContext context, ZColors z) {
    final code = c.myCode.value;
    return ZCard(
      child: Column(
        children: [
          Row(
            children: [
              IconBubble(app.avatar.value, size: 54, active: true),
              const SizedBox(width: 12),
              Expanded(
                child: Text(c.displayName,
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: z.text)),
              ),
              IconButton(
                tooltip: 'تعديل الاسم والصورة',
                onPressed: () => _editProfile(context),
                icon: Icon(Icons.edit_outlined, color: z.subtext),
              ),
            ],
          ),
          if (code.isNotEmpty) ...[
            const Divider(height: 24),
            Text('كود الصداقة', style: TextStyle(fontSize: 12.5, color: z.subtext)),
            const SizedBox(height: 4),
            SelectableText(code,
                textDirection: TextDirection.ltr,
                style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 2,
                    color: AppColors.gold)),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                OutlinedButton.icon(
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(text: code));
                    toast('تم النسخ', 'نُسخ كود الصداقة.');
                  },
                  icon: const Icon(Icons.copy_rounded, size: 18),
                  label: const Text('نسخ'),
                ),
                ElevatedButton.icon(
                  onPressed: () => Share.share(
                      'انضم إليّ في «رفقاء الرحلة» على تطبيق زاد 🌙\nكود الصداقة: $code'),
                  icon: const Icon(Icons.share_rounded, size: 18),
                  label: const Text('دعوة صديق'),
                ),
                OutlinedButton.icon(
                  onPressed: () => setState(() => _showQr = !_showQr),
                  icon: const Icon(Icons.qr_code_2_rounded, size: 18),
                  label: Text(_showQr ? 'إخفاء QR' : 'عرض QR'),
                ),
              ],
            ),
            if (_showQr)
              Padding(
                padding: const EdgeInsets.only(top: 14),
                child: Container(
                  padding: const EdgeInsets.all(10),
                  color: Colors.white,
                  child: QrImageView(data: 'zad://friend/$code', size: 170),
                ),
              ),
          ] else if (c.status.value == FriendsStatus.ready || c.status.value == FriendsStatus.connecting)
            const Padding(
              padding: EdgeInsets.only(top: 12),
              child: LinearProgressIndicator(),
            ),
        ],
      ),
    );
  }

  Widget _addCard(ZColors z) {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: ZCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('أضف صديقاً',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: z.text)),
            const SizedBox(height: 10),
            TextField(
              controller: _code,
              textDirection: TextDirection.ltr,
              textCapitalization: TextCapitalization.characters,
              decoration: zInput('كود الصداقة', hint: 'ZAD-12345').copyWith(
                suffixIcon: IconButton(
                  tooltip: 'لصق',
                  icon: const Icon(Icons.paste_rounded),
                  onPressed: () async {
                    final d = await Clipboard.getData(Clipboard.kTextPlain);
                    if (d?.text != null) _code.text = d!.text!;
                  },
                ),
              ),
            ),
            const SizedBox(height: 10),
            ElevatedButton.icon(
              onPressed: c.busy.value
                  ? null
                  : () async {
                      final msg = await c.addByCode(_code.text);
                      if (msg.startsWith('تم إرسال') || msg.startsWith('كان قد')) _code.clear();
                      toast('أضف صديقاً', msg);
                    },
              icon: c.busy.value
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.person_add_alt_1_rounded),
              label: const Text('إرسال طلب صداقة'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _requestTile(FriendRequestInfo r, ZColors z) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: ZCard(
        child: Row(
          children: [
            IconBubble(r.avatar, size: 42),
            const SizedBox(width: 10),
            Expanded(
              child: Text(r.name,
                  style: TextStyle(fontWeight: FontWeight.w800, color: z.text, fontSize: 15)),
            ),
            IconButton(
              tooltip: 'رفض',
              onPressed: () => c.reject(r),
              icon: const Icon(Icons.close_rounded, color: Colors.redAccent),
            ),
            IconButton(
              tooltip: 'قبول',
              onPressed: () => c.accept(r),
              icon: Icon(Icons.check_circle_rounded, color: z.primary),
            ),
          ],
        ),
      ),
    );
  }

  void _editProfile(BuildContext context) {
    final ctrl = TextEditingController(text: app.userName.value);
    showZSheet(context, (ctx) {
      final z = ctx.z;
      return Obx(() => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('اسمك وصورتك لدى رفقائك',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: z.text)),
              const SizedBox(height: 14),
              TextField(controller: ctrl, maxLength: 30, decoration: zInput('اسمك')),
              Wrap(
                spacing: 12,
                runSpacing: 10,
                children: [
                  for (final k in kAvatars)
                    GestureDetector(
                      onTap: () => app.setAvatar(k),
                      child: Container(
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                              color: app.avatar.value == k ? AppColors.gold : Colors.transparent,
                              width: 2.4),
                        ),
                        child: IconBubble(k, size: 48),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () {
                  app.setName(ctrl.text);
                  Navigator.of(ctx).pop();
                },
                child: const Text('حفظ'),
              ),
            ],
          ));
    });
  }
}

class _FriendCard extends StatelessWidget {
  final FriendInfo f;
  const _FriendCard(this.f);

  @override
  Widget build(BuildContext context) {
    final c = Get.find<FriendsController>();
    final z = context.z;
    final today = Get.find<AppController>().todayKey.value;
    final isToday = f.date == today;
    final pct = isToday ? f.percent : 0;
    final synced = f.syncedAtMs == 0 ? null : DateTime.fromMillisecondsSinceEpoch(f.syncedAtMs);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: ZCard(
        borderColor: pct >= 100 ? AppColors.gold : null,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                IconBubble(f.avatar, size: 46, active: pct >= 100),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(f.name,
                      style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: z.text)),
                ),
                PopupMenuButton<String>(
                  icon: Icon(Icons.more_vert, color: z.subtext),
                  onSelected: (v) async {
                    if (v == 'hide') {
                      c.setHiddenFrom(f, !c.hiddenFrom.contains(f.uid));
                    } else if (v == 'remove') {
                      final ok = await confirmDialog(
                          'إزالة صديق', 'هل تريد إزالة ${f.name} من رفقائك؟ لن يرى أي منكما تقدّم الآخر.',
                          okLabel: 'إزالة');
                      if (ok) c.removeFriend(f);
                    }
                  },
                  itemBuilder: (_) => [
                    PopupMenuItem(
                        value: 'hide',
                        child: Text(c.hiddenFrom.contains(f.uid)
                            ? 'إظهار تقدّمي لهذا الصديق'
                            : 'إخفاء تقدّمي عن هذا الصديق')),
                    const PopupMenuItem(value: 'remove', child: Text('إزالة من الرفقاء')),
                  ],
                ),
              ],
            ),
            if (c.hiddenFrom.contains(f.uid))
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Row(
                  children: [
                    Icon(Icons.visibility_off_rounded, size: 15, color: z.gold),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text('تقدّمك مخفي عن ${f.name}',
                          style: TextStyle(fontSize: 12, color: z.subtext)),
                    ),
                  ],
                ),
              ),
            if (f.hidden) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(Icons.lock_outline_rounded, size: 18, color: z.subtext),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text('أخفى ${f.name} تقدّمه عنك. يمكنك تشجيعه مع ذلك.',
                        style: TextStyle(fontSize: 13, color: z.subtext, height: 1.5)),
                  ),
                ],
              ),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: TextButton.icon(
                  onPressed: c.online.value ? () => c.cheer(f) : null,
                  icon: const Icon(Icons.favorite_rounded, size: 18, color: Colors.redAccent),
                  label: Text(c.cheeredToday(f.uid) ? 'وصل تشجيعك' : 'شجع صديقك ❤️'),
                ),
              ),
            ] else ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Text('تقدّم اليوم', style: TextStyle(fontSize: 12.5, color: z.subtext)),
                const Spacer(),
                Text('${ar(pct)}٪',
                    style: TextStyle(fontWeight: FontWeight.w900, color: z.text)),
              ],
            ),
            const SizedBox(height: 6),
            ZProgressBar(pct / 100, height: 9, color: pct >= 100 ? AppColors.gold : null),
            const SizedBox(height: 10),
            if (!isToday)
              Text(
                f.date.isEmpty ? 'لم يبدأ مشاركة تقدّمه بعد.' : 'لم يسجّل شيئاً اليوم بعد.',
                style: TextStyle(fontSize: 12.5, color: z.subtext),
              )
            else
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final t in f.tasks) _TaskChip(t),
                ],
              ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                ZChip('${ar(f.streak)} ${f.streak == 1 ? 'يوم' : 'أيام'} استمرار',
                    icon: Icons.local_fire_department_rounded),
                ZChip('${ar(f.points)} نقطة', icon: Icons.stars_rounded, color: AppColors.gold),
                ZChip('${ar(isToday ? f.quranToday : 0)} صفحة قرآن اليوم',
                    icon: Icons.menu_book_rounded, color: AppColors.emerald),
                ZChip('${ar(f.quranTotal)} صفحة إجمالي القرآن',
                    icon: Icons.auto_stories_rounded, color: AppColors.emerald),
                if (isToday && f.total > 0)
                  ZChip('${ar(f.completed)}/${ar(f.total)} عبادات', icon: Icons.task_alt_rounded),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(Icons.sync_rounded, size: 14, color: z.subtext),
                const SizedBox(width: 4),
                Text('آخر مزامنة: ${_ago(synced)}',
                    style: TextStyle(fontSize: 11.5, color: z.subtext)),
                const Spacer(),
                TextButton.icon(
                  onPressed: c.online.value ? () => c.cheer(f) : null,
                  icon: const Icon(Icons.favorite_rounded, size: 18, color: Colors.redAccent),
                  label: Text(c.cheeredToday(f.uid) ? 'وصل تشجيعك' : 'شجع صديقك ❤️'),
                ),
              ],
            ),
            ],
          ],
        ),
      ),
    );
  }
}

class _TaskChip extends StatelessWidget {
  final FriendTask t;
  const _TaskChip(this.t);

  @override
  Widget build(BuildContext context) {
    final z = context.z;
    final counter = t.target > 1;
    final label = t.done && !counter
        ? '${t.title}: تم'
        : counter
            ? '${t.title}: ${ar(t.count)}/${ar(t.target)}'
            : '${t.title}: لم يتم';
    final color = t.done ? z.primary : z.subtext;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(t.done ? Icons.check_circle_rounded : Icons.radio_button_unchecked, size: 14, color: color),
          const SizedBox(width: 4),
          Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: color)),
        ],
      ),
    );
  }
}
