import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/app_controller.dart';
import '../controllers/journey_controller.dart';
import '../core/theme.dart';
import '../core/utils.dart';
import '../widgets/common.dart';

/// شاشة العيد بعد انتهاء رمضان: تهنئة وحصاد الرحلة.
class EidScreen extends StatefulWidget {
  const EidScreen({super.key});

  @override
  State<EidScreen> createState() => _EidScreenState();
}

class _EidScreenState extends State<EidScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _anim =
      AnimationController(vsync: this, duration: const Duration(seconds: 6))..repeat();

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = Get.find<AppController>();
    final journey = Get.find<JourneyController>();
    final z = context.z;
    final name = app.userName.value;
    final s = journey.ramadanSummary;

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
          // نجوم متلألئة
          Positioned.fill(
            child: AnimatedBuilder(
              animation: _anim,
              builder: (_, __) => CustomPaint(painter: _Sparkles(_anim.value)),
            ),
          ),
          SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 56, 20, 40),
              children: [
                Center(
                  child: SizedBox(
                      width: 120, height: 120, child: CustomPaint(painter: const CrescentPainter())),
                ),
                const SizedBox(height: 16),
                const Text('عيدكم مبارك',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        color: Colors.white, fontSize: 38, fontWeight: FontWeight.w900)),
                const SizedBox(height: 8),
                Text(name.isEmpty ? 'تقبّل الله منا ومنكم' : 'تقبّل الله منا ومنك يا $name',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppColors.goldSoft, fontSize: 18)),
                const SizedBox(height: 28),
                ZCard(
                  child: Column(
                    children: [
                      Text('حصاد رحلتك في رمضان',
                          style: TextStyle(
                              fontSize: 17, fontWeight: FontWeight.w900, color: z.text)),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(child: _Box(Icons.today_rounded, ar(s.worshipDays), 'يوم عبادة')),
                          const SizedBox(width: 10),
                          Expanded(
                              child: _Box(Icons.check_circle_outline_rounded, ar(s.activities),
                                  'عبادة منجزة')),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(child: _Box(Icons.menu_book_rounded, ar(s.pages), 'صفحة من القرآن')),
                          const SizedBox(width: 10),
                          Expanded(
                              child: _Box(Icons.volunteer_activism_outlined, ar(s.charityDays),
                                  'يوم صدقة')),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                ZCard(
                  child: Column(
                    children: [
                      Text('«تَقَبَّلَ اللَّهُ مِنَّا وَمِنْكُمْ»',
                          textAlign: TextAlign.center,
                          style: ZTheme.quranStyle(context, size: 22)),
                      const SizedBox(height: 10),
                      Text(
                        'رمضان انتهى، لكن الرحلة لا تنتهي. استمر على ما بدأته ولو بالقليل، فأحب الأعمال إلى الله أدومها وإن قلّ.',
                        textAlign: TextAlign.center,
                        style: TextStyle(height: 1.8, color: z.subtext),
                      ),
                      const SizedBox(height: 4),
                      const Text('متفق عليه: البخاري (٦٤٦٤)، ومسلم (٧٨٣)',
                          style: TextStyle(
                              color: AppColors.gold, fontWeight: FontWeight.w800, fontSize: 12)),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                ZCard(
                  child: Text(
                    'تذكير: من صام رمضان ثم أتبعه ستاً من شوّال كان كصيام الدهر (رواه مسلم ١١٦٤).',
                    textAlign: TextAlign.center,
                    style: TextStyle(height: 1.8, fontWeight: FontWeight.w700, color: z.text),
                  ),
                ),
                const SizedBox(height: 22),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.gold, foregroundColor: AppColors.darkGreen),
                  onPressed: () => Get.back(),
                  child: const Text('العودة إلى الرئيسية'),
                ),
              ],
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Align(
                alignment: AlignmentDirectional.topStart,
                child: IconButton(
                  tooltip: 'إغلاق',
                  style: IconButton.styleFrom(
                    backgroundColor: Colors.black26,
                  ),
                  onPressed: () => Get.back(),
                  icon: const Icon(Icons.close_rounded, color: Colors.white),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Box extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;
  const _Box(this.icon, this.value, this.label);

  @override
  Widget build(BuildContext context) {
    final z = context.z;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: BoxDecoration(color: z.cardAlt, borderRadius: BorderRadius.circular(16)),
      child: Column(
        children: [
          Icon(icon, color: AppColors.gold),
          const SizedBox(height: 6),
          Text(value, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: z.text)),
          Text(label, style: TextStyle(fontSize: 11.5, color: z.subtext)),
        ],
      ),
    );
  }
}

class _Sparkles extends CustomPainter {
  final double t;
  _Sparkles(this.t);

  @override
  void paint(Canvas canvas, Size size) {
    for (var i = 0; i < 26; i++) {
      final fx = ((i * 37) % 100) / 100;
      final fy = ((i * 61) % 100) / 100;
      final phase = (t + i / 26) % 1.0;
      final a = (1 - (phase * 2 - 1).abs()).clamp(0.0, 1.0);
      canvas.drawCircle(
        Offset(fx * size.width, fy * size.height),
        1.2 + (i % 3),
        Paint()..color = AppColors.gold.withOpacity(0.55 * a),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _Sparkles old) => old.t != t;
}
