import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../models/activity_def.dart';

// ───────────────────── بطاقة موحّدة ─────────────────────
class ZCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final Color? color;
  final Gradient? gradient;
  final Color? borderColor;

  const ZCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.margin,
    this.onTap,
    this.onLongPress,
    this.color,
    this.gradient,
    this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    final z = context.z;
    return Container(
      margin: margin,
      decoration: BoxDecoration(
        color: gradient == null ? (color ?? z.card) : null,
        gradient: gradient,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: borderColor ?? z.border),
        boxShadow: [BoxShadow(color: z.shadow, blurRadius: 18, offset: const Offset(0, 6))],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(22),
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: onTap,
          onLongPress: onLongPress,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

// ───────────────────── عنوان قسم ─────────────────────
class SectionTitle extends StatelessWidget {
  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;
  final IconData? icon;

  const SectionTitle(this.title, {super.key, this.actionLabel, this.onAction, this.icon});

  @override
  Widget build(BuildContext context) {
    final z = context.z;
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 22, 4, 10),
      child: Row(
        children: [
          if (icon != null) ...[
            Icon(icon, size: 20, color: AppColors.gold),
            const SizedBox(width: 8),
          ],
          Expanded(
            child: Text(title,
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: z.text)),
          ),
          if (actionLabel != null)
            TextButton(onPressed: onAction, child: Text(actionLabel!)),
        ],
      ),
    );
  }
}

// ───────────────────── شارة صغيرة ─────────────────────
class ZChip extends StatelessWidget {
  final String text;
  final IconData? icon;
  final Color? color;
  final Color? textColor;
  final bool filled;

  const ZChip(this.text, {super.key, this.icon, this.color, this.textColor, this.filled = true});

  @override
  Widget build(BuildContext context) {
    final c = color ?? AppColors.gold;
    final fg = textColor ?? (filled ? c : c);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: filled ? c.withOpacity(0.15) : Colors.transparent,
        borderRadius: BorderRadius.circular(30),
        border: filled ? null : Border.all(color: c.withOpacity(0.6)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[Icon(icon, size: 14, color: fg), const SizedBox(width: 4)],
          Text(text, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: fg)),
        ],
      ),
    );
  }
}

// ───────────────────── دائرة أيقونة ─────────────────────
class IconBubble extends StatelessWidget {
  final String iconKey;
  final double size;
  final Color? color;
  final bool active;

  const IconBubble(this.iconKey, {super.key, this.size = 46, this.color, this.active = false});

  @override
  Widget build(BuildContext context) {
    final z = context.z;
    final c = color ?? (active ? AppColors.gold : z.primary);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: c.withOpacity(0.14),
        borderRadius: BorderRadius.circular(size * 0.34),
      ),
      child: Icon(iconOf(iconKey), color: c, size: size * 0.5),
    );
  }
}

// ───────────────────── دائرة التقدّم المتحركة ─────────────────────
class ProgressRing extends StatelessWidget {
  final double value; // 0..1
  final double size;
  final double stroke;
  final Widget? child;
  final Color? color;
  final Color? track;

  const ProgressRing({
    super.key,
    required this.value,
    this.size = 120,
    this.stroke = 10,
    this.child,
    this.color,
    this.track,
  });

  @override
  Widget build(BuildContext context) {
    final z = context.z;
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: value.clamp(0.0, 1.0)),
      duration: const Duration(milliseconds: 700),
      curve: Curves.easeOutCubic,
      builder: (context, v, _) {
        return SizedBox(
          width: size,
          height: size,
          child: CustomPaint(
            painter: _RingPainter(
              v,
              stroke,
              color ?? AppColors.gold,
              track ?? z.border,
            ),
            child: Center(child: child),
          ),
        );
      },
    );
  }
}

class _RingPainter extends CustomPainter {
  final double v;
  final double stroke;
  final Color color;
  final Color track;
  _RingPainter(this.v, this.stroke, this.color, this.track);

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(stroke / 2, stroke / 2, size.width - stroke, size.height - stroke);
    final trackPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..color = track;
    canvas.drawArc(rect, 0, math.pi * 2, false, trackPaint);
    if (v <= 0) return;
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..color = color;
    canvas.drawArc(rect, -math.pi / 2, math.pi * 2 * v, false, p);
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) =>
      old.v != v || old.color != color || old.track != track || old.stroke != stroke;
}

