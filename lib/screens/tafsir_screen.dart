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
  int _ed = 0;
  late Future<String?> _future = _load();

  Future<String?> _load() => TafsirService.fetch(tafsirEditions[_ed].id, widget.surah, _ayah);

  void _reload() => setState(() => _future = _load());

  @override
  Widget build(BuildContext context) {
    final z = context.z;
    final count = quran.getVerseCount(widget.surah);
    final name = quran.getSurahNameArabic(widget.surah);
    return Scaffold(
      appBar: AppBar(title: Text('تفسير سورة $name')),
      body: ListView(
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
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              for (var i = 0; i < tafsirEditions.length; i++)
                ChoiceChip(
                  label: Text(tafsirEditions[i].name),
                  selected: _ed == i,
                  onSelected: (_) {
                    _ed = i;
                    _reload();
                  },
                ),
            ],
          ),
          const SizedBox(height: 10),
          FutureBuilder<String?>(
            future: _future,
            builder: (ctx, snap) {
              if (snap.connectionState != ConnectionState.done) {
                return const Padding(
                  padding: EdgeInsets.all(30),
                  child: Center(child: CircularProgressIndicator()),
                );
              }
              final t = snap.data;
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
                    Text('تفسير ${tafsirEditions[_ed].name}',
                        style: TextStyle(
                            fontWeight: FontWeight.w900, color: z.primary, fontSize: 14)),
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
            },
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _ayah > 1
                      ? () {
                          _ayah--;
                          _reload();
                        }
                      : null,
                  icon: const Icon(Icons.arrow_forward_rounded),
                  label: const Text('الآية السابقة'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _ayah < count
                      ? () {
                          _ayah++;
                          _reload();
                        }
                      : null,
                  icon: const Icon(Icons.arrow_back_rounded),
                  label: const Text('الآية التالية'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
