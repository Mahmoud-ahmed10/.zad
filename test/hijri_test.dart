import 'package:flutter_test/flutter_test.dart';
import 'package:zad/core/hijri.dart';

void main() {
  setUp(() => HijriService.offset = 0);

  test('2026-12-11 هو 1 رجب 1448 (حسابياً)', () {
    final h = HijriService.fromGregorian(DateTime(2026, 12, 11));
    expect([h.year, h.month, h.day], [1448, 7, 1]);
  });

  test('التحويل ذهاباً وإياباً متسق', () {
    var d = DateTime(2025, 1, 1);
    for (var i = 0; i < 1500; i++) {
      final h = HijriService.fromGregorian(d);
      final back = HijriService.toGregorian(h.year, h.month, h.day);
      expect(back, d);
      d = DateTime(d.year, d.month, d.day + 1);
    }
  });

  test('الإزاحة اليدوية تُزيح التاريخ يوماً', () {
    HijriService.offset = 1;
    final h = HijriService.fromGregorian(DateTime(2026, 12, 11));
    expect([h.year, h.month, h.day], [1448, 7, 2]);
  });
}
