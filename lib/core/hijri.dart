/// حساب التاريخ الهجري ديناميكياً (التقويم الحسابي الجدولي) بدون أي تواريخ ثابتة.
/// قد يختلف يوماً واحداً عن الإعلان الرسمي، لذلك يوجد [offset] للتعديل من الإعدادات.
class HijriDate {
  final int year;
  final int month;
  final int day;
  const HijriDate(this.year, this.month, this.day);
}

class HijriService {
  HijriService._();

  /// تعديل يدوي بالأيام (-2 .. +2) ليتوافق مع الرؤية المحلية.
  static int offset = 0;

  static const List<String> monthNames = [
    'محرّم',
    'صفر',
    'ربيع الأول',
    'ربيع الآخر',
    'جمادى الأولى',
    'جمادى الآخرة',
    'رجب',
    'شعبان',
    'رمضان',
    'شوّال',
    'ذو القعدة',
    'ذو الحجة',
  ];

  /// DateTime.weekday: 1 = الاثنين ... 7 = الأحد
  static const List<String> weekDays = [
    'الاثنين',
    'الثلاثاء',
    'الأربعاء',
    'الخميس',
    'الجمعة',
    'السبت',
    'الأحد',
  ];

  static int _gregorianToJdn(int y, int m, int d) {
    final a = (14 - m) ~/ 12;
    final yy = y + 4800 - a;
    final mm = m + 12 * a - 3;
    return d + (153 * mm + 2) ~/ 5 + 365 * yy + yy ~/ 4 - yy ~/ 100 + yy ~/ 400 - 32045;
  }

  static DateTime _jdnToGregorian(int jd) {
    final a = jd + 32044;
    final b = (4 * a + 3) ~/ 146097;
    final c = a - (146097 * b) ~/ 4;
    final d = (4 * c + 3) ~/ 1461;
    final e = c - (1461 * d) ~/ 4;
    final m = (5 * e + 2) ~/ 153;
    final day = e - (153 * m + 2) ~/ 5 + 1;
    final month = m + 3 - 12 * (m ~/ 10);
    final year = 100 * b + d - 4800 + m ~/ 10;
    return DateTime(year, month, day);
  }

  static HijriDate _jdnToHijri(int jd) {
    var l = jd - 1948440 + 10632;
    final n = (l - 1) ~/ 10631;
    l = l - 10631 * n + 354;
    final j = ((10985 - l) ~/ 5316) * ((50 * l) ~/ 17719) +
        (l ~/ 5670) * ((43 * l) ~/ 15238);
    l = l -
        ((30 - j) ~/ 15) * ((17719 * j) ~/ 50) -
        (j ~/ 16) * ((15238 * j) ~/ 43) +
        29;
    final m = (24 * l) ~/ 709;
    final d = l - (709 * m) ~/ 24;
    final y = 30 * n + j - 30;
    return HijriDate(y, m, d);
  }

  static int _hijriToJdn(int y, int m, int d) {
    return d +
        (29.5 * (m - 1)).ceil() +
        (y - 1) * 354 +
        (3 + 11 * y) ~/ 30 +
        1948440 -
        1;
  }

  /// تحويل ميلادي → هجري
  static HijriDate fromGregorian(DateTime date) {
    final shifted = DateTime(date.year, date.month, date.day + offset);
    final jd = _gregorianToJdn(shifted.year, shifted.month, shifted.day);
    return _jdnToHijri(jd);
  }

  /// تحويل هجري → ميلادي
  static DateTime toGregorian(int hy, int hm, int hd) {
    final g = _jdnToGregorian(_hijriToJdn(hy, hm, hd));
    return DateTime(g.year, g.month, g.day - offset);
  }

  static String monthName(int month) => monthNames[(month - 1).clamp(0, 11)];
}
