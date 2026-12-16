import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

import '../core/ui_helpers.dart';
import '../core/utils.dart';
import '../services/cloud_service.dart';
import '../services/storage_service.dart';
import 'achievement_controller.dart';
import 'activity_controller.dart';
import 'app_controller.dart';
import 'quran_controller.dart';

enum FriendsStatus { notConfigured, connecting, ready, offline, error }

class FriendTask {
  final String id;
  final String title;
  final int count;
  final int target;
  final bool done;
  const FriendTask(this.id, this.title, this.count, this.target, this.done);

  Map<String, dynamic> toJson() =>
      {'id': id, 'title': title, 'count': count, 'target': target, 'done': done};

  factory FriendTask.fromJson(Map<String, dynamic> j) => FriendTask(
        (j['id'] ?? '') as String,
        (j['title'] ?? '') as String,
        ((j['count'] ?? 0) as num).toInt(),
        ((j['target'] ?? 1) as num).toInt(),
        (j['done'] ?? false) as bool,
      );
}

class FriendInfo {
  final String uid;
  String fid;
  String name;
  String avatar;
  int points;
  int streak;
  int percent;
  int completed;
  int total;
  String date; // تاريخ آخر تقدّم مُزامَن
  List<FriendTask> tasks;
  int quranToday; // صفحات القرآن المقروءة اليوم
  int quranTotal; // إجمالي صفحات القرآن المقروءة
  int syncedAtMs; // آخر تحديث وصلنا من الخادم
  bool hidden; // الصديق أخفى تقدّمه عني

  FriendInfo(
    this.uid, {
    this.fid = '',
    this.name = 'صديق',
    this.avatar = 'mosque',
    this.points = 0,
    this.streak = 0,
    this.percent = 0,
    this.completed = 0,
    this.total = 0,
    this.date = '',
    List<FriendTask>? tasks,
    this.quranToday = 0,
    this.quranTotal = 0,
    this.syncedAtMs = 0,
    this.hidden = false,
  }) : tasks = tasks ?? [];

  Map<String, dynamic> toJson() => {
        'uid': uid,
        'fid': fid,
        'name': name,
        'avatar': avatar,
        'points': points,
        'streak': streak,
        'percent': percent,
        'completed': completed,
        'total': total,
        'date': date,
        'tasks': tasks.map((e) => e.toJson()).toList(),
        'qToday': quranToday,
        'qTotal': quranTotal,
        'synced': syncedAtMs,
        'hidden': hidden,
      };

  factory FriendInfo.fromJson(Map<String, dynamic> j) => FriendInfo(
        j['uid'] as String,
        fid: (j['fid'] ?? '') as String,
        name: (j['name'] ?? 'صديق') as String,
        avatar: (j['avatar'] ?? 'mosque') as String,
        points: ((j['points'] ?? 0) as num).toInt(),
        streak: ((j['streak'] ?? 0) as num).toInt(),
        percent: ((j['percent'] ?? 0) as num).toInt(),
        completed: ((j['completed'] ?? 0) as num).toInt(),
        total: ((j['total'] ?? 0) as num).toInt(),
        date: (j['date'] ?? '') as String,
        tasks: ((j['tasks'] ?? []) as List)
            .map((e) => FriendTask.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
        quranToday: ((j['qToday'] ?? 0) as num).toInt(),
        quranTotal: ((j['qTotal'] ?? 0) as num).toInt(),
        syncedAtMs: ((j['synced'] ?? 0) as num).toInt(),
        hidden: (j['hidden'] ?? false) as bool,
      );
}

class FriendRequestInfo {
  final String id;
  final String fromUid;
  final String name;
  final String avatar;
  const FriendRequestInfo(this.id, this.fromUid, this.name, this.avatar);

  Map<String, dynamic> toJson() => {'id': id, 'from': fromUid, 'name': name, 'avatar': avatar};

  factory FriendRequestInfo.fromJson(Map<String, dynamic> j) => FriendRequestInfo(
        j['id'] as String,
        j['from'] as String,
        (j['name'] ?? 'صديق') as String,
        (j['avatar'] ?? 'mosque') as String,
      );
}

/// «رفقاء الرحلة»: مزامنة التقدّم اليومي مع الأصدقاء عبر Firebase.
/// محلّي أولاً: كل شيء يُحفظ على الجهاز كالمعتاد، وهذا المتحكّم يرفع ملخّصاً فقط عند توفّر الإنترنت.
class FriendsController extends GetxController {
  final StorageService st = Get.find<StorageService>();
  final CloudService cloud = Get.find<CloudService>();
  ActivityController get act => Get.find<ActivityController>();
  AppController get app => Get.find<AppController>();

