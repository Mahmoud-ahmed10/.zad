import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:get/get.dart';

import 'controllers/achievement_controller.dart';
import 'controllers/activity_controller.dart';
import 'controllers/app_controller.dart';
import 'controllers/challenge_controller.dart';
import 'controllers/charity_controller.dart';
import 'controllers/journey_controller.dart';
import 'controllers/quran_controller.dart';
import 'controllers/reminder_controller.dart';
import 'controllers/tasbeeh_controller.dart';
import 'core/theme.dart';
import 'screens/main_shell.dart';
import 'screens/onboarding_screen.dart';
import 'services/notification_service.dart';
import 'services/storage_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

  // الخدمات
  await Get.putAsync<StorageService>(() => StorageService().init());
  await Get.putAsync<NotificationService>(() => NotificationService().init());

  // المتحكمات (الترتيب مهم: بعضها يعتمد على ما قبله)
  Get.put(AppController(), permanent: true);
  Get.put(ActivityController(), permanent: true);
  Get.put(QuranController(), permanent: true);
  Get.put(TasbeehController(), permanent: true);
  Get.put(ChallengeController(), permanent: true);
  Get.put(JourneyController(), permanent: true);
  Get.put(CharityController(), permanent: true);
  Get.put(AchievementController(), permanent: true);
  Get.put(ReminderController(), permanent: true);

  runApp(const ZadApp());
}

class ZadApp extends StatelessWidget {
  const ZadApp({super.key});

  @override
  Widget build(BuildContext context) {
    final app = Get.find<AppController>();

    return GetMaterialApp(
      title: 'زاد',
      debugShowCheckedModeBanner: false,
      locale: const Locale('ar'),
      fallbackLocale: const Locale('ar'),
      supportedLocales: const [Locale('ar')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: ZTheme.light(),
      darkTheme: ZTheme.dark(),
      themeMode: app.themeMode.value,
      builder: (context, child) => Directionality(
        textDirection: TextDirection.rtl,
        child: child ?? const SizedBox.shrink(),
      ),
      home: Obx(() =>
          app.onboarded.value ? const MainShell() : const OnboardingScreen()),
    );
  }
}
