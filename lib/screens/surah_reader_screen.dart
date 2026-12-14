import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:quran/quran.dart' as quran;

import '../controllers/quran_controller.dart';
import '../controllers/reader_controller.dart';
import '../core/theme.dart';
import '../core/ui_helpers.dart';
import '../core/utils.dart';
import '../widgets/common.dart';

/// قراءة سورة: نص الآيات بالرسم العثماني، علامة متابعة، حجم خط، وتسجيل القراءة في الورد.
class SurahReaderScreen extends StatefulWidget {
  final int surah;
  final int? ayah;
  const SurahReaderScreen({super.key, required this.surah, this.ayah});

  @override
  State<SurahReaderScreen> createState() => _SurahReaderScreenState();
}

class _SurahReaderScreenState extends State<SurahReaderScreen> {
  final reader = Get.find<QuranReaderController>();
  final _scroll = ScrollController();
  final List<GlobalKey> _keys = [];
  final List<TapGestureRecognizer> _taps = [];

  late final int _count = quran.getVerseCount(widget.surah);
  late final String _name = quran.getSurahNameArabic(widget.surah);

  /// تقسيم آيات السورة حسب صفحات المصحف: كل مجموعة = صفحة
  late final List<_PageGroup> _groups = _buildGroups();

  List<_PageGroup> _buildGroups() {
    final out = <_PageGroup>[];
    for (var v = 1; v <= _count; v++) {
      final pg = quran.getPageNumber(widget.surah, v);
      if (out.isNotEmpty && out.last.page == pg) {
        out.last.to = v;
      } else {
        out.add(_PageGroup(pg, v, v));
      }
    }
    return out;
  }