  final status = FriendsStatus.connecting.obs;
  final errorText = ''.obs;
  final online = true.obs;
  final dirty = false.obs; // تقدّم محلي لم يُرفع بعد
  final syncing = false.obs;
  final lastSync = Rxn<DateTime>();
  final myCode = ''.obs;
  final friends = <FriendInfo>[].obs;
  final requests = <FriendRequestInfo>[].obs;
  final outgoing = <String>{}.obs;
  final busy = false.obs;

  /// أصدقاء أخفيت تقدّمي عنهم
  final hiddenFrom = <String>{}.obs;

  String? uid;
  FirebaseFirestore get _db => cloud.db;
  final List<StreamSubscription<dynamic>> _subs = [];
  final Map<String, List<StreamSubscription<dynamic>>> _friendSubs = {};
  StreamSubscription<dynamic>? _connSub;
  Timer? _debounce;
  final Map<String, Timer> _retryTimers = {};
  bool _booting = false;
  bool _started = false;
  String? _lastCheerSeen;

  @override
  void onInit() {
    super.onInit();
    _loadCache();
  }

  /// يُستدعى بعد تهيئة Firebase (بعد ظهور الواجهة) حتى لا يبطئ الإقلاع
  void start() {
    if (_started) return;
    _started = true;
    if (!cloud.ready) {
      status.value = FriendsStatus.notConfigured;
      return;
    }
    ever(app.todayKey, (_) => markDirty());
    ever(app.userName, (_) => markDirty());
    ever(app.avatar, (_) => markDirty());
    debounce(act.version, (_) => markDirty(), time: const Duration(seconds: 2));
    _initConnectivity();
  }

  @override
  void onClose() {
    _connSub?.cancel();
    _debounce?.cancel();
    for (final t in _retryTimers.values) {
      t.cancel();
    }
    _cancelAll();
    super.onClose();
  }

  // ───────── الاتصال ─────────
  Future<void> _initConnectivity() async {
    try {
      final r = await Connectivity().checkConnectivity();
      online.value = r.any((e) => e != ConnectivityResult.none);
    } catch (_) {
      online.value = true;
    }
    _connSub = Connectivity().onConnectivityChanged.listen((r) {
      final now = r.any((e) => e != ConnectivityResult.none);
      final was = online.value;
      online.value = now;
      if (now && !was) {
        if (uid == null) {
          _boot();
        } else {
          syncProgress();
        }
      } else if (!now) {
        if (uid == null) status.value = FriendsStatus.offline;
      }
    });
    _boot();
  }

  Future<void> _boot() async {
    if (_booting || !cloud.ready) return;
    if (!online.value) {
      if (uid == null) status.value = FriendsStatus.offline;
      return;
    }
    _booting = true;
    status.value = FriendsStatus.connecting;
    try {
      uid = await cloud.signIn().timeout(const Duration(seconds: 20));
      if (uid == null) throw Exception('no uid');
      await _ensureProfile();
      _listen();
      status.value = FriendsStatus.ready;
      errorText.value = '';
      await syncProgress();
    } catch (e) {
      debugPrint('ZAD friends: boot failed → $e');
      uid = null;
      errorText.value = _explain(e);
      status.value = online.value ? FriendsStatus.error : FriendsStatus.offline;
    } finally {
      _booting = false;
    }
  }

  String _explain(Object e) {
    final s = e.toString();
    if (s.contains('admin-restricted-operation') || s.contains('operation-not-allowed')) {
      return 'فعّل «Anonymous» من Authentication في Firebase Console.';
    }
    if (s.contains('permission-denied')) return 'قواعد الأمان في Firestore غير منشورة بعد.';
    if (s.contains('network')) return 'تعذّر الاتصال بالخادم.';
    return 'تعذّر الاتصال بالخادم حالياً. حاول لاحقاً.';
  }

  /// إعادة المحاولة يدوياً (سحب للتحديث)
  Future<void> refreshNow() async {
    if (!cloud.ready) return;
    if (uid == null) {
      await _boot();
    } else {
      markDirty();
      await syncProgress();
    }
  }

  // ───────── الملف الشخصي والكود ─────────
  String get displayName => app.userName.value.trim().isEmpty ? 'ضيف الرحمن' : app.userName.value.trim();