// ───────────────────── شريط تقدّم ─────────────────────
class ZProgressBar extends StatelessWidget {
  final double value;
  final double height;
  final Color? color;

  const ZProgressBar(this.value, {super.key, this.height = 8, this.color});

  @override
  Widget build(BuildContext context) {
    final z = context.z;
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: value.clamp(0.0, 1.0)),
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeOut,
      builder: (context, v, _) => ClipRRect(
        borderRadius: BorderRadius.circular(height),
        child: LinearProgressIndicator(
          value: v,
          minHeight: height,
          backgroundColor: z.border,
          valueColor: AlwaysStoppedAnimation(color ?? z.primary),
        ),
      ),
    );
  }
}

// ───────────────────── نمط هندسي إسلامي (نجمة ثمانية) ─────────────────────
class StarPatternPainter extends CustomPainter {
  final Color color;
  final double cell;
  const StarPatternPainter({required this.color, this.cell = 54});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = color;
    final r = cell * 0.4;
    var row = 0;
    for (double y = 0; y < size.height + cell; y += cell * 0.5) {
      final shift = row.isOdd ? cell * 0.5 : 0.0;
      for (double x = -cell; x < size.width + cell; x += cell) {
        _star(canvas, Offset(x + shift, y), r, paint);
      }
      row++;
    }
  }

  void _star(Canvas canvas, Offset c, double r, Paint paint) {
    final path = Path();
    for (var i = 0; i < 16; i++) {
      final a = i * math.pi / 8 - math.pi / 2;
      final rr = i.isEven ? r : r * 0.6;
      final p = Offset(c.dx + rr * math.cos(a), c.dy + rr * math.sin(a));
      if (i == 0) {
        path.moveTo(p.dx, p.dy);
      } else {
        path.lineTo(p.dx, p.dy);
      }
    }
    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant StarPatternPainter old) => old.color != color || old.cell != cell;
}

// ───────────────────── هلال ونجمة ─────────────────────
class CrescentPainter extends CustomPainter {
  final Color color;
  const CrescentPainter({this.color = AppColors.gold});

  @override
  void paint(Canvas canvas, Size size) {
    final r = size.shortestSide * 0.42;
    final c = Offset(size.width * 0.5, size.height * 0.5);
    final outer = Path()..addOval(Rect.fromCircle(center: c, radius: r));
    final cut = Path()
      ..addOval(Rect.fromCircle(center: c.translate(r * 0.48, -r * 0.1), radius: r * 0.82));
    final moon = Path.combine(PathOperation.difference, outer, cut);
    canvas.drawPath(
      moon,
      Paint()
        ..shader = LinearGradient(
          colors: [color, color.withOpacity(0.7)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ).createShader(Rect.fromCircle(center: c, radius: r)),
    );
    // نجمة صغيرة
    final sc = c.translate(r * 0.55, -r * 0.35);
    final star = Path();
    for (var i = 0; i < 10; i++) {
      final a = i * math.pi / 5 - math.pi / 2;
      final rr = i.isEven ? r * 0.16 : r * 0.07;
      final p = Offset(sc.dx + rr * math.cos(a), sc.dy + rr * math.sin(a));
      if (i == 0) {
        star.moveTo(p.dx, p.dy);
      } else {
        star.lineTo(p.dx, p.dy);
      }
    }
    star.close();
    canvas.drawPath(star, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant CrescentPainter old) => old.color != color;
}

// ───────────────────── أفق مسجد ─────────────────────
class MosqueSkylinePainter extends CustomPainter {
  final Color color;
  const MosqueSkylinePainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final paint = Paint()..color = color;

    // القاعدة
    canvas.drawRect(Rect.fromLTWH(0, h * 0.78, w, h * 0.22), paint);

    void dome(double cx, double width, double baseY, double height) {
      final rect = Rect.fromCenter(center: Offset(cx, baseY), width: width, height: height * 2);
      canvas.drawArc(rect, math.pi, math.pi, true, paint);
      // هلال صغير فوق القبة
      canvas.drawRect(Rect.fromLTWH(cx - 1, baseY - height - h * 0.1, 2, h * 0.1), paint);
    }

    void minaret(double cx, double width, double top) {
      canvas.drawRect(Rect.fromLTWH(cx - width / 2, top, width, h - top), paint);
      final tri = Path()
        ..moveTo(cx - width * 0.8, top)
        ..lineTo(cx, top - h * 0.16)
        ..lineTo(cx + width * 0.8, top)
        ..close();
      canvas.drawPath(tri, paint);
    }

    dome(w * 0.5, w * 0.24, h * 0.8, h * 0.46);
    dome(w * 0.3, w * 0.14, h * 0.8, h * 0.28);
    dome(w * 0.7, w * 0.14, h * 0.8, h * 0.28);
    minaret(w * 0.12, w * 0.025, h * 0.3);
    minaret(w * 0.88, w * 0.025, h * 0.3);
    minaret(w * 0.2, w * 0.018, h * 0.5);
    minaret(w * 0.8, w * 0.018, h * 0.5);
  }

  @override
  bool shouldRepaint(covariant MosqueSkylinePainter old) => old.color != color;
}

// ───────────────────── ترويسة متدرجة بنمط إسلامي ─────────────────────
class GradientHeader extends StatelessWidget {
  final Widget child;
  final bool ramadan;
  final double? height;
  final EdgeInsetsGeometry padding;
  final bool skyline;

