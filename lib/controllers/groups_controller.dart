import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

import '../core/ui_helpers.dart' show normalizeDigits;
import '../core/utils.dart';
import '../services/cloud_service.dart';
import '../services/storage_service.dart';
import 'activity_controller.dart';
import 'app_controller.dart';

enum GroupsStatus { notConfigured, idle, connecting, ready, offline, error }

/// «صحبة الخير»: مجموعات خاصة بتحديات عبادة مشتركة.
/// محلّي أولاً: يُحفظ تقدّمك وآخر ما وصل من المجموعة على الجهاز، ويُرفع الملخّص عند توفّر الإنترنت.
/// لا يلمس أي بيانات أو شاشات قائمة؛ يقرأ فقط من ActivityController.
class GroupsController extends GetxController {
  final StorageService st = Get.find<StorageService>();
  final CloudService cloud = Get.find<CloudService>();
  ActivityController get act => Get.find<ActivityController>();
  AppController get app => Get.find<AppController>();

  final status = GroupsStatus.idle.obs;
  final errorText = ''.obs;
  final busy = false.obs;

  /// يزداد عند أي تغيير في البيانات (تعتمد عليه الواجهات)
  final version = 0.obs;

  /// {id, name, icon, code, adminId}
  final List<Map<String, dynamic>> groups = [];

  /// gid → [{uid, name, avatar}]
  final Map<String, List<Map<String, dynamic>>> members = {};

  /// gid → [{id, title, description, target, period, startKey, endKey, link}]
  final Map<String, List<Map<String, dynamic>>> challenges = {};

  /// gid → {'cid|uid|periodKey': count}
  final Map<String, Map<String, int>> progress = {};

  /// عدّادات يدوية محلية: 'gid|cid|periodKey' → count
  final Map<String, int> _manual = {};
  final Map<String, int> _lastPushed = {};

  String? uid;
  bool _booting = false;
  bool _started = false;
  Timer? _saveT;
  StreamSubscription<dynamic>? _mineSub;
  final Map<String, List<StreamSubscription<dynamic>>> _subs = {};
  final Set<String> _mineIds = {};

  FirebaseFirestore get _db => cloud.db;

  @override
  void onInit() {
    super.onInit();
    _loadCache();
  }

  @override
  void onClose() {
    _mineSub?.cancel();
    for (final l in _subs.values) {
      for (final s in l) {
        s.cancel();
      }
    }
    _saveT?.cancel();
    super.onClose();
  }

  void _changed() {
    version.value++;
    _saveT?.cancel();
    _saveT = Timer(const Duration(seconds: 2), _saveCache);
  }