  Future<void> _ensureProfile() async {
    final me = uid!;
    final userRef = _db.collection('users').doc(me);
    final snap = await userRef.get().timeout(const Duration(seconds: 15));
    final existing = snap.data();
    if (existing != null && (existing['code'] ?? '') is String && (existing['code'] as String).isNotEmpty) {
      myCode.value = existing['code'] as String;
      await st.prefs.setString('fr_code', myCode.value);
      return;
    }
    final rnd = Random.secure();
    for (var i = 0; i < 12; i++) {
      final code = 'ZAD-${10000 + rnd.nextInt(90000)}';
      final codeRef = _db.collection('codes').doc(code);
      final taken = await codeRef.get().timeout(const Duration(seconds: 15));
      if (taken.exists) continue;
      final batch = _db.batch();
      batch.set(codeRef, {'uid': me});
      batch.set(userRef, {
        ..._profileFields(),
        'code': code,
        'createdAt': FieldValue.serverTimestamp(),
      });
      await batch.commit().timeout(const Duration(seconds: 15));
      myCode.value = code;
      await st.prefs.setString('fr_code', code);
      return;
    }
    throw Exception('code generation failed');
  }

  AchievementController get _ach => Get.find<AchievementController>();

  Map<String, dynamic> _profileFields() => {
        'userId': uid,
        'displayName': displayName.length > 30 ? displayName.substring(0, 30) : displayName,
        'avatar': app.avatar.value,
        // النقاط والاستمرار تُنشر في سجل التقدّم فقط (حتى يمكن إخفاؤها عن أصدقاء محدّدين)
        'totalPoints': 0,
        'currentStreak': 0,
        'lastActiveAt': FieldValue.serverTimestamp(),
      };

  // ───────── مزامنة تقدّم اليوم ─────────
  void markDirty() {
    dirty.value = true;
    _debounce?.cancel();
    _debounce = Timer(const Duration(seconds: 1), syncProgress);
  }

  Map<String, dynamic> _progressPayload() {
    final today = app.today;
    final tasks = <Map<String, dynamic>>[];
    var done = 0;
    for (final d in act.todayDefs) {
      final target = act.targetOf(d);
      final count = act.countOn(d.id, today);
      final ok = count >= target;
      if (ok) done++;
      tasks.add({
        'id': d.id,
        'title': d.title,
        'count': target > 0 ? (count > target ? target : count) : count,
        'target': target,
        'done': ok,
      });
    }
    final total = tasks.length;
    return {
      'userId': uid,
      'date': dateKey(today),
      'completedTasks': done,
      'totalTasks': total,
      'completionPercentage': total == 0 ? 0 : ((done * 100) / total).round(),
      'currentStreak': act.closedStreak,
      'totalPoints': _ach.totalCompleted.value * 10,
      'updatedAt': FieldValue.serverTimestamp(),
      'tasks': tasks,
      'quranToday': act.countOn('quran', today),
      'quranTotal': Get.find<QuranController>().totalPages.value,
    };
  }

  Future<void> syncProgress() async {
    if (uid == null || !online.value || syncing.value || !cloud.ready) return;
    syncing.value = true;
    dirty.value = false;
    try {
      final payload = _progressPayload();
      final batch = _db.batch();
      batch.set(_db.collection('users').doc(uid), _profileFields(), SetOptions(merge: true));
      batch.set(_db.collection('users').doc(uid).collection('progress').doc(payload['date'] as String), payload);
      await batch.commit().timeout(const Duration(seconds: 12));
      lastSync.value = DateTime.now();
      await st.prefs.setInt('fr_last_sync', lastSync.value!.millisecondsSinceEpoch);
    } catch (e) {
      // تبقى المزامنة معلّقة وتُعاد عند عودة الاتصال أو التحديث اليدوي
      dirty.value = true;
      debugPrint('ZAD friends: sync pending → $e');
    } finally {
      syncing.value = false;
    }
  }

  // ───────── الاستماع للأصدقاء والطلبات ─────────
  void _cancelAll() {
    for (final s in _subs) {
      s.cancel();
    }
    _subs.clear();
    for (final l in _friendSubs.values) {
      for (final s in l) {
        s.cancel();
      }
    }
    _friendSubs.clear();
  }

