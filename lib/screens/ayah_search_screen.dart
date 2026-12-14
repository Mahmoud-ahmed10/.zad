import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:quran/quran.dart' as quran;

import '../core/theme.dart';
import '../core/utils.dart';
import '../core/ui_helpers.dart';
import '../widgets/common.dart';
import 'surah_reader_screen.dart';

final RegExp _marks = RegExp(r'[ً-ٰٟۖ-ۭـ]');

/// تجريد النص من التشكيل وعلامات الوقف وتوحيد الحروف المتشابهة للبحث
String normalizeArabic(String s) => s
    .replaceAll(_marks, '')
    .replaceAll(RegExp('[أإآٱ]'), 'ا')
    .replaceAll('ة', 'ه')
    .replaceAll('ى', 'ي')
    .replaceAll('ؤ', 'و')
    .replaceAll('ئ', 'ي')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();

class _Hit {
  final int surah;
  final int ayah;
  const _Hit(this.surah, this.ayah);
}

/// البحث في آيات القرآن الكريم (بدون إنترنت، يتجاهل التشكيل).
class AyahSearchScreen extends StatefulWidget {
  const AyahSearchScreen({super.key});

  @override
  State<AyahSearchScreen> createState() => _AyahSearchScreenState();
}

class _AyahSearchScreenState extends State<AyahSearchScreen> {
  static List<String>? _index; // نص كل آية بعد التطبيع بالترتيب
  static final List<_Hit> _refs = [];

  final _ctrl = TextEditingController();
  List<_Hit> _hits = [];
  bool _loading = true;
  bool _searched = false;

  static const int _maxShown = 100;

  @override
  void initState() {
    super.initState();
    _build();
  }

  Future<void> _build() async {
    if (_index == null) {
      await Future<void>.delayed(const Duration(milliseconds: 50));
      final idx = <String>[];
      for (var s = 1; s <= quran.totalSurahCount; s++) {
        for (var v = 1; v <= quran.getVerseCount(s); v++) {
          idx.add(normalizeArabic(quran.getVerse(s, v)));
          _refs.add(_Hit(s, v));
        }
      }
      _index = idx;
    }
    if (mounted) setState(() => _loading = false);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _run(String raw) {
    final q = normalizeArabic(normalizeDigits(raw));
    if (q.length < 2) {
      setState(() {
        _hits = [];
        _searched = false;
      });
      return;
    }
    final idx = _index!;
    final out = <_Hit>[];
    for (var i = 0; i < idx.length; i++) {
      if (idx[i].contains(q)) out.add(_refs[i]);
    }
    setState(() {
      _hits = out;
      _searched = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final z = context.z;
    final shown = _hits.length > _maxShown ? _hits.sublist(0, _maxShown) : _hits;

    return Scaffold(
      appBar: AppBar(title: const Text('البحث في الآيات')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
                  child: TextField(
                    controller: _ctrl,
                    autofocus: true,
                    onChanged: _run,
                    decoration: InputDecoration(
                      hintText: 'اكتب كلمة أو جزءاً من آية (بدون تشكيل)',
                      prefixIcon: const Icon(Icons.search_rounded),
                      suffixIcon: _ctrl.text.isEmpty
                          ? null
                          : IconButton(
                              icon: const Icon(Icons.close_rounded),
                              onPressed: () {
                                _ctrl.clear();
                                _run('');
                              },
                            ),
                    ),
                  ),
                ),
                if (_searched)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(
                        _hits.isEmpty
                            ? 'لا توجد نتائج.'
                            : '${ar(_hits.length)} نتيجة${_hits.length > _maxShown ? ' (يُعرض أول ${ar(_maxShown)})' : ''}',
                        style: TextStyle(fontSize: 12.5, color: z.subtext),
                      ),
                    ),
                  ),
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 6, 16, 40),
                    itemCount: shown.length,
                    itemBuilder: (ctx, i) {
                      final h = shown[i];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: ZCard(
                          onTap: () => Get.to(() => SurahReaderScreen(surah: h.surah, ayah: h.ayah)),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                quran.getVerse(h.surah, h.ayah),
                                textAlign: TextAlign.justify,
                                textDirection: TextDirection.rtl,
                                style: ZTheme.quranStyle(ctx, size: 19).copyWith(height: 2),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'سورة ${quran.getSurahNameArabic(h.surah)} — الآية ${ar(h.ayah)}',
                                style: const TextStyle(
                                    color: AppColors.gold, fontWeight: FontWeight.w800, fontSize: 12.5),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
    );
  }
}
