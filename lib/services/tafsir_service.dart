import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:get/get.dart';

import 'storage_service.dart';

class TafsirEdition {
  final String id; // مفتاح التخزين المحلي
  final String name;
  final List<String> slugs; // مصدر ١: spa5k/tafsir_api
  final List<String> keys; // مصدر ٢: كلمات للتعرّف عليه في قائمة Quran.com
  const TafsirEdition(this.id, this.name, this.slugs, this.keys);
}

const List<TafsirEdition> tafsirEditions = [
  TafsirEdition('muyassar', 'الميسّر', ['ar-tafsir-muyassar'], ['muyassar', 'ميسر']),
];

/// جلب التفسير آية بآية (يُخزَّن محلياً بعد أول تحميل ليعمل دون إنترنت).
class TafsirService {
  TafsirService._();

  static Map<String, int>? _qcIds; // تفسير → معرّف في Quran.com

  static Future<String?> fetch(TafsirEdition ed, int surah, int ayah) async {
    final st = Get.find<StorageService>();
    final key = 'tafsir2_${ed.id}_${surah}_$ayah';
    final cached = st.read(st.quran, key);
    if (cached is String && cached.isNotEmpty) return cached;

    String? out;
    // المصدر ١
    for (final slug in ed.slugs) {
      for (final host in [
        'https://cdn.jsdelivr.net/gh/spa5k/tafsir_api@main/tafsir',
        'https://raw.githubusercontent.com/spa5k/tafsir_api/main/tafsir',
      ]) {
        final body = await _get('$host/$slug/$surah/$ayah.json');
        final t = body == null ? null : _clean(_extract(body));
        if (t != null) {
          out = t;
          break;
        }
      }
      if (out != null) break;
    }
    // المصدر ٢: Quran.com
    if (out == null) {
      final id = await _quranComId(ed);
      if (id != null) {
        final body = await _get('https://api.quran.com/api/v4/tafsirs/$id/by_ayah/$surah:$ayah');
        out = body == null ? null : _clean(_extract(body));
      }
    }
    if (out != null) await st.write(st.quran, key, out);
    return out;
  }

  static Future<int?> _quranComId(TafsirEdition ed) async {
    if (_qcIds == null) {
      final body = await _get('https://api.quran.com/api/v4/resources/tafsirs?language=ar');
      if (body == null) return null;
      try {
        final j = jsonDecode(body);
        final list = (j is Map ? j['tafsirs'] : null) as List?;
        final m = <String, int>{};
        for (final t in list ?? const []) {
          if (t is! Map) continue;
          final hay = '${t['name']} ${t['author_name']} ${t['slug']}'.toLowerCase();
          final lang = '${t['language_name']}'.toLowerCase();
          if (lang.isNotEmpty && !lang.contains('arab')) continue;
          for (final e in tafsirEditions) {
            if (m.containsKey(e.id)) continue;
            if (e.keys.any((k) => hay.contains(k))) m[e.id] = (t['id'] as num).toInt();
          }
        }
        _qcIds = m;
      } catch (_) {
        return null;
      }
    }
    return _qcIds![ed.id];
  }

  /// إزالة وسوم HTML والمسافات الزائدة
  static String? _clean(String? t) {
    if (t == null) return null;
    final r = t
        .replaceAll(RegExp(r'<br\s*/?>|</p>|</div>', caseSensitive: false), '\n')
        .replaceAll(RegExp(r'<[^>]+>'), '')
        .replaceAll('&nbsp;', ' ')
        .replaceAll(RegExp(r'\n{3,}'), '\n\n')
        .trim();
    return r.isEmpty ? null : r;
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
          if (v is Map && v['text'] is String && (v['text'] as String).trim().isNotEmpty) {
            return v['text'] as String;
          }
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