  void _listen() {
    _cancelAll();
    final me = uid!;

    _subs.add(_db
        .collection('friendships')
        .where('members', arrayContains: me)
        .snapshots()
        .listen(_onFriendships, onError: (Object e) => debugPrint('friendships: $e')));

    _subs.add(_db
        .collection('friendRequests')
        .where('to', isEqualTo: me)
        .snapshots()
        .listen((snap) {
      requests.assignAll(snap.docs.map((d) {
        final m = d.data();
        return FriendRequestInfo(
            d.id, (m['from'] ?? '') as String, (m['fromName'] ?? 'صديق') as String, (m['fromAvatar'] ?? 'mosque') as String);
      }));
      _saveCache();
    }, onError: (Object e) => debugPrint('requests: $e')));

    _subs.add(_db
        .collection('friendRequests')
        .where('from', isEqualTo: me)
        .snapshots()
        .listen((snap) {
      outgoing.assignAll(snap.docs.map((d) => (d.data()['to'] ?? '') as String));
    }, onError: (Object e) => debugPrint('outgoing: $e')));

    _subs.add(_db.collection('users').doc(me).collection('hiddenFrom').snapshots().listen((snap) {
      hiddenFrom
        ..clear()
        ..addAll(snap.docs.map((d) => d.id));
      st.prefs.setStringList('fr_hidden', hiddenFrom.toList());
    }, onError: (Object e) => debugPrint('hiddenFrom: $e')));

    _lastCheerSeen = st.prefs.getString('fr_last_cheer');
    _subs.add(_db
        .collection('users')
        .doc(me)
        .collection('cheers')
        .orderBy('at', descending: true)
        .limit(1)
        .snapshots()
        .listen((snap) {
      if (snap.docs.isEmpty) return;
      final d = snap.docs.first;
      if (d.data()['at'] == null) return; // لم يؤكَّد من الخادم بعد
      if (d.id == _lastCheerSeen) return;
      final first = _lastCheerSeen == null;
      _lastCheerSeen = d.id;
      st.prefs.setString('fr_last_cheer', d.id);
      if (!first) {
        toast('تشجيع من صديق ❤️', '${d.data()['fromName'] ?? 'صديقك'} يشجّعك على الاستمرار.');
      }
    }, onError: (Object e) => debugPrint('cheers: $e')));
  }

  void _onFriendships(QuerySnapshot<Map<String, dynamic>> snap) {
    final me = uid!;
    final current = <String, String>{}; // friendUid → fid
    for (final d in snap.docs) {
      final members = List<String>.from((d.data()['members'] ?? []) as List);
      final other = members.firstWhere((m) => m != me, orElse: () => '');
      if (other.isNotEmpty) current[other] = d.id;
    }
    // إزالة من لم يعد صديقاً
    for (final f in List<FriendInfo>.from(friends)) {
      if (!current.containsKey(f.uid)) {
        for (final s in _friendSubs.remove(f.uid) ?? <StreamSubscription<dynamic>>[]) {
          s.cancel();
        }
        friends.remove(f);
      }
    }
    // إضافة الجدد
    current.forEach((fuid, fid) {
      final idx = friends.indexWhere((f) => f.uid == fuid);
      if (idx >= 0) {
        friends[idx].fid = fid;
      } else {
        friends.add(FriendInfo(fuid, fid: fid));
      }
      if (!_friendSubs.containsKey(fuid)) _watchFriend(fuid);
    });
    friends.refresh();
    _saveCache();
  }

