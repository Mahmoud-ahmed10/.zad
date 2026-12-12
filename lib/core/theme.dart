import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// لوحة الألوان: أخضر زمردي عميق، أبيض كريمي، بيج ناعم، ذهبي خافت، أخضر داكن.
class AppColors {
  AppColors._();
  static const emerald = Color(0xFF0F6B53);
  static const emeraldLight = Color(0xFF1E8A6C);
  static const darkGreen = Color(0xFF0A3D31);
  static const deepNight = Color(0xFF062A22);
  static const cream = Color(0xFFFBF7EC);
  static const beige = Color(0xFFF1E8D4);
  static const gold = Color(0xFFC9A24B);
  static const goldSoft = Color(0xFFE6D3A3);

  static const darkBg = Color(0xFF0B1F1A);
  static const darkCard = Color(0xFF12302A);
  static const darkBorder = Color(0xFF1F463D);
}

class ZColors {
  final bool dark;
  const ZColors(this.dark);

  Color get bg => dark ? AppColors.darkBg : AppColors.cream;
  Color get card => dark ? AppColors.darkCard : Colors.white;
  Color get cardAlt => dark ? const Color(0xFF173A33) : AppColors.beige;
  Color get border => dark ? AppColors.darkBorder : const Color(0xFFE7DCC2);
  Color get text => dark ? const Color(0xFFF3EEDD) : AppColors.darkGreen;
  Color get subtext => dark ? const Color(0xFFA9BDB6) : const Color(0xFF5F6F68);
  Color get primary => dark ? AppColors.emeraldLight : AppColors.emerald;
  Color get gold => AppColors.gold;
  Color get shadow => dark ? Colors.black.withOpacity(0.35) : AppColors.darkGreen.withOpacity(0.08);
}

extension ZContext on BuildContext {
  ZColors get z => ZColors(Theme.of(this).brightness == Brightness.dark);
}

class ZTheme {
  ZTheme._();

  static ThemeData light() => _build(Brightness.light);
  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness b) {
    final dark = b == Brightness.dark;
    final z = ZColors(dark);
    final base = ThemeData(brightness: b, useMaterial3: true);
    final textTheme = GoogleFonts.tajawalTextTheme(base.textTheme).apply(
      bodyColor: z.text,
      displayColor: z.text,
    );
    return base.copyWith(
      scaffoldBackgroundColor: z.bg,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.emerald,
        brightness: b,
      ).copyWith(
        primary: z.primary,
        secondary: AppColors.gold,
        surface: z.card,
      ),
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        foregroundColor: z.text,
        titleTextStyle: GoogleFonts.tajawal(
          fontSize: 20,
          fontWeight: FontWeight.w800,
          color: z.text,
        ),
      ),
      dividerColor: z.border,
      cardColor: z.card,
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.darkGreen,
        contentTextStyle: GoogleFonts.tajawal(color: Colors.white, fontSize: 14),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: z.cardAlt,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: z.primary,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: GoogleFonts.tajawal(fontWeight: FontWeight.w700, fontSize: 15),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: z.primary,
          textStyle: GoogleFonts.tajawal(fontWeight: FontWeight.w700),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? Colors.white : z.subtext,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? z.primary : z.cardAlt,
        ),
      ),
    );
  }

  /// خط المصحف/الآيات
  static TextStyle quranStyle(BuildContext context, {double size = 22}) {
    return GoogleFonts.amiri(
      fontSize: size,
      height: 2.0,
      fontWeight: FontWeight.w700,
      color: context.z.text,
    );
  }
}
