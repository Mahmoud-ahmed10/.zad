import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:get/get.dart';

import 'controllers/achievement_controller.dart';
import 'controllers/adhkar_controller.dart';
import 'controllers/activity_controller.dart';
import 'controllers/app_controller.dart';
import 'controllers/challenge_controller.dart';
import 'controllers/charity_controller.dart';
import 'controllers/friends_controller.dart';
import 'controllers/journey_controller.dart';
import 'controllers/quran_controller.dart';
import 'controllers/groups_controller.dart';
import 'controllers/reader_controller.dart';
import 'controllers/prayer_controller.dart';
import 'controllers/reminder_controller.dart';
import 'controllers/tasbeeh_controller.dart';
import 'core/theme.dart';
import 'screens/main_shell.dart';
import 'screens/onboarding_screen.dart';
import 'services/cloud_service.dart';
import 'services/notification_service.dart';
import 'services/storage_service.dart';

/// الإقلاع السريع: تظهر شاشة البداية فوراً، ثم تُهيّأ البيانات المحلية فقط (سريعة)،
/// وتُؤجَّل الخدمات الثقيلة (الإشعارات، Firebase) إلى ما بعد ظهور أول واجهة.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(const _Boot());
}

Future<void> _initCore() async {
  await Get.putAsync<StorageService>(() => StorageService().init());

  // خدمات تُهيّأ لاحقاً (بعد أول إطار): مسجّلة الآن لتكون متاحة للمتحكمات
  Get.put<NotificationService>(NotificationService(), permanent: true);
  Get.put<CloudService>(CloudService(), permanent: true);

  // المتحكمات (الترتيب مهم: بعضها يعتمد على ما قبله)
  Get.put(AppController(), permanent: true);
  Get.put(ActivityController(), permanent: true);
  Get.put(AdhkarController(), permanent: true);
  Get.put(QuranController(), permanent: true);
  Get.put(QuranReaderController(), permanent: true);
  Get.put(TasbeehController(), permanent: true);
  Get.put(ChallengeController(), permanent: true);
  Get.put(JourneyController(), permanent: true);
  Get.put(CharityController(), permanent: true);
  Get.put(AchievementController(), permanent: true);
  Get.put(PrayerController(), permanent: true);
  Get.put(ReminderController(), permanent: true);
  Get.put(FriendsController(), permanent: true);
  Get.put(GroupsController(), permanent: true);
}

/// الأعمال الثقيلة بعد ظهور الواجهة
Future<void> _initDeferred() async {
  try {
    await Get.find<NotificationService>().init();
    unawaited(Get.find<ReminderController>().startupSetup());
  } catch (_) {}
  try {
    await Get.find<CloudService>().init();
  } catch (_) {}
  Get.find<FriendsController>().start();
  Get.find<GroupsController>().start();
}

class _Boot extends StatefulWidget {
  const _Boot();

  @override
  State<_Boot> createState() => _BootState();
}

class _BootState extends State<_Boot> {
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _initCore().then((_) {
      if (!mounted) return;
      setState(() => _ready = true);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        // ننتظر لحظة بعد أول واجهة حقيقية قبل الأعمال الثقيلة
        Future<void>.delayed(const Duration(milliseconds: 400), _initDeferred);
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!_ready) return const _Splash();
    return const ZadApp();
  }
}

/// شاشة بداية بنفس هوية التطبيق (تظهر خلال أجزاء من الثانية)
class _Splash extends StatelessWidget {
  const _Splash();

  @override
  Widget build(BuildContext context) {
    return const Directionality(
      textDirection: TextDirection.rtl,
      child: ColoredBox(
        color: Color(0xFF0C5844),
        child: Center(
          child: Image(
            image: AssetImage('assets/icon/zad_icon.png'),
            width: 132,
            height: 132,
          ),
        ),
      ),
    );
  }
}

class ZadApp extends StatelessWidget {
  const ZadApp({super.key});

  static Transition transitionFor(TargetPlatform platform) =>
      platform == TargetPlatform.iOS ? Transition.cupertino : Transition.fadeIn;

  static Duration transitionDurationFor(TargetPlatform platform) =>
      Duration(milliseconds: platform == TargetPlatform.iOS ? 300 : 170);

  @override
  Widget build(BuildContext context) {
    final app = Get.find<AppController>();

    return GetMaterialApp(
      title: 'زاد',
      debugShowCheckedModeBanner: false,
      defaultTransition: transitionFor(defaultTargetPlatform),
      transitionDuration: transitionDurationFor(defaultTargetPlatform),
      popGesture: true,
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
      builder: (context, child) => GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
        child: Directionality(
          textDirection: TextDirection.rtl,
          child: child ?? const SizedBox.shrink(),
        ),
      ),
      home: Obx(() =>
          app.onboarded.value ? const MainShell() : const OnboardingScreen()),
    );
  }
}