  @override
  void initState() {
    super.initState();
    for (var i = 0; i < _groups.length; i++) {
      _keys.add(GlobalKey());
    }
    for (var v = 1; v <= _count; v++) {
      final verse = v;
      _taps.add(TapGestureRecognizer()..onTap = () => _verseMenu(verse));
    }
    final target = widget.ayah;
    if (target != null && target > 1) {
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        await Future<void>.delayed(const Duration(milliseconds: 250));
        final idx = _groups.indexWhere((g) => target >= g.from && target <= g.to).clamp(0, _groups.length - 1);
        final ctx = _keys[idx].currentContext;
        if (ctx != null && mounted) {
          Scrollable.ensureVisible(ctx,
              duration: const Duration(milliseconds: 450), alignment: 0.05, curve: Curves.easeOut);
        }
      });
    }
  }

  @override
  void dispose() {
    for (final t in _taps) {
      t.dispose();
    }
    _scroll.dispose();
    super.dispose();
  }

  // ───────── قائمة الآية ─────────
  void _verseMenu(int verse) {
    final text = quran.getVerse(widget.surah, verse);
    showZSheet(context, (ctx) {
      final z = ctx.z;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('سورة $_name — الآية ${ar(verse)}',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: z.text)),
          const SizedBox(height: 10),
          ListTile(
            leading: const Icon(Icons.bookmark_add_outlined, color: AppColors.gold),
            title: const Text('علّم هنا (متابعة القراءة)'),
            onTap: () {
              reader.setMark(widget.surah, verse);
              Navigator.of(ctx).pop();
              toast('تمّ', 'سيُفتح المصحف من هنا في المرة القادمة.');
            },
          ),
          ListTile(
            leading: Icon(Icons.copy_rounded, color: z.primary),
            title: const Text('نسخ الآية'),
            onTap: () async {
              await Clipboard.setData(
                  ClipboardData(text: '$text ﴿$_name: ${ar(verse)}﴾'));
              if (ctx.mounted) Navigator.of(ctx).pop();
              toast('تمّ النسخ', 'نُسخت الآية مع رقمها.');
            },
          ),
        ],
      );
    });
  }

  // ───────── حجم الخط ─────────
  void _fontSheet() {
    showZSheet(context, (ctx) {
      return Obx(() => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('حجم الخط',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: ctx.z.text)),
              Slider(
                min: 16,
                max: 42,
                divisions: 13,
                value: reader.fontSize.value,
                label: ar(reader.fontSize.value.round()),
                onChanged: reader.setFont,
              ),
              Text('﴿ بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ ﴾',
                  textAlign: TextAlign.center,
                  style: ZTheme.quranStyle(ctx, size: reader.fontSize.value)),
            ],
          ));
    });
  }

  // ───────── تسجيل القراءة ─────────
  int get _surahPages {
    final first = quran.getPageNumber(widget.surah, 1);
    final last = quran.getPageNumber(widget.surah, _count);
    return (last - first + 1).clamp(1, 604);
  }

  void _togglePage(int page) {
    final q = Get.find<QuranController>();
    final on = !reader.isPageMarked(page);
    if (on) {
      reader.setPageMarked(page, true);
      q.addPages(1);
    } else {
      reader.setPageMarked(page, false);
      if (q.pendingPages > 0) q.addPages(-1);
    }
  }

  Future<void> _recordReading() async {
    final unmarked = _groups.where((g) => !reader.isPageMarked(g.page)).toList();
    if (unmarked.isEmpty) {
      toast('تقبّل الله', 'كل صفحات هذه السورة مسجّلة في وردك اليوم.');
      return;
    }
    final n = unmarked.length;
    final ok = await confirmDialog(
      'تسجيل القراءة',
      'ستُضاف ${ar(n)} ${n <= 10 ? 'صفحات' : 'صفحة'} غير مسجّلة من سورة $_name إلى ورد اليوم. هل أتممت قراءتها؟',
      okLabel: 'نعم، سجّل',
    );
    if (ok) {
      final q = Get.find<QuranController>();
      for (final g in unmarked) {
        reader.setPageMarked(g.page, true);
      }
      q.addPages(n);
      toast('تقبّل الله منك', 'سُجّلت قراءتك في ورد اليوم.');
    }
  }

  // ───────── البناء ─────────
  @override
  Widget build(BuildContext context) {
    final z = context.z;
    final surah = widget.surah;
    final showBasmala = surah != 1 && surah != 9;

    return Scaffold(
      appBar: AppBar(
        title: Text('سورة $_name'),
        actions: [
          IconButton(
            tooltip: 'حجم الخط',
            onPressed: _fontSheet,
            icon: const Icon(Icons.text_fields_rounded),
          ),
        ],
      ),
      body: Obx(() {
        final fs = reader.fontSize.value;
        final markS = reader.markSurah.value;
        final markA = reader.markAyah.value;
        final base = ZTheme.quranStyle(context, size: fs).copyWith(height: 2.15);

        return SingleChildScrollView(
          controller: _scroll,
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 50),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ترويسة السورة
              ZCard(
                gradient: const LinearGradient(
                  colors: [AppColors.darkGreen, AppColors.emerald],
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                ),
                borderColor: Colors.transparent,
                child: Column(
                  children: [
                    Text('سورة $_name',
                        style: const TextStyle(
                            color: Colors.white, fontSize: 26, fontWeight: FontWeight.w900)),
                    const SizedBox(height: 4),
                    Text(
                        '${quran.getPlaceOfRevelation(surah).toLowerCase().contains('madin') ? 'مدنية' : 'مكية'} • ${ar(_count)} آية • صفحة ${ar(quran.getPageNumber(surah, 1))}',
                        style: const TextStyle(color: AppColors.goldSoft, fontSize: 13.5)),
                  ],
                ),
              ),
              if (showBasmala)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Text(quran.basmala,
                      textAlign: TextAlign.center, style: base.copyWith(color: z.primary)),
                )
              else
                const SizedBox(height: 14),

              // الآيات مقسّمة حسب صفحات المصحف
              for (var c = 0; c < _groups.length; c++)
                Container(
                  key: _keys[c],
                  margin: const EdgeInsets.only(bottom: 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _PageHeader(
                        page: _groups[c].page,
                        marked: reader.marked.contains(_groups[c].page),
                        onTap: () => _togglePage(_groups[c].page),
                      ),
                      Text.rich(
                        TextSpan(
                          children: [
                            for (var v = _groups[c].from; v <= _groups[c].to; v++) ...[
                              TextSpan(
                                text: quran.getVerse(surah, v),
                                recognizer: _taps[v - 1],
                                style: (markS == surah && markA == v)
                                    ? TextStyle(backgroundColor: AppColors.gold.withOpacity(0.25))
                                    : null,
                              ),
                              TextSpan(
                                text: ' ${quran.getVerseEndSymbol(v)} ',
                                style: TextStyle(color: AppColors.gold, fontSize: fs * 0.85),
                              ),
                            ],
                          ],
                        ),
                        textAlign: TextAlign.justify,
                        textDirection: TextDirection.rtl,
                        style: base,
                      ),
                    ],
                  ),
                ),

              const SizedBox(height: 18),
              ElevatedButton.icon(
                onPressed: _recordReading,
                icon: const Icon(Icons.done_all_rounded),
                label: const Text('أتممت السورة — سجّلها في وردي'),
              ),
              if (surah < quran.totalSurahCount) ...[
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: () => Navigator.of(context).pushReplacement(
                    MaterialPageRoute(builder: (_) => SurahReaderScreen(surah: surah + 1))),
                  icon: const Icon(Icons.arrow_back_rounded),
                  label: Text('السورة التالية: ${quran.getSurahNameArabic(surah + 1)}'),
                ),
              ],
              const SizedBox(height: 10),
              Text('اضغط على أي آية للعلامة أو النسخ، وعلى «أتممت الصفحة» لإضافة الصفحة إلى وردك.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: z.subtext)),
            ],
          ),
        );
      }),
    );
  }
}

class _PageGroup {
  final int page;
  final int from;
  int to;
  _PageGroup(this.page, this.from, this.to);
}

/// ترويسة صفحة المصحف مع زر «أتممت الصفحة» (يضيف/يسحب صفحة من ورد اليوم)
class _PageHeader extends StatelessWidget {
  final int page;
  final bool marked;
  final VoidCallback onTap;
  const _PageHeader({required this.page, required this.marked, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final z = context.z;
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Text('صفحة ${ar(page)}',
              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: z.subtext)),
          const Expanded(child: Divider(indent: 10, endIndent: 10)),
          InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: onTap,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: marked ? z.primary : Colors.transparent,
                border: Border.all(color: marked ? z.primary : z.subtext.withOpacity(0.5)),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(marked ? Icons.check_circle_rounded : Icons.radio_button_unchecked,
                      size: 16, color: marked ? Colors.white : z.subtext),
                  const SizedBox(width: 4),
                  Text(marked ? 'أُضيفت لوردك' : 'أتممت الصفحة',
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: marked ? Colors.white : z.subtext)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
