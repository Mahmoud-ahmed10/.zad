import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:quran/quran.dart' as quran;

import '../controllers/reader_controller.dart';
import '../core/theme.dart';
import '../core/ui_helpers.dart';
import '../core/utils.dart';
import '../widgets/common.dart';
import 'ayah_search_screen.dart';
import 'surah_reader_screen.dart';

/// إزالة التشكيل وتوحيد الهمزات للبحث بالاسم
String _norm(String s) => s
    .replaceAll(RegExp(r'[ً-ٰٟۖ-ۭـ]'), '')
    .replaceAll(RegExp('[أإآٱ]'), 'ا')
    .replaceAll('ة', 'ه')
    .replaceAll('ى', 'ي')
    .trim();

bool _isMadani(int surah) => quran.getPlaceOfRevelation(surah).toLowerCase().contains('madin');

/// فهرس المصحف: السور والأجزاء، مع البحث ومتابعة القراءة.
class MushafScreen extends StatefulWidget {
  const MushafScreen({super.key});

  @override
  State<MushafScreen> createState() => _MushafScreenState();
}

class _MushafScreenState extends State<MushafScreen> {
  final _search = TextEditingController();
  String _q = '';

  late final List<String> _names = [
    for (var i = 1; i <= quran.totalSurahCount; i++) quran.getSurahNameArabic(i),
  ];

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final z = context.z;
    final reader = Get.find<QuranReaderController>();

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('المصحف الشريف'),
          actions: [
            IconButton(
              tooltip: 'البحث في الآيات',
              icon: const Icon(Icons.manage_search_rounded),
              onPressed: () => Get.to(() => const AyahSearchScreen()),
            ),
          ],
          bottom: TabBar(
            labelColor: z.primary,
            unselectedLabelColor: z.subtext,
            indicatorColor: AppColors.gold,
            labelStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
            tabs: const [Tab(text: 'السور'), Tab(text: 'الأجزاء')],
          ),
        ),
        body: TabBarView(
          children: [
            _surahTab(context, reader, z),
            _juzTab(context, z),
          ],
        ),
      ),
    );
  }

  // ───────── السور ─────────
  Widget _surahTab(BuildContext context, QuranReaderController reader, ZColors z) {
    final query = normalizeDigits(_norm(_q));
    final shown = <int>[
      for (var i = 1; i <= quran.totalSurahCount; i++)
        if (query.isEmpty || _norm(_names[i - 1]).contains(query) || i.toString() == query) i,
    ];

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
          child: TextField(
            controller: _search,
            onChanged: (v) => setState(() => _q = v),
            decoration: InputDecoration(
              hintText: 'ابحث عن سورة بالاسم أو الرقم',
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: _q.isEmpty
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () {
                        _search.clear();
                        setState(() => _q = '');
                      },
                    ),
            ),
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 40),
            itemCount: shown.length + 1,
            itemBuilder: (ctx, idx) {
              if (idx == 0) return _continueCard(ctx, reader, z);
              final i = shown[idx - 1];
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: ZCard(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  onTap: () => Get.to(() => SurahReaderScreen(surah: i)),
                  child: Row(
                    children: [
                      _NumberBadge(i),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('سورة ${_names[i - 1]}',
                                style: TextStyle(
                                    fontSize: 17, fontWeight: FontWeight.w900, color: z.text)),
                            const SizedBox(height: 2),
                            Text(
                                '${_isMadani(i) ? 'مدنية' : 'مكية'} • ${ar(quran.getVerseCount(i))} آية',
                                style: TextStyle(fontSize: 12.5, color: z.subtext)),
                          ],
                        ),
                      ),
                      Text('ص ${ar(quran.getPageNumber(i, 1))}',
                          style: TextStyle(fontSize: 12, color: z.subtext)),
                      Icon(Icons.chevron_left_rounded, color: z.subtext),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _continueCard(BuildContext context, QuranReaderController reader, ZColors z) {
    return Obx(() {
      if (!reader.hasMark) return const SizedBox.shrink();
      final s = reader.markSurah.value;
      final a = reader.markAyah.value;
      return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: ZCard(
          borderColor: AppColors.gold,
          gradient: LinearGradient(
            colors: [AppColors.gold.withOpacity(0.22), AppColors.gold.withOpacity(0.08)],
          ),
          onTap: () => Get.to(() => SurahReaderScreen(surah: s, ayah: a)),
          child: Row(
            children: [
              const Icon(Icons.bookmark_rounded, color: AppColors.gold, size: 30),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('متابعة القراءة',
                        style: TextStyle(fontWeight: FontWeight.w900, color: z.text)),
                    Text('سورة ${quran.getSurahNameArabic(s)} — الآية ${ar(a)}',
                        style: TextStyle(fontSize: 12.5, color: z.subtext)),
                  ],
                ),
              ),
              Icon(Icons.chevron_left_rounded, color: z.subtext),
            ],
          ),
        ),
      );
    });
  }

  // ───────── الأجزاء ─────────
  Widget _juzTab(BuildContext context, ZColors z) {
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
      itemCount: quran.totalJuzCount,
      itemBuilder: (ctx, idx) {
        final juz = idx + 1;
        final map = quran.getSurahAndVersesFromJuz(juz);
        final startSurah = map.keys.first;
        final startAyah = map[startSurah]!.first;
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: ZCard(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            onTap: () => Get.to(() => SurahReaderScreen(surah: startSurah, ayah: startAyah)),
            child: Row(
              children: [
                _NumberBadge(juz),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('الجزء ${ar(juz)}',
                          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: z.text)),
                      const SizedBox(height: 2),
                      Text('يبدأ من سورة ${quran.getSurahNameArabic(startSurah)} — الآية ${ar(startAyah)}',
                          style: TextStyle(fontSize: 12.5, color: z.subtext)),
                    ],
                  ),
                ),
                Icon(Icons.chevron_left_rounded, color: z.subtext),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _NumberBadge extends StatelessWidget {
  final int n;
  const _NumberBadge(this.n);

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 42,
      height: 42,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Transform.rotate(
            angle: 0.785398,
            child: Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                border: Border.all(color: AppColors.gold, width: 1.6),
                borderRadius: BorderRadius.circular(6),
              ),
            ),
          ),
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              border: Border.all(color: AppColors.gold, width: 1.6),
              borderRadius: BorderRadius.circular(6),
            ),
          ),
          Text(ar(n),
              style: TextStyle(
                  fontSize: 12.5, fontWeight: FontWeight.w900, color: context.z.primary)),
        ],
      ),
    );
  }
}