  const GradientHeader({
    super.key,
    required this.child,
    this.ramadan = false,
    this.height,
    this.padding = const EdgeInsets.fromLTRB(20, 14, 20, 26),
    this.skyline = true,
  });

  @override
  Widget build(BuildContext context) {
    final colors = ramadan
        ? const [Color(0xFF062A22), Color(0xFF0A3D31), Color(0xFF0F6B53)]
        : const [AppColors.darkGreen, AppColors.emerald, AppColors.emeraldLight];
    return Container(
      height: height,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: colors,
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(34)),
        boxShadow: [
          BoxShadow(
            color: AppColors.darkGreen.withOpacity(0.28),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(34)),
        child: Stack(
          children: [
            Positioned.fill(
              child: CustomPaint(
                painter: StarPatternPainter(color: AppColors.gold.withOpacity(0.10)),
              ),
            ),
            if (skyline)
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: 64,
                child: CustomPaint(
                  painter: MosqueSkylinePainter(color: Colors.white.withOpacity(0.07)),
                ),
              ),
            Padding(padding: padding, child: child),
          ],
        ),
      ),
    );
  }
}

// ───────────────────── بلاطة إحصاء ─────────────────────
class StatTile extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;
  final Color? color;

  const StatTile({super.key, required this.icon, required this.value, required this.label, this.color});

  @override
  Widget build(BuildContext context) {
    final z = context.z;
    final c = color ?? z.primary;
    return ZCard(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: c.withOpacity(0.14), shape: BoxShape.circle),
            child: Icon(icon, color: c, size: 20),
          ),
          const SizedBox(height: 8),
          Text(value, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: z.text)),
          const SizedBox(height: 2),
          Text(label,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 11.5, color: z.subtext, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

// ───────────────────── حقل نص بعنوان ─────────────────────
InputDecoration zInput(String label, {String? hint}) =>
    InputDecoration(labelText: label, hintText: hint);

// ───────────────────── ورقة سفلية موحّدة ─────────────────────
Future<T?> showZSheet<T>(
  BuildContext context,
  Widget Function(BuildContext) builder, {
  String? title,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    isDismissible: true,
    enableDrag: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) {
      final z = ctx.z;
      final maxH = MediaQuery.sizeOf(ctx).height * 0.88;
      return GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: () => FocusScope.of(ctx).unfocus(),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxH),
          child: Material(
            color: z.bg,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            clipBehavior: Clip.antiAlias,
            child: Padding(
              padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
              child: SafeArea(
                top: false,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
                      child: Stack(
                        alignment: Alignment.topCenter,
                        children: [
                          Container(
                            width: 44,
                            height: 4,
                            margin: const EdgeInsets.only(top: 4),
                            decoration: BoxDecoration(
                              color: z.border,
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                          if (title != null)
                            Padding(
                              padding: const EdgeInsets.fromLTRB(44, 16, 44, 4),
                              child: Text(
                                title,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w900,
                                  color: z.text,
                                ),
                              ),
                            ),
                          Align(
                            alignment: AlignmentDirectional.topEnd,
                            child: IconButton(
                              tooltip: 'إغلاق',
                              visualDensity: VisualDensity.compact,
                              icon: Icon(Icons.close_rounded, color: z.subtext),
                              onPressed: () => Navigator.of(ctx).pop(),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Flexible(
                      child: SingleChildScrollView(
                        keyboardDismissBehavior:
                            ScrollViewKeyboardDismissBehavior.onDrag,
                        padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                        child: builder(ctx),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
}
