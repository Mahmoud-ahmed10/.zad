import '../core/hijri.dart';

/// فئة من الصيام المستحب أو المنهيّ عنه، مع الدليل.
class FastingCategory {
  final String title;
  final String when;
  final String detail;
  final String source;
  final bool forbidden;
  const FastingCategory(this.title, this.when, this.detail, this.source, {this.forbidden = false});
}

const List<FastingCategory> fastingCategories = [
  FastingCategory(
    'الاثنين والخميس',
    'كل أسبوع',
    'كان النبي ﷺ يتحرّى صيام الاثنين والخميس، وقال: «تُعرَضُ الأعمالُ يومَ الاثنين والخميس فأُحِبُّ أن يُعرَضَ عملي وأنا صائم».',
    'رواه الترمذي (٧٤٧) وصححه الألباني',
  ),
  FastingCategory(
    'الأيام البيض',
    '١٣ و١٤ و١٥ من كل شهر هجري',
    'أوصى النبي ﷺ أبا هريرة وأبا ذر بصيام ثلاثة أيام من كل شهر، وهي الأيام البيض. وصيام ثلاثة أيام من كل شهر كصيام الدهر.',
    'رواه البخاري (١١٧٨) ومسلم (٧٢١) والترمذي (٧٦١) والنسائي (٢٤٢٤)',
  ),
  FastingCategory(
    'يوم عاشوراء',
    '١٠ محرّم (ويُستحب معه التاسع)',
    '«صيامُ يومِ عاشوراء أحتسبُ على الله أن يُكفِّرَ السنةَ التي قبله». وقال ﷺ: «لئن بقيتُ إلى قابلٍ لأصومنَّ التاسع».',
    'رواه مسلم (١١٦٢) و(١١٣٤)',
  ),
  FastingCategory(
    'يوم عرفة',
    '٩ ذي الحجة (لغير الحاج)',
    '«صيامُ يومِ عرفة أحتسبُ على الله أن يُكفِّرَ السنةَ التي قبله والسنةَ التي بعده». أما الحاج بعرفة فيُفطر اتباعاً للسنة.',
    'رواه مسلم (١١٦٢)',
  ),
  FastingCategory(
    'ستٌّ من شوال',
    'بعد عيد الفطر، متتابعة أو متفرقة',
    '«مَن صام رمضانَ ثم أتبعه ستًّا من شوال كان كصيام الدهر».',
    'رواه مسلم (١١٦٤)',
  ),
  FastingCategory(
    'التسع الأوائل من ذي الحجة',
    '١ – ٩ ذي الحجة',
    '«ما من أيامٍ العملُ الصالحُ فيها أحبُّ إلى الله من هذه الأيام» يعني أيام العشر، ومنه الصيام. وصيام يوم عرفة آكدها.',
    'رواه البخاري (٩٦٩) والترمذي (٧٥٧)',
  ),
  FastingCategory(
    'شهر الله المحرّم',
    'الإكثار من الصيام في محرّم',
    '«أفضلُ الصيامِ بعد رمضان شهرُ الله المحرَّم».',
    'رواه مسلم (١١٦٣)',
  ),
  FastingCategory(
    'شعبان',
    'الإكثار من الصيام فيه',
    'قالت عائشة رضي الله عنها: «ما رأيتُ رسولَ الله ﷺ استكملَ صيامَ شهرٍ قطُّ إلا رمضان، وما رأيتُه أكثرَ صياماً منه في شعبان».',
    'رواه البخاري (١٩٦٩) ومسلم (١١٥٦)',
  ),
  FastingCategory(
    'صيام داود عليه السلام',
    'يوم صيام ويوم إفطار',
    '«أحبُّ الصيامِ إلى الله صيامُ داود، كان يصوم يوماً ويُفطر يوماً». ولا يُزاد عليه.',
    'رواه البخاري (١١٣١) ومسلم (١١٥٩)',
  ),
  FastingCategory(
    'رجب',
    'لا تخصيص صحيح',
    'لم يثبت حديث صحيح في تخصيص رجب بصيام معيّن؛ فمن صام فيه فليصم على عادته (اثنين وخميس وأيام بيض) دون اعتقاد فضل خاص.',
    'نبّه عليه ابن حجر في «تبيين العجب بما ورد في فضل رجب»',
  ),
  FastingCategory(
    'يوما العيدين',
    '١ شوال و١٠ ذي الحجة',
    'نهى النبي ﷺ عن صيام يوم الفطر ويوم الأضحى.',
    'رواه البخاري (١٩٩١) ومسلم (٨٢٧)',
    forbidden: true,
  ),
  FastingCategory(
    'أيام التشريق',
    '١١ و١٢ و١٣ ذي الحجة',
    '«أيامُ التشريقِ أيامُ أكلٍ وشربٍ وذكرٍ لله».',
    'رواه مسلم (١١٤١)',
    forbidden: true,
  ),
  FastingCategory(
    'إفراد يوم الجمعة',
    'كل جمعة، إلا أن يصوم يوماً قبله أو بعده',
    '«لا يصومنَّ أحدُكم يومَ الجمعة إلا أن يصوم يوماً قبله أو بعده».',
    'رواه البخاري (١٩٨٥) ومسلم (١١٤٤)',
  ),
];

