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
    apiKey: "AIzaSyAGIZHfw1PGHBI-5wfYDLYa7rCcuHCmCkY",
    appId:
        "1:476399734601:android:082a1ab26ea1637e8a9498", // مثل 1:1234567890:android:abcdef
    messagingSenderId: "476399734601",
    projectId: "zad1-d1eaa",
    storageBucket: "zad1-d1eaa.firebasestorage.app",
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'YOUR_IOS_API_KEY',
    appId: 'YOUR_IOS_APP_ID',
    messagingSenderId: 'YOUR_SENDER_ID',
    projectId: 'YOUR_PROJECT_ID',
    storageBucket: 'YOUR_PROJECT_ID.appspot.com',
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