  void _watchFriend(String fuid) {
    final subs = <StreamSubscription<dynamic>>[];
    subs.add(_db.collection('users').doc(fuid).snapshots().listen((s) {
      final m = s.data();
      if (m == null) return;
      _patch(fuid, (f) {
        f.name = (m['displayName'] ?? f.name) as String;
        f.avatar = (m['avatar'] ?? f.avatar) as String;
      });
    }, onError: (Object e) => debugPrint('friend profile: $e')));
    subs.add(_db
        .collection('users')
        .doc(fuid)
        .collection('progress')
        .orderBy('date', descending: true)
        .limit(1)
        .snapshots()
        .listen((s) {
      _retryTimers.remove(fuid)?.cancel();
      if (s.docs.isEmpty) return;
      final m = s.docs.first.data();
      _patch(fuid, (f) {
        f.hidden = false;
        f.date = (m['date'] ?? '') as String;
        f.completed = ((m['completedTasks'] ?? 0) as num).toInt();
        f.total = ((m['totalTasks'] ?? 0) as num).toInt();
        f.percent = ((m['completionPercentage'] ?? 0) as num).toInt();
        f.streak = ((m['currentStreak'] ?? f.streak) as num).toInt();
        f.points = ((m['totalPoints'] ?? f.points) as num).toInt();
        f.quranToday = ((m['quranToday'] ?? 0) as num).toInt();
        f.quranTotal = ((m['quranTotal'] ?? 0) as num).toInt();
        f.tasks = ((m['tasks'] ?? []) as List)
            .map((e) => FriendTask.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
        final ts = m['updatedAt'];
        f.syncedAtMs = ts is Timestamp ? ts.millisecondsSinceEpoch : (f.syncedAtMs == 0 ? DateTime.now().millisecondsSinceEpoch : f.syncedAtMs);
      });
    }, onError: (Object e) {
      debugPrint('friend progress: $e');
      if (!e.toString().contains('permission-denied')) return;
      // الصديق أخفى تقدّمه عني: امسح ما كان معروضاً وأعد المحاولة لاحقاً (قد يُظهره مجدداً)
      _patch(fuid, (f) {
        f.hidden = true;
        f.date = '';
        f.completed = 0;
        f.total = 0;
        f.percent = 0;
        f.tasks = [];
        f.quranToday = 0;
        f.quranTotal = 0;
        f.points = 0;
        f.streak = 0;
      });
      _retryTimers[fuid]?.cancel();
      _retryTimers[fuid] = Timer(const Duration(seconds: 45), () {
        if (!friends.any((f) => f.uid == fuid)) return;
        for (final s in _friendSubs.remove(fuid) ?? <StreamSubscription<dynamic>>[]) {
          s.cancel();
        }
        _watchFriend(fuid);
      });
    }));
    _friendSubs[fuid] = subs;
  }

  void _patch(String fuid, void Function(FriendInfo) fn) {
    final idx = friends.indexWhere((f) => f.uid == fuid);
    if (idx < 0) return;
    fn(friends[idx]);
    friends.refresh();
    _saveCache();
  }

  // ───────── الإجراءات ─────────
  /// يستخرج كود الصداقة من نص (كود مباشر أو رابط/QR)
  static String? parseCode(String raw) {
    final m = RegExp(r'ZAD-?\s*(\d{5})', caseSensitive: false)
        .firstMatch(normalizeDigits(raw).toUpperCase());
    return m == null ? null : 'ZAD-${m.group(1)}';
  }

  /// يعيد رسالة نجاح/خطأ جاهزة للعرض
  Future<String> addByCode(String raw) async {
    final me = uid;
    if (me == null) return 'الاتصال غير متاح الآن. حاول عندما يتوفر الإنترنت.';
    final code = parseCode(raw);
    if (code == null) return 'كود غير صالح. الشكل الصحيح: ZAD-12345';
    if (code == myCode.value) return 'هذا كودك أنت، لا يمكنك إضافة نفسك.';
    busy.value = true;
    try {
      final snap = await _db.collection('codes').doc(code).get().timeout(const Duration(seconds: 15));
      if (!snap.exists) return 'لا يوجد مستخدم بهذا الكود.';
      final other = (snap.data()?['uid'] ?? '') as String;
      if (other.isEmpty || other == me) return 'هذا كودك أنت، لا يمكنك إضافة نفسك.';
      if (friends.any((f) => f.uid == other)) return 'هذا الشخص من رفقائك بالفعل.';
      if (outgoing.contains(other)) return 'أرسلت له طلباً من قبل، بانتظار قبوله.';
      final incoming = requests.where((r) => r.fromUid == other);
      if (incoming.isNotEmpty) {
        await accept(incoming.first);
        return 'كان قد أرسل لك طلباً، فأصبحتما رفيقين الآن.';
      }
      await _db.collection('friendRequests').doc('${me}_$other').set({
        'from': me,
        'to': other,
        'fromName': displayName.length > 30 ? displayName.substring(0, 30) : displayName,
        'fromAvatar': app.avatar.value,
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
      }).timeout(const Duration(seconds: 15));
      return 'تم إرسال طلب الصداقة.';
    } on TimeoutException {
      return 'انتهت مهلة الاتصال. حاول مرة أخرى.';
    } catch (e) {
      debugPrint('addByCode: $e');
      return 'تعذّر إرسال الطلب. تأكد من الاتصال وحاول مجدداً.';
    } finally {
      busy.value = false;
    }
  }

  Future<void> accept(FriendRequestInfo r) async {
    final me = uid;
    if (me == null) return;
    try {
      final batch = _db.batch();
      batch.set(_db.collection('friendships').doc(r.id), {
        'members': [r.fromUid, me],
        'requestId': r.id,
        'createdAt': FieldValue.serverTimestamp(),
      });
      batch.delete(_db.collection('friendRequests').doc(r.id));
      await batch.commit().timeout(const Duration(seconds: 15));
      markDirty();
    } catch (e) {
      debugPrint('accept: $e');
      toast('تعذّر القبول', 'تأكد من الاتصال وحاول مجدداً.');
    }
  }

  Future<void> reject(FriendRequestInfo r) async {
    try {
      await _db.collection('friendRequests').doc(r.id).delete().timeout(const Duration(seconds: 15));
    } catch (e) {
      toast('تعذّر الرفض', 'تأكد من الاتصال وحاول مجدداً.');
    }
  }

  /// إخفاء تقدّمي عن صديق معيّن (أو إظهاره من جديد). يُطبَّق على الخادم عبر قواعد الأمان.
  Future<void> setHiddenFrom(FriendInfo f, bool hide) async {
    final me = uid;
    if (me == null || !online.value) {
      toast('تحتاج إلى إنترنت', 'يتم تطبيق هذا الإعداد على الخادم.');
      return;
    }
    try {
      final ref = _db.collection('users').doc(me).collection('hiddenFrom').doc(f.uid);
      if (hide) {
        await ref.set({'at': FieldValue.serverTimestamp()}).timeout(const Duration(seconds: 15));
        hiddenFrom.add(f.uid);
      } else {
        await ref.delete().timeout(const Duration(seconds: 15));
        hiddenFrom.remove(f.uid);
      }
      st.prefs.setStringList('fr_hidden', hiddenFrom.toList());
      toast(hide ? 'تم الإخفاء' : 'تم الإظهار',
          hide ? '${f.name} لن يرى تقدّمك بعد الآن.' : '${f.name} يرى تقدّمك مجدداً.');
    } catch (e) {
      toast('تعذّر التنفيذ', 'تأكد من الاتصال وحاول مجدداً.');
    }
  }

  Future<void> removeFriend(FriendInfo f) async {
    try {
      await _db.collection('friendships').doc(f.fid).delete().timeout(const Duration(seconds: 15));
    } catch (e) {
      toast('تعذّرت الإزالة', 'تأكد من الاتصال وحاول مجدداً.');
    }
  }

  bool cheeredToday(String friendUid) => st.prefs.getString('fr_cheer_$friendUid') == app.todayKey.value;

  Future<void> cheer(FriendInfo f) async {
    final me = uid;
    if (me == null) return;
    if (cheeredToday(f.uid)) {
      toast('وصلت رسالتك', 'شجّعت ${f.name} اليوم بالفعل.');
      return;
    }
    try {
      await _db.collection('users').doc(f.uid).collection('cheers').add({
        'from': me,
        'fromName': displayName.length > 30 ? displayName.substring(0, 30) : displayName,
        'at': FieldValue.serverTimestamp(),
      }).timeout(const Duration(seconds: 15));
      await st.prefs.setString('fr_cheer_${f.uid}', app.todayKey.value);
      friends.refresh();
      toast('شجّعت ${f.name} ❤️', 'سيصله تشجيعك فور فتح التطبيق.');
    } catch (e) {
      toast('تعذّر الإرسال', 'تأكد من الاتصال وحاول مجدداً.');
    }
  }

  // ───────── التخزين المؤقت (لعرض آخر ما تمت مزامنته دون إنترنت) ─────────
  void _loadCache() {
    try {
      myCode.value = st.prefs.getString('fr_code') ?? '';
      hiddenFrom.addAll(st.prefs.getStringList('fr_hidden') ?? const []);
      final ms = st.prefs.getInt('fr_last_sync');
      if (ms != null) lastSync.value = DateTime.fromMillisecondsSinceEpoch(ms);
      final raw = st.prefs.getString('fr_cache');
      if (raw == null) return;
      final m = jsonDecode(raw) as Map<String, dynamic>;
      friends.assignAll(((m['friends'] ?? []) as List)
          .map((e) => FriendInfo.fromJson(Map<String, dynamic>.from(e as Map))));
      requests.assignAll(((m['requests'] ?? []) as List)
          .map((e) => FriendRequestInfo.fromJson(Map<String, dynamic>.from(e as Map))));
    } catch (_) {}
  }

  void _saveCache() {
    try {
      st.prefs.setString(
          'fr_cache',
          jsonEncode({
            'friends': friends.map((e) => e.toJson()).toList(),
            'requests': requests.map((e) => e.toJson()).toList(),
          }));
    } catch (_) {}
  }
}