class FastingEvent {
  final String title;
  final String note;
  final DateTime date;
  final bool highlight;
  const FastingEvent(this.title, this.note, this.date, {this.highlight = false});

  int daysFrom(DateTime today) =>
      DateTime(date.year, date.month, date.day).difference(DateTime(today.year, today.month, today.day)).inDays;
}

/// أقرب المناسبات القادمة للصيام (تاريخ هجري محسوب، قد يختلف يوماً حسب الرؤية).
List<FastingEvent> upcomingFasts(DateTime today, {int limit = 14}) {
  final t0 = DateTime(today.year, today.month, today.day);
  final h = HijriService.fromGregorian(t0);
  final out = <FastingEvent>[];

  void add(String title, String note, int y, int m, int d, {bool hl = false}) {
    final g = HijriService.toGregorian(y, m, d);
    if (!g.isBefore(t0)) out.add(FastingEvent(title, note, g, highlight: hl));
  }

  for (final y in [h.year, h.year + 1]) {
    add('عاشوراء (٩ محرّم)', 'يُستحب صيام التاسع مع العاشر', y, 1, 9);
    add('يوم عاشوراء', 'يكفّر السنة الماضية', y, 1, 10, hl: true);
    add('بداية شعبان', 'الإكثار من الصيام فيه', y, 8, 1);
    add('بداية ستٍّ من شوال', 'بعد يوم العيد، ٦ أيام متتابعة أو متفرقة', y, 10, 2);
    add('بداية التسع من ذي الحجة', 'صيام ١–٩ ذي الحجة', y, 12, 1);
    add('يوم عرفة', 'لغير الحاج، يكفّر سنتين', y, 12, 9, hl: true);
    for (var m = 1; m <= 12; m++) {
      if (m == 9) continue; // رمضان
      add('الأيام البيض', '١٣–١٥ ${HijriService.monthName(m)}', y, m, m == 12 ? 14 : 13);
    }
  }

  // أقرب اثنين وخميس
  var d = t0;
  var found = 0;
  while (found < 2) {
    if (d.weekday == DateTime.monday) {
      out.add(FastingEvent('يوم الاثنين', 'صيام الاثنين سنة', d));
      found++;
    } else if (d.weekday == DateTime.thursday) {
      out.add(FastingEvent('يوم الخميس', 'صيام الخميس سنة', d));
      found++;
    }
    d = d.add(const Duration(days: 1));
  }

  out.sort((a, b) => a.date.compareTo(b.date));
  // أزل التكرار
  final seen = <String>{};
  final uniq = out.where((e) => seen.add('${e.title}${e.date}')).toList();
  return uniq.take(limit).toList();
}
