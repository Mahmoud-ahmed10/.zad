import 'package:get/get.dart';
import 'package:just_audio/just_audio.dart';

import '../core/ui_helpers.dart';
import '../data/reciters_data.dart';
import '../services/storage_service.dart';

/// تشغيل تلاوة السورة آية بآية (بثّ مباشر من الإنترنت).
class QuranAudioController extends GetxController {
  final StorageService st = Get.find<StorageService>();
  AudioPlayer? _player;

  final reciterIdx = 0.obs;
  final surah = 0.obs;
  final currentAyah = 0.obs;
  final playing = false.obs;
  final loading = false.obs;

  int _from = 1;
  int _count = 0;

  Reciter get reciter => reciters[reciterIdx.value.clamp(0, reciters.length - 1)];
  bool get active => surah.value != 0;

  @override
  void onInit() {
    super.onInit();
    reciterIdx.value = st.prefs.getInt('reciter_idx') ?? 0;
  }

  AudioPlayer _ensure() {
    final p = _player;
    if (p != null) return p;
    final np = AudioPlayer();
    _player = np;
    np.playerStateStream.listen((s) {
      playing.value = s.playing && s.processingState != ProcessingState.completed;
      loading.value = s.processingState == ProcessingState.loading ||
          s.processingState == ProcessingState.buffering;
      if (s.processingState == ProcessingState.completed) {
        stop();
      }
    }, onError: (_) {});
    np.currentIndexStream.listen((i) {
      if (i != null && active) currentAyah.value = _from + i;
    }, onError: (_) {});
    return np;
  }

  Future<void> setReciter(int i) async {
    reciterIdx.value = i;
    await st.prefs.setInt('reciter_idx', i);
    if (active && playing.value) {
      await play(surah.value, count: _count, from: currentAyah.value);
    }
  }

  /// تشغيل سورة من آية معيّنة حتى نهايتها.
  Future<void> play(int s, {required int count, int from = 1}) async {
    try {
      final p = _ensure();
      await p.stop();
      surah.value = s;
      _from = from;
      _count = count;
      currentAyah.value = from;
      loading.value = true;
      final r = reciter;
      final src = ConcatenatingAudioSource(
        useLazyPreparation: true,
        children: [
          for (var a = from; a <= count; a++) AudioSource.uri(Uri.parse(r.urlFor(s, a))),
        ],
      );
      await p.setAudioSource(src, initialIndex: 0);
      p.play(); // لا ننتظر انتهاء التشغيل
    } catch (_) {
      loading.value = false;
      playing.value = false;
      toast('تعذّر التشغيل', 'تأكد من اتصال الإنترنت أو جرّب قارئاً آخر.');
    }
  }

  Future<void> toggle() async {
    final p = _player;
    if (p == null) return;
    if (p.playing) {
      await p.pause();
    } else {
      p.play();
    }
  }

  Future<void> next() async {
    final p = _player;
    if (p != null && p.hasNext) await p.seekToNext();
  }

  Future<void> previous() async {
    final p = _player;
    if (p == null) return;
    if (p.hasPrevious) {
      await p.seekToPrevious();
    } else {
      await p.seek(Duration.zero);
    }
  }

  Future<void> stop() async {
    try {
      await _player?.stop();
    } catch (_) {}
    surah.value = 0;
    currentAyah.value = 0;
    playing.value = false;
    loading.value = false;
  }

  @override
  void onClose() {
    _player?.dispose();
    super.onClose();
  }
}
