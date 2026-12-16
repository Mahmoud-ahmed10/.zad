import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:quran/quran.dart' as quran;

import '../core/theme.dart';
import '../core/ui_helpers.dart';
import '../core/utils.dart';
import '../services/tafsir_service.dart';
import '../widgets/common.dart';

/// تفسير آية: اختيار التفسير والتنقّل بين الآيات.
class TafsirScreen extends StatefulWidget {
  final int surah;
  final int ayah;
  const TafsirScreen({super.key, required this.surah, required this.ayah});

  @override
  State<TafsirScreen> createState() => _TafsirScreenState();
}

class _TafsirScreenState extends State<TafsirScreen> {
  late int _ayah = widget.ayah;
  final int _ed = 0;
  final _scroll = ScrollController();
  String? _text;
  bool _loading = true;
  int _token = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final token = ++_token;
    setState(() {
      _loading = true;
      _text = null;
    });
    String? t;
    try {
      t = await TafsirService.fetch(tafsirEditions[_ed], widget.surah, _ayah);
    } catch (_) {}
    if (!mounted || token != _token) return;
    setState(() {
      _text = t;
      _loading = false;
    });
  }

  void _go(int delta) {
    final count = quran.getVerseCount(widget.surah);
    final n = _ayah + delta;
    if (n < 1 || n > count) return;
    setState(() => _ayah = n);
    if (_scroll.hasClients) _scroll.jumpTo(0);
    _load();
  }

  void _reload() => _load();

  @override
  Widget build(BuildContext context) {
    final z = context.z;
    final count = quran.getVerseCount(widget.surah);
    final name = quran.getSurahNameArabic(widget.surah);
    return Scaffold(
      appBar: AppBar(title: Text('تفسير سورة $name')),
      body: ListView(
        controller: _scroll,
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          ZCard(
            child: Column(
              children: [
                Text(quran.getVerse(widget.surah, _ayah),
                    textAlign: TextAlign.center,
                    textDirection: TextDirection.rtl,
                    style: ZTheme.quranStyle(context, size: 24).copyWith(height: 2)),
                const SizedBox(height: 4),
                Text('﴿$name: ${ar(_ayah)}﴾', style: TextStyle(color: z.subtext, fontSize: 12.5)),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _ayah > 1 ? () => _go(-1) : null,
                  icon: const Icon(Icons.arrow_forward_rounded),
                  label: const Text('الآية السابقة'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _ayah < count ? () => _go(1) : null,
                  icon: const Icon(Icons.arrow_back_rounded),
                  label: const Text('الآية التالية'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Builder(builder: (ctx) {
            if (_loading) {
              return const Padding(
                padding: EdgeInsets.all(30),
                child: Center(child: CircularProgressIndicator()),
              );
            }
            final t = _text;
            if (t == null) {
              return ZCard(
                child: Column(
                  children: [
                    Text('تعذّر تحميل التفسير. يحتاج أول تحميل لكل آية إلى إنترنت، ثم يُحفظ على جهازك.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: z.text, height: 1.6)),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                        onPressed: _reload,
                        icon: const Icon(Icons.refresh_rounded),
                        label: const Text('إعادة المحاولة')),
                  ],
                ),
              );
            }
            return ZCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('التفسير الميسّر',
                      style: TextStyle(fontWeight: FontWeight.w900, color: z.primary, fontSize: 14)),
                  const SizedBox(height: 8),
                  SelectableText(t.trim(),
                      textDirection: TextDirection.rtl,
                      style: TextStyle(fontSize: 16, height: 1.9, color: z.text)),
                  const SizedBox(height: 8),
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: TextButton.icon(
                      onPressed: () async {
                        await Clipboard.setData(ClipboardData(text: t.trim()));
                        toast('تمّ النسخ', 'نُسخ التفسير.');
                      },
                      icon: const Icon(Icons.copy_rounded, size: 18),
                      label: const Text('نسخ'),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}
