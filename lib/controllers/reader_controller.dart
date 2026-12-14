import 'package:get/get.dart';

import '../services/storage_service.dart';
import 'app_controller.dart';

/// حالة قارئ المصحف: علامة «متابعة القراءة» وحجم الخط (محفوظان محلياً).
class QuranReaderController extends GetxController {
  final StorageService st = Get.find<StorageService>();

  final markSurah = 0.obs; // 0 = لا توجد علامة
  final markAyah = 0.obs;
  final fontSize = 24.0.obs;

  /// صفحات المصحف التي علّمها المستخدم «أتممتها» اليوم (تُصفَّر مع إضافة الورد للختمة)
  final marked = <int>{}.obs;
  String _markDay = '';

  @override
  void onInit() {
    super.onInit();
    final raw = st.read(st.quran, 'reader');
    if (raw is Map) {
      markSurah.value = (raw['s'] ?? 0) as int;
      markAyah.value = (raw['a'] ?? 0) as int;
      fontSize.value = ((raw['f'] ?? 24) as num).toDouble().clamp(16.0, 42.0);
    }
    final m = st.read(st.quran, 'marks');
    if (m is Map && m['day'] == _today) {
      _markDay = m['day'] as String;
      marked.addAll(((m['pages'] ?? []) as List).map((e) => (e as num).toInt()));
    }
  }

  String get _today => Get.find<AppController>().todayKey.value;

  bool isPageMarked(int page) {
    if (_markDay != _today) {
      marked.clear();
      _markDay = _today;
    }
    return marked.contains(page);
  }

  void setPageMarked(int page, bool on) {
    isPageMarked(page); // يضمن تصفير علامات يوم سابق
    if (on) {
      marked.add(page);
    } else {
      marked.remove(page);
    }
    marked.refresh();
    st.write(st.quran, 'marks', {'day': _markDay, 'pages': marked.toList()});
  }

  void clearMarkedPages() {
    marked.clear();
    _markDay = _today;
    st.write(st.quran, 'marks', {'day': _markDay, 'pages': <int>[]});
  }

  bool get hasMark => markSurah.value > 0 && markAyah.value > 0;

  void _save() => st.write(st.quran, 'reader', {
        's': markSurah.value,
        'a': markAyah.value,
        'f': fontSize.value,
      });

  void setMark(int surah, int ayah) {
    markSurah.value = surah;
    markAyah.value = ayah;
    _save();
  }

  void clearMark() {
    markSurah.value = 0;
    markAyah.value = 0;
    _save();
  }

  void setFont(double v) {
    fontSize.value = v.clamp(16.0, 42.0);
    _save();
  }

  void clearAllInMemory() {
    markSurah.value = 0;
    markAyah.value = 0;
    fontSize.value = 24;
    marked.clear();
  }
}
