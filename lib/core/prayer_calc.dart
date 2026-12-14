import 'dart:math';

/// طريقة حساب مواقيت الصلاة
class PrayerMethod {
  final String key;
  final String name;
  final double fajr; // زاوية الفجر
  final double isha; // زاوية العشاء (تُهمل إن وُجد ishaMinutes)
  final int ishaMinutes; // العشاء بعد المغرب بعدد دقائق (أم القرى)
  const PrayerMethod(this.key, this.name, this.fajr, this.isha, {this.ishaMinutes = 0});

  static const List<PrayerMethod> all = [
    PrayerMethod('egypt', 'الهيئة المصرية العامة للمساحة', 19.5, 17.5),
    PrayerMethod('mwl', 'رابطة العالم الإسلامي', 18, 17),
    PrayerMethod('makkah', 'أم القرى (مكة المكرمة)', 18.5, 0, ishaMinutes: 90),
    PrayerMethod('karachi', 'جامعة العلوم الإسلامية بكراتشي', 18, 18),
    PrayerMethod('isna', 'أمريكا الشمالية (ISNA)', 15, 15),
  ];

  static PrayerMethod byKey(String k) => all.firstWhere((m) => m.key == k, orElse: () => all.first);
}

/// مواقيت يوم واحد، بالدقائق منذ منتصف الليل (بتوقيت الجهاز المحلي).
class PrayerDay {
  final DateTime date;
  final Map<String, DateTime> times; // fajr, sunrise, dhuhr, asr, maghrib, isha
  const PrayerDay(this.date, this.times);
}

/// حساب فلكي مفتوح للمواقيت (على طريقة praytimes.org المنشورة بترخيص مفتوح).
class PrayerCalc {
  static const List<String> keys = ['fajr', 'sunrise', 'dhuhr', 'asr', 'maghrib', 'isha'];
  static const Map<String, String> names = {
    'fajr': 'الفجر',
    'sunrise': 'الشروق',
    'dhuhr': 'الظهر',
    'asr': 'العصر',
    'maghrib': 'المغرب',
    'isha': 'العشاء',
  };

  static double _rad(double d) => d * pi / 180;
  static double _deg(double r) => r * 180 / pi;
  static double _fix(double a, double m) => a - m * (a / m).floor();

  static double _julian(int y, int m, int d) {
    if (m <= 2) {
      y -= 1;
      m += 12;
    }
    final a = (y / 100).floor();
    final b = 2 - a + (a / 4).floor();
    return (365.25 * (y + 4716)).floorToDouble() + (30.6001 * (m + 1)).floorToDouble() + d + b - 1524.5;
  }

  /// (الميل الشمسي بالدرجات، معادلة الزمن بالساعات)
  static (double, double) _sun(double jd) {
    final d = jd - 2451545.0;
    final g = _fix(357.529 + 0.98560028 * d, 360);
    final q = _fix(280.459 + 0.98564736 * d, 360);
    final l = _fix(q + 1.915 * sin(_rad(g)) + 0.020 * sin(_rad(2 * g)), 360);
    final e = 23.439 - 0.00000036 * d;
    final ra = _fix(_deg(atan2(cos(_rad(e)) * sin(_rad(l)), cos(_rad(l)))) / 15, 24);
    final decl = _deg(asin(sin(_rad(e)) * sin(_rad(l))));
    return (decl, q / 15 - ra);
  }

  /// يحسب مواقيت يوم [date] لخط العرض/الطول المعطى.
  /// [asrFactor] = 1 للجمهور (شافعي/مالكي/حنبلي) و 2 للأحناف.
  static PrayerDay compute(
    DateTime date, {
    required double lat,
    required double lng,
    required PrayerMethod method,
    int asrFactor = 1,
    Map<String, int> offsets = const {},
  }) {
    final tzHours = DateTime(date.year, date.month, date.day, 12).timeZoneOffset.inMinutes / 60.0;
    final jd = _julian(date.year, date.month, date.day) - lng / 360.0;

    double mid(double t) => _fix(12 - _sun(jd + t).$2, 24);

    double angleTime(double angle, double t, {bool ccw = false}) {
      final decl = _sun(jd + t).$1;
      final v = (-sin(_rad(angle)) - sin(_rad(decl)) * sin(_rad(lat))) /
          (cos(_rad(decl)) * cos(_rad(lat)));
      final h = _deg(acos(v.clamp(-1.0, 1.0))) / 15;
      return mid(t) + (ccw ? -h : h);
    }

    double asr(int f, double t) {
      final decl = _sun(jd + t).$1;
      final ang = -_deg(atan(1 / (f + tan(_rad((lat - decl).abs())))));
      return angleTime(ang, t);
    }

    const rise = 0.833;
    final raw = <String, double>{
      'fajr': angleTime(method.fajr, 5 / 24, ccw: true),
      'sunrise': angleTime(rise, 6 / 24, ccw: true),
      'dhuhr': mid(12 / 24),
      'asr': asr(asrFactor, 13 / 24),
      'maghrib': angleTime(rise, 18 / 24),
    };
    raw['isha'] = method.ishaMinutes > 0
        ? raw['maghrib']! + method.ishaMinutes / 60
        : angleTime(method.isha, 18 / 24);

    final out = <String, DateTime>{};
    final base = DateTime(date.year, date.month, date.day);
    raw.forEach((k, v) {
      final hours = v + tzHours - lng / 15;
      final minutes = (hours * 60).round() + (offsets[k] ?? 0);
      out[k] = base.add(Duration(minutes: minutes));
    });
    return PrayerDay(base, out);
  }
}
