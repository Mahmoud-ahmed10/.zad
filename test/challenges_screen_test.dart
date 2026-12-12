import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zad/controllers/activity_controller.dart';
import 'package:zad/controllers/app_controller.dart';
import 'package:zad/controllers/challenge_controller.dart';
import 'package:zad/controllers/quran_controller.dart';
import 'package:zad/screens/challenges_screen.dart';
import 'package:zad/services/storage_service.dart';

void main() {
  testWidgets(
      'ChallengesScreen renders all tabs and creates/toggles challenges',
      timeout: const Timeout(Duration(seconds: 20)), (tester) async {
    GoogleFonts.config.allowRuntimeFetching = false;
    late Directory tempDir;

    await tester.runAsync(() async {
      tempDir = await Directory.systemTemp.createTemp('zad_test_');
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/path_provider'),
        (call) async => tempDir.path,
      );
      SharedPreferences.setMockInitialValues({});
      Get.testMode = true;
      await Get.putAsync<StorageService>(() => StorageService().init());
      Get.put(AppController(), permanent: true);
      Get.put(QuranController(), permanent: true);
      Get.put(ActivityController(), permanent: true);
      Get.put(ChallengeController(), permanent: true);
    });

    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(GetMaterialApp(
      locale: const Locale('ar'),
      fallbackLocale: const Locale('ar'),
      supportedLocales: const [Locale('ar')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: ThemeData(useMaterial3: true),
      home: const Directionality(
        textDirection: TextDirection.rtl,
        child: ChallengesScreen(),
      ),
    ));
    await tester.pumpAndSettle();

    // Daily tab: start a challenge
    await tester.tap(find.text('ابدأ التحدي').first);
    await tester.pumpAndSettle();

    // Switch to Weekly
    await tester.tap(find.text('أسبوعية'));
    await tester.pumpAndSettle();

    // Switch to Special
    await tester.tap(find.text('خاصة'));
    await tester.pumpAndSettle();

    // Switch to Personal
    await tester.tap(find.text('شخصية'));
    await tester.pumpAndSettle();

    // Open create challenge sheet
    await tester.tap(find.text('أنشئ تحدّياً خاصاً بك'));
    await tester.pumpAndSettle();

    // Enter title and submit
    await tester.enterText(find.byType(TextField).first, 'تحدي تجريبي');
    await tester.tap(find.text('إنشاء التحدي'));
    await tester.pumpAndSettle();

    expect(find.text('تحدي تجريبي'), findsOneWidget);

    // Start and complete personal challenge
    await tester.tap(find.text('ابدأ التحدي'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('سجّل إنجاز اليوم'));
    await tester.pumpAndSettle();

    await tester.runAsync(() async {
      Get.find<AppController>().onClose();
      Get.reset();
      await Hive.close().timeout(const Duration(seconds: 2), onTimeout: () => <void>[]);
      try {
        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
      } catch (_) {}
    });
  });
}
