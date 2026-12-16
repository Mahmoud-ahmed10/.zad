import 'package:flutter/foundation.dart';
import 'package:firebase_core/firebase_core.dart';

/// إعدادات Firebase لميزة «رفقاء الرحلة».
///
/// املأ القيم من: Firebase Console ← Project settings ← Your apps.
/// ما دامت القيم الافتراضية كما هي (YOUR_...) تبقى الميزة غير مفعّلة،
/// ويعمل التطبيق كله بشكل طبيعي دون إنترنت.
class ZadFirebaseOptions {
  ZadFirebaseOptions._();

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyAGIZHfw1PGHBI-5wfYDLYa7rCcuHCmCkY',
    appId: '1:476399734601:android:4d22e0319e3ee6138a9498',
    messagingSenderId: '476399734601',
    projectId: 'zad1-d1eaa',
    storageBucket: 'zad1-d1eaa.firebasestorage.app',
  );
  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyASREGCTmiZWmb-PIbWov0LIL5LCrAx87c',
    appId: '1:476399734601:ios:3410be4da5088dd88a9498',
    messagingSenderId: '476399734601',
    projectId: 'zad1-d1eaa',
    storageBucket: 'zad1-d1eaa.firebasestorage.app',
    iosBundleId: 'com.mahmoudahmed.zad',
  );
  static FirebaseOptions get current =>
      defaultTargetPlatform == TargetPlatform.iOS ? ios : android;

  static bool get isConfigured {
    final o = current;
    return !o.apiKey.startsWith('YOUR_') &&
        !o.appId.startsWith('YOUR_') &&
        !o.projectId.startsWith('YOUR_');
  }
}
