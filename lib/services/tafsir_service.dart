import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:get/get.dart';

import 'storage_service.dart';

class TafsirEdition {
  final String id;
  final String name;
  const TafsirEdition(this.id, this.name);
}

const List<TafsirEdition> tafsirEditions = [
  TafsirEdition('ar-tafsir-muyassar', 'الميسّر'),
  TafsirEdition('ar-tafsir-as-saadi', 'السعدي'),
  TafsirEdition('ar-tafsir-ibn-kathir', 'ابن كثير'),
  TafsirEdition('ar-tafsir-al-tabari', 'الطبري'),
  TafsirEdition('ar-tafseer-al-qurtubi', 'القرطبي'),
  TafsirEdition('ar-tafsir-al-baghawi', 'البغوي'),
  TafsirEdition('ar-tafsir-al-jalalayn', 'الجلالين'),
];

/// جلب التفسير آية بآية (يُخزَّن محلياً بعد أول تحميل ليعمل دون إنترنت).
class TafsirService {
  TafsirService._();

  static Future<String?> fetch(String edition, int surah, int ayah) async {
    final st = Get.find<StorageService>();
    final key = 'tafsir_${edition}_${surah}_$ayah';
    final cached = st.read(st.quran, key);
    if (cached is String && cached.isNotEmpty) return cached;

    final urls = [
      'https://cdn.jsdelivr.net/gh/spa5k/tafsir_api@main/tafsir/$edition/$surah/$ayah.json',
      'https://raw.githubusercontent.com/spa5k/tafsir_api/main/tafsir/$edition/$surah/$ayah.json',
    ];
    for (final u in urls) {
      final text = await _get(u);
      if (text == null) continue;
      final t = _extract(text);
      if (t != null && t.trim().isNotEmpty) {
        await st.write(st.quran, key, t);
        return t;
      }
    }
    return null;
  }

  static Future<String?> _get(String url) async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 12);
    try {
      final req = await client.getUrl(Uri.parse(url));
      final res = await req.close().timeout(const Duration(seconds: 20));
      if (res.statusCode != 200) return null;
      return await res.transform(utf8.decoder).join();
    } catch (_) {
      return null;
    } finally {
      client.close(force: true);
    }
  }

  /// استخراج نص التفسير بمرونة (يجرّب الحقول المعروفة ثم أطول نص).
  static String? _extract(String body) {
    try {
      final j = jsonDecode(body);
      if (j is Map) {
        for (final k in ['text', 'tafsir', 'content']) {
          final v = j[k];
          if (v is String && v.trim().isNotEmpty) return v;
        }
        String? best;
        void walk(dynamic o) {
          if (o is String) {
            if (best == null || o.length > best!.length) best = o;
          } else if (o is Map) {
            o.values.forEach(walk);
          } else if (o is List) {
            o.forEach(walk);
          }
        }
        walk(j);
        return best;
      }
      if (j is String) return j;
    } catch (_) {}
    return null;
  }
}
