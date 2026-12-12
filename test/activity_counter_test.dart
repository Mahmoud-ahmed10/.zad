import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zad/controllers/activity_controller.dart';
import 'package:zad/controllers/app_controller.dart';
import 'package:zad/controllers/quran_controller.dart';
import 'package:zad/controllers/tasbeeh_controller.dart';
import 'package:zad/services/storage_service.dart';
import 'package:zad/widgets/activity_card.dart';

void main() {
  testWidgets(
      'Activity counters cap at their targets across card taps and Tasbeeh',
      timeout: const Timeout(Duration(seconds: 20)), (tester) async {
    GoogleFonts.config.allowRuntimeFetching = false;
    late Directory tempDir;

    await tester.runAsync(() async {
      tempDir = await Directory.systemTemp.createTemp('zad_counter_test_');
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/path_provider'),
        (call) async => tempDir.path,
      );
      SharedPreferences.setMockInitialValues({});
      Get.testMode = true;
      await Get.putAsync<StorageService>(() => StorageService().init());
      Get.put(AppController(), permanent: true);
      Get.put(ActivityController(), permanent: true);
      Get.put(QuranController(), permanent: true);
      Get.put(TasbeehController(), permanent: true);
    });

    final act = Get.find<ActivityController>();
    final tasbeeh = Get.find<TasbeehController>();
    final prayers = act.defById('prayers')!;
    final tasbeehDef = act.defById('tasbeeh')!;

    await tester.pumpWidget(GetMaterialApp(
      theme: ThemeData(useMaterial3: true),
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          body: Column(
            children: [
              ActivityCard(prayers),
              ActivityCard(tasbeehDef),
            ],
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();

    // Tapping prayers card 8 times must stop at 5/5.
    for (var i = 0; i < 8; i++) {
      await tester.tap(find.text('الصلوات الخمس'));
      await tester.pump();
    }
    expect(act.countToday('prayers'), 5);
    expect(find.text('٥ / ٥'), findsOneWidget);

    // Tapping the reset icon on the prayers card resets prayers back to 0.
    await tester.tap(find.byIcon(Icons.restart_alt_rounded).first);
    await tester.pump();
    expect(act.countToday('prayers'), 0);
    expect(find.text('٠ / ٥'), findsOneWidget);

    // Tapping tasbeeh card (target 100, step 33) 5 times must stop at 100/100 (not 132/100).
    for (var i = 0; i < 5; i++) {
      await tester.tap(find.text('التسبيح'));
      await tester.pump();
    }
    expect(act.countToday('tasbeeh'), 100);
    expect(find.text('١٠٠ / ١٠٠'), findsOneWidget);

    // Direct setCount above target caps at target.
    act.setCount('istighfar', 250);
    expect(act.countToday('istighfar'), 100);

    // Tasbeeh controller tapping past 100 keeps activity capped at 100 while tasbeeh counts rounds.
    tasbeeh.select('d3'); // istighfar
    tasbeeh.tap();
    expect(act.countToday('istighfar'), 100);
    expect(tasbeeh.totalAll.value, 1);

    // Lowering target clamps existing today count.
    act.updateDef(act.defById('istighfar')!, target: 50);
    expect(act.countToday('istighfar'), 50);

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
