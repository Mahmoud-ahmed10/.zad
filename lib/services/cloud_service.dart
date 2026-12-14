import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

import '../firebase_options.dart';

/// بوابة Firebase (تُستخدم لميزة «رفقاء الرحلة» فقط).
/// أي فشل هنا لا يؤثر على بقية التطبيق، فهو يعمل محلياً بالكامل.
class CloudService extends GetxService {
  bool ready = false;

  Future<CloudService> init() async {
    if (!ZadFirebaseOptions.isConfigured) return this;
    try {
      await Firebase.initializeApp(options: ZadFirebaseOptions.current)
          .timeout(const Duration(seconds: 10));
      ready = true;
    } catch (e) {
      debugPrint('ZAD cloud: Firebase init failed → $e');
    }
    return this;
  }

  FirebaseFirestore get db => FirebaseFirestore.instance;

  /// تسجيل دخول مجهول (لا شاشة تسجيل ولا بريد). UID هو هوية الخادم الحقيقية.
  Future<String?> signIn() async {
    if (!ready) return null;
    final auth = FirebaseAuth.instance;
    final user = auth.currentUser ?? (await auth.signInAnonymously()).user;
    return user?.uid;
  }
}
