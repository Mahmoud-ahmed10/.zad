import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/app_controller.dart';
import '../controllers/reminder_controller.dart';
import '../core/theme.dart';
import '../widgets/common.dart';

/// شاشة الترحيب الأولى: تعريف سريع بالرحلة وإدخال الاسم.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _name = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    if (_busy) return;
    setState(() => _busy = true);
    final app = Get.find<AppController>();
    final rem = Get.find<ReminderController>();
    await rem.markPermissionHandled();
    await app.completeOnboarding(_name.text);
    // طلب إذن الإشعارات بعد البدء مباشرة (لا يمنع الاستخدام إن رُفض)
    await rem.requestPermission();
    await rem.reschedule();
  }

  @override
  Widget build(BuildContext context) {
    final z = context.z;
    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [AppColors.deepNight, AppColors.darkGreen, AppColors.emerald],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: CustomPaint(painter: StarPatternPainter(color: AppColors.gold.withOpacity(0.08))),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 130,
            child: CustomPaint(painter: MosqueSkylinePainter(color: Colors.white.withOpacity(0.06))),
          ),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(28),
                      child: Image.asset('assets/icon/zad_icon.png', width: 112, height: 112),
                    ),
                    const SizedBox(height: 10),
                    const Text('زاد',
                        style: TextStyle(
                            color: Colors.white, fontSize: 54, fontWeight: FontWeight.w900)),
                    const Text('رحلتك الروحية إلى رمضان',
                        style: TextStyle(color: AppColors.goldSoft, fontSize: 17)),
                    const SizedBox(height: 26),
                    const _Step(Icons.eco_outlined, 'رجب', 'شهر التغيير'),
                    const _Step(Icons.nights_stay_outlined, 'شعبان', 'شهر الاستعداد'),
                    const _Step(Icons.star_rounded, 'رمضان', 'شهر العبادة'),
                    const SizedBox(height: 22),
                    ZCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text('بماذا نناديك؟',
                              style: TextStyle(
                                  fontWeight: FontWeight.w900, fontSize: 16, color: z.text)),
                          const SizedBox(height: 10),
                          TextField(
                            controller: _name,
                            textInputAction: TextInputAction.done,
                            onSubmitted: (_) => _start(),
                            decoration: zInput('اسمك (اختياري)'),
                          ),
                          const SizedBox(height: 14),
                          ElevatedButton(
                            onPressed: _busy ? null : _start,
                            child: const Text('ابدأ رحلتي'),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'بياناتك تبقى على جهازك فقط، ولا حاجة لحساب.',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 12, color: z.subtext),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Step extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  const _Step(this.icon, this.title, this.subtitle);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.08),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white.withOpacity(0.14)),
        ),
        child: Row(
          children: [
            Icon(icon, color: AppColors.gold),
            const SizedBox(width: 12),
            Text(title,
                style: const TextStyle(
                    color: Colors.white, fontWeight: FontWeight.w900, fontSize: 17)),
            const SizedBox(width: 8),
            const Text('—', style: TextStyle(color: Colors.white54)),
            const SizedBox(width: 8),
            Text(subtitle, style: const TextStyle(color: AppColors.goldSoft, fontSize: 15)),
          ],
        ),
      ),
    );
  }
}