  // ───────── الكاش المحلي ─────────
  void _loadCache() {
    try {
      final m = st.prefs.getString('gr_manual');
      if (m != null) {
        (jsonDecode(m) as Map).forEach((k, v) => _manual[k as String] = (v as num).toInt());
      }
      final raw = st.prefs.getString('gr_cache');
      if (raw == null) return;
      final j = jsonDecode(raw) as Map<String, dynamic>;
      groups.addAll(((j['groups'] ?? []) as List).map((e) => Map<String, dynamic>.from(e as Map)));
      ((j['members'] ?? {}) as Map).forEach((k, v) {
        members[k as String] =
            (v as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
      });
      ((j['challenges'] ?? {}) as Map).forEach((k, v) {
        challenges[k as String] =
            (v as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
      });
      ((j['progress'] ?? {}) as Map).forEach((k, v) {
        progress[k as String] =
            (v as Map).map((a, b) => MapEntry(a as String, (b as num).toInt()));
      });
    } catch (e) {
      debugPrint('ZAD groups: cache load failed → $e');
    }
  }

  Future<void> _saveCache() async {
    try {
      await st.prefs.setString(
          'gr_cache',
          jsonEncode({
            'groups': groups,
            'members': members,
            'challenges': challenges,
            'progress': progress,
          }));
      await st.prefs.setString('gr_manual', jsonEncode(_manual));
    } catch (_) {}
  }

  // ───────── التشغيل ─────────
  /// عند إقلاع التطبيق: لا اتصال إطلاقاً إلا إذا كان المستخدم منضمّاً لمجموعات.
  void start() {
    if (_started) return;
    _started = true;
    if (!cloud.ready) {
      status.value = GroupsStatus.notConfigured;
      return;
    }
    ever(app.todayKey, (_) {
      _resubscribeProgress();
      _pushLinked();
    });
    debounce(act.version, (_) => _pushLinked(), time: const Duration(seconds: 2));
    if (groups.isNotEmpty) ensureConnected();
  }

  Future<bool> _isOnline() async {
    try {
      final r = await Connectivity().checkConnectivity();
      return r.any((e) => e != ConnectivityResult.none);
    } catch (_) {
      return true;
    }
  }

  /// يُستدعى عند فتح الشاشة (وعند الإقلاع إن كانت هناك مجموعات)
  Future<void> ensureConnected() async {
    if (!cloud.ready) {
      status.value = GroupsStatus.notConfigured;
      return;
    }
    if (uid != null || _booting) return;
    _booting = true;
    status.value = GroupsStatus.connecting;
    try {
      if (!await _isOnline()) {
        status.value = GroupsStatus.offline;
        return;
      }
      uid = await cloud.signIn().timeout(const Duration(seconds: 20));
      if (uid == null) throw Exception('no uid');
      _listenMine();
      status.value = GroupsStatus.ready;
      errorText.value = '';
    } catch (e) {
      debugPrint('ZAD groups: boot failed → $e');
      uid = null;
      errorText.value = _explain(e);
      status.value = GroupsStatus.error;
    } finally {
      _booting = false;
    }
  }

  String _explain(Object e) {
    final s = e.toString();
    if (s.contains('permission-denied')) return 'قواعد الأمان الجديدة غير منشورة بعد في Firestore.';
    if (s.contains('operation-not-allowed') || s.contains('admin-restricted')) {
      return 'فعّل «Anonymous» من Authentication في Firebase Console.';
    }
    return 'تعذّر الاتصال بالخادم حالياً. حاول لاحقاً.';
  }

  String get myName =>
      app.userName.value.trim().isEmpty ? 'ضيف الرحمن' : app.userName.value.trim();

  // ───────── الاستماع ─────────
  void _listenMine() {
    _mineSub?.cancel();
    _mineSub = _db.collection('users').doc(uid).collection('groups').snapshots().listen((qs) {
      final ids = qs.docs.map((d) => d.id).toSet();
      for (final id in ids) {
        if (!_mineIds.contains(id)) _listenGroup(id);
      }
      for (final id in _mineIds.toList()) {
        if (!ids.contains(id)) _dropLocal(id);
      }
      _mineIds
        ..clear()
        ..addAll(ids);
    }, onError: (e) {
      debugPrint('ZAD groups: mine listen error → $e');
    });
  }

  void _listenGroup(String gid) {
    final ref = _db.collection('groups').doc(gid);
    final list = <StreamSubscription<dynamic>>[];
    _subs[gid]?.forEach((s) => s.cancel());
    _subs[gid] = list;

    list.add(ref.snapshots().listen((d) {
      _retries[gid] = 0;
      if (!d.exists) {
        _forget(gid);
        return;
      }
      final m = d.data()!;
      final g = {
        'id': gid,
        'name': (m['name'] ?? '') as String,
        'icon': (m['icon'] ?? '🌙') as String,
        'code': (m['code'] ?? '') as String,
        'adminId': (m['adminId'] ?? '') as String,
      };
      final i = groups.indexWhere((e) => e['id'] == gid);
      if (i >= 0) {
        groups[i] = g;
      } else {
        groups.add(g);
      }
      _changed();
    }, onError: (e) {
      // قد يصل الاستماع للخادم قبل اكتمال كتابة العضوية (بعد الإنشاء/الانضمام مباشرة)،
      // لذلك نعيد المحاولة عدة مرات قبل اعتبار أنني أُزيلت من المجموعة.
      if (!e.toString().contains('permission-denied')) return;
      final n = _retries[gid] = (_retries[gid] ?? 0) + 1;
      if (n <= 4) {
        Future.delayed(Duration(seconds: 2 * n), () {
          if (_mineIds.contains(gid)) _listenGroup(gid);
        });
      } else {
        _forget(gid);
      }
    }));

    list.add(ref.collection('members').snapshots().listen((qs) {
      members[gid] = qs.docs.map((d) {
        final m = d.data();
        return {
          'uid': d.id,
          'name': (m['name'] ?? 'عضو') as String,
          'avatar': (m['avatar'] ?? 'mosque') as String,
        };
      }).toList();
      _changed();
      // حدّث اسمي إن تغيّر
      final me = qs.docs.where((d) => d.id == uid).toList();
      if (me.isNotEmpty && me.first.data()['name'] != myName) {
        ref.collection('members').doc(uid).update({'name': myName, 'avatar': app.avatar.value}).catchError((_) {});
      }
    }, onError: (_) {}));

    list.add(ref.collection('challenges').snapshots().listen((qs) {
      challenges[gid] = qs.docs.map((d) {
        final m = d.data();
        return {
          'id': d.id,
          'title': (m['title'] ?? '') as String,
          'description': (m['description'] ?? '') as String,
          'target': ((m['target'] ?? 1) as num).toInt(),
          'period': (m['period'] ?? 'daily') as String,
          'startKey': (m['startKey'] ?? '') as String,
          'endKey': (m['endKey'] ?? '') as String,
          'link': (m['link'] ?? '') as String,
        };
      }).toList()
        ..sort((a, b) => (a['startKey'] as String).compareTo(b['startKey'] as String));
      _changed();
      _pushLinked();
    }, onError: (_) {}));

    _listenProgress(gid);
  }

  void _listenProgress(String gid) {
    final today = app.today;
    final keys = {dateKey(today), dateKey(_weekStart(today))}.toList();
    final sub = _db
        .collection('groups')
        .doc(gid)
        .collection('progress')
        .where('periodKey', whereIn: keys)
        .snapshots()
        .listen((qs) {
      final map = <String, int>{};
      for (final d in qs.docs) {
        final m = d.data();
        map['${m['cid']}|${m['userId']}|${m['periodKey']}'] = ((m['count'] ?? 0) as num).toInt();
      }
      progress[gid] = map;
      _changed();
    }, onError: (_) {});
    final l = _subs[gid] ??= [];
    // الاشتراك الأخير في القائمة هو التقدّم دائماً
    l.add(sub);
    _progressSub[gid]?.cancel();
    _progressSub[gid] = sub;
  }

  final Map<String, StreamSubscription<dynamic>> _progressSub = {};
  final Map<String, int> _retries = {};

  void _resubscribeProgress() {
    if (uid == null) return;
    for (final gid in _mineIds) {
      _listenProgress(gid);
    }
  }

  void _dropLocal(String gid) {
    _subs.remove(gid)?.forEach((s) => s.cancel());
    _progressSub.remove(gid);
    groups.removeWhere((g) => g['id'] == gid);
    members.remove(gid);
    challenges.remove(gid);
    progress.remove(gid);
    _changed();
  }

  /// المجموعة لم تعد متاحة لي: أزلها محلياً ومن فهرسي
  void _forget(String gid) {
    _dropLocal(gid);
    _mineIds.remove(gid);
    if (uid != null) {
      _db.collection('users').doc(uid).collection('groups').doc(gid).delete().catchError((_) {});
    }
  }

  // ───────── الفترات والتقدّم ─────────
  DateTime _weekStart(DateTime d) => addDays(d, -((d.weekday - 6) % 7)); // السبت أول الأسبوع

  String periodKeyOf(Map<String, dynamic> ch) {
    final t = app.today;
    return dateKey(ch['period'] == 'weekly' ? _weekStart(t) : t);
  }

  bool isActive(Map<String, dynamic> ch) {
    final k = dateKey(app.today);
    return k.compareTo(ch['startKey'] as String) >= 0 && k.compareTo(ch['endKey'] as String) <= 0;
  }

  bool isLinked(Map<String, dynamic> ch) =>
      (ch['link'] as String).isNotEmpty && act.defs.any((d) => d.id == ch['link']);

  int _linkedCount(Map<String, dynamic> ch) {
    final id = ch['link'] as String;
    final t = app.today;
    final target = (ch['target'] as num).toInt();
    var n = 0;
    if (ch['period'] == 'weekly') {
      for (var d = _weekStart(t); !d.isAfter(t); d = addDays(d, 1)) {
        n += act.countOn(id, d);
      }
    } else {
      n = act.countOn(id, t);
    }
    // لا يتجاوز الهدف: ٥ من ٥ حتى لو فعلت أكثر في العبادة نفسها
    return n > target ? target : n;
  }

  /// تقدّمي أنا (من عباداتي المحلية إن كان التحدي مربوطاً، وإلا من العدّاد اليدوي)
  int myCount(String gid, Map<String, dynamic> ch) {
    version.value;
    act.version.value;
    if (isLinked(ch)) return _linkedCount(ch);
    final key = '$gid|${ch['id']}|${periodKeyOf(ch)}';
    final cap = (ch['target'] as num).toInt();
    if (_manual.containsKey(key)) return _manual[key]!.clamp(0, cap);
    return progress[gid]?['${ch['id']}|$uid|${periodKeyOf(ch)}'] ?? 0;
  }

  int countOf(String gid, Map<String, dynamic> ch, String memberUid) {
    if (memberUid == uid) return myCount(gid, ch);
    version.value;
    return progress[gid]?['${ch['id']}|$memberUid|${periodKeyOf(ch)}'] ?? 0;
  }

  void bump(String gid, Map<String, dynamic> ch, int delta) {
    if (isLinked(ch) || !isActive(ch)) return;
    final key = '$gid|${ch['id']}|${periodKeyOf(ch)}';
    final v = (myCount(gid, ch) + delta).clamp(0, (ch['target'] as num).toInt());
    _manual[key] = v;
    _changed();
    _push(gid, ch, v);
  }

  void _push(String gid, Map<String, dynamic> ch, int count) {
    if (uid == null || !cloud.ready) return;
    final pk = periodKeyOf(ch);
    final cid = ch['id'];
    _lastPushed['$gid|$cid|$pk'] = count;
    // Firestore يضع الكتابة في قائمة انتظار محلية ويرفعها عند عودة الإنترنت
    _db.collection('groups').doc(gid).collection('progress').doc('${cid}_${uid}_$pk').set({
      'cid': cid,
      'userId': uid,
      'periodKey': pk,
      'count': count,
      'updatedAt': FieldValue.serverTimestamp(),
    }).catchError((e) => debugPrint('ZAD groups: push failed → $e'));
  }

  /// ارفع تقدّم التحديات المربوطة بعباداتي اليومية (تلقائي)
  void _pushLinked() {
    if (uid == null) return;
    for (final g in groups) {
      final gid = g['id'] as String;
      for (final ch in challenges[gid] ?? const <Map<String, dynamic>>[]) {
        if (!isActive(ch) || !isLinked(ch)) continue;
        final c = _linkedCount(ch);
        final k = '$gid|${ch['id']}|${periodKeyOf(ch)}';
        if (_lastPushed[k] != c) _push(gid, ch, c);
      }
    }
  }

  // ───────── إنشاء مجموعة / انضمام ─────────
  Future<String?> _needOnline() async {
    if (!cloud.ready) return 'ميزة المجموعات غير مفعّلة بعد (إعداد Firebase).';
    if (!await _isOnline()) return 'تحتاج إلى اتصال بالإنترنت لهذه الخطوة.';
    await ensureConnected();
    if (uid == null) return errorText.value.isEmpty ? 'تعذّر الاتصال بالخادم.' : errorText.value;
    return null;
  }

  Map<String, dynamic> _memberDoc(String code) => {
        'userId': uid,
        'name': myName.length > 30 ? myName.substring(0, 30) : myName,
        'avatar': app.avatar.value,
        'code': code,
        'joinedAt': FieldValue.serverTimestamp(),
      };

  /// يعيد رسالة خطأ أو null عند النجاح
  Future<String?> createGroup(String name, String icon) async {
    final err = await _needOnline();
    if (err != null) return err;
    busy.value = true;
    try {
      final rnd = Random.secure();
      String? code;
      for (var i = 0; i < 12 && code == null; i++) {
        final c = 'GRP-${100000 + rnd.nextInt(900000)}';
        final t = await _db.collection('groupCodes').doc(c).get().timeout(const Duration(seconds: 15));
        if (!t.exists) code = c;
      }
      if (code == null) return 'تعذّر توليد رمز الدعوة، أعد المحاولة.';
      final gref = _db.collection('groups').doc();
      final b = _db.batch();
      b.set(gref, {
        'name': name,
        'icon': icon,
        'code': code,
        'adminId': uid,
        'createdAt': FieldValue.serverTimestamp(),
      });
      b.set(_db.collection('groupCodes').doc(code), {'gid': gref.id, 'adminId': uid});
      b.set(gref.collection('members').doc(uid), _memberDoc(code));
      b.set(_db.collection('users').doc(uid).collection('groups').doc(gref.id),
          {'gid': gref.id, 'joinedAt': FieldValue.serverTimestamp()});
      await b.commit().timeout(const Duration(seconds: 20));
      return null;
    } catch (e) {
      return _explain(e);
    } finally {
      busy.value = false;
    }
  }

  Future<String?> joinGroup(String rawCode) async {
    final err = await _needOnline();
    if (err != null) return err;
    final code = normalizeDigits(rawCode.trim().toUpperCase().replaceAll(' ', ''));
    final full = code.startsWith('GRP-') ? code : 'GRP-$code';
    if (!RegExp(r'^GRP-[0-9]{6}$').hasMatch(full)) return 'الرمز غير صحيح. مثال: GRP-123456';
    busy.value = true;
    try {
      final c = await _db.collection('groupCodes').doc(full).get().timeout(const Duration(seconds: 15));
      if (!c.exists) return 'لم نجد مجموعة بهذا الرمز.';
      final gid = c.data()!['gid'] as String;
      if (_mineIds.contains(gid)) return 'أنت عضو في هذه المجموعة بالفعل.';
      final b = _db.batch();
      b.set(_db.collection('groups').doc(gid).collection('members').doc(uid), _memberDoc(full));
      b.set(_db.collection('users').doc(uid).collection('groups').doc(gid),
          {'gid': gid, 'joinedAt': FieldValue.serverTimestamp()});
      await b.commit().timeout(const Duration(seconds: 20));
      return null;
    } catch (e) {
      return _explain(e);
    } finally {
      busy.value = false;
    }
  }

  Future<String?> leaveGroup(String gid) async {
    final err = await _needOnline();
    if (err != null) return err;
    try {
      final b = _db.batch();
      b.delete(_db.collection('groups').doc(gid).collection('members').doc(uid));
      b.delete(_db.collection('users').doc(uid).collection('groups').doc(gid));
      await b.commit().timeout(const Duration(seconds: 20));
      _dropLocal(gid);
      _mineIds.remove(gid);
      return null;
    } catch (e) {
      return _explain(e);
    }
  }

  // ───────── المشرف ─────────
  bool isAdminOf(String gid) =>
      uid != null && groups.any((g) => g['id'] == gid && g['adminId'] == uid);

  Future<String?> saveChallenge(String gid, String? cid, Map<String, dynamic> data) async {
    final err = await _needOnline();
    if (err != null) return err;
    try {
      final ref = _db.collection('groups').doc(gid).collection('challenges');
      final doc = cid == null ? ref.doc() : ref.doc(cid);
      await doc.set({
        ...data,
        if (cid == null) 'createdAt': FieldValue.serverTimestamp(),
      }).timeout(const Duration(seconds: 15));
      return null;
    } catch (e) {
      return _explain(e);
    }
  }

  Future<String?> deleteChallenge(String gid, String cid) async {
    final err = await _needOnline();
    if (err != null) return err;
    try {
      final g = _db.collection('groups').doc(gid);
      final old = await g.collection('progress').where('cid', isEqualTo: cid).get();
      final b = _db.batch();
      for (final d in old.docs) {
        b.delete(d.reference);
      }
      b.delete(g.collection('challenges').doc(cid));
      await b.commit().timeout(const Duration(seconds: 20));
      return null;
    } catch (e) {
      return _explain(e);
    }
  }

  Future<String?> removeMember(String gid, String memberUid) async {
    final err = await _needOnline();
    if (err != null) return err;
    try {
      await _db
          .collection('groups')
          .doc(gid)
          .collection('members')
          .doc(memberUid)
          .delete()
          .timeout(const Duration(seconds: 15));
      return null;
    } catch (e) {
      return _explain(e);
    }
  }

  Future<String?> deleteGroup(String gid) async {
    final err = await _needOnline();
    if (err != null) return err;
    try {
      final g = _db.collection('groups').doc(gid);
      final code = groups.firstWhere((e) => e['id'] == gid)['code'] as String;
      Future<void> wipe(CollectionReference<Map<String, dynamic>> c, {String? except}) async {
        final qs = await c.get();
        for (var i = 0; i < qs.docs.length; i += 400) {
          final b = _db.batch();
          for (final d in qs.docs.skip(i).take(400)) {
            if (d.id != except) b.delete(d.reference);
          }
          await b.commit();
        }
      }

      await wipe(g.collection('progress'));
      await wipe(g.collection('challenges'));
      await wipe(g.collection('members'), except: uid);
      final b = _db.batch();
      b.delete(g);
      b.delete(_db.collection('groupCodes').doc(code));
      await b.commit().timeout(const Duration(seconds: 20));
      await g.collection('members').doc(uid).delete().catchError((_) {});
      await _db.collection('users').doc(uid).collection('groups').doc(gid).delete().catchError((_) {});
      _dropLocal(gid);
      _mineIds.remove(gid);
      return null;
    } catch (e) {
      return _explain(e);
    }
  }
}
