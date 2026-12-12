const _arDigits = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];

/// تحويل الأرقام إلى الأرقام العربية-الهندية للعرض.
String ar(Object? value) {
  final s = value.toString();
  final b = StringBuffer();
  for (final r in s.runes) {
    final c = String.fromCharCode(r);
    final i = int.tryParse(c);
    b.write(i == null ? c : _arDigits[i]);
  }
  return b.toString();
}

String dateKey(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

DateTime parseKey(String k) {
  final p = k.split('-');
  return DateTime(int.parse(p[0]), int.parse(p[1]), int.parse(p[2]));
}

/// عدد الأيام من [a] إلى [b] (موجب إذا كان b بعد a) بدون تأثر بالتوقيت الصيفي.
int daysBetween(DateTime a, DateTime b) {
  final ua = DateTime.utc(a.year, a.month, a.day);
  final ub = DateTime.utc(b.year, b.month, b.day);
  return ub.difference(ua).inDays;
}

DateTime addDays(DateTime d, int n) => DateTime(d.year, d.month, d.day + n);

String two(int n) => n.toString().padLeft(2, '0');

/// "HH:mm" → (h, m)
(int, int) parseTime(String t) {
  final p = t.split(':');
  return (int.parse(p[0]), int.parse(p[1]));
}

String formatTimeAr(String t) {
  final (h, m) = parseTime(t);
  final period = h >= 12 ? 'م' : 'ص';
  var h12 = h % 12;
  if (h12 == 0) h12 = 12;
  return '${ar(h12)}:${ar(two(m))} $period';
}

/// صياغة عربية سليمة لعدد الأيام
String daysLabel(int n) {
  if (n == 1) return 'يوم واحد';
  if (n == 2) return 'يومان';
  if (n >= 3 && n <= 10) return '${ar(n)} أيام';
  return '${ar(n)} يوماً';
}
