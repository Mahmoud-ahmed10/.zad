import 'package:flutter/material.dart';

const Map<String, IconData> kIcons = {
  'mosque': Icons.mosque_outlined,
  'sun': Icons.wb_sunny_outlined,
  'moon': Icons.nights_stay_outlined,
  'quran': Icons.menu_book_rounded,
  'istighfar': Icons.self_improvement,
  'salawat': Icons.favorite_border_rounded,
  'tasbeeh': Icons.blur_circular_rounded,
  'dua': Icons.front_hand_outlined,
  'charity': Icons.volunteer_activism_outlined,
  'night': Icons.bedtime_outlined,
  'fast': Icons.no_meals_outlined,
  'taraweeh': Icons.star_border_rounded,
  'star': Icons.star_rounded,
  'heart': Icons.favorite_rounded,
  'book': Icons.auto_stories_outlined,
  'time': Icons.schedule_rounded,
  'leaf': Icons.eco_outlined,
  'trophy': Icons.emoji_events_outlined,
  'flag': Icons.flag_outlined,
  'lamp': Icons.lightbulb_outline_rounded,
};

/// أيقونات يمكن اختيارها للأنشطة والتحديات المخصصة
const List<String> kPickableIcons = [
  'star', 'heart', 'book', 'time', 'leaf', 'flag', 'lamp', 'dua', 'mosque', 'charity',
];

IconData iconOf(String key) => kIcons[key] ?? Icons.star_rounded;

class ActivityDef {
  final String id;
  String title;
  String description;
  String icon;
  int target; // للعدّادات: العدد المطلوب، وللمهام البسيطة: 1
  int step; // مقدار الزيادة عند الضغط على +
  bool counter;
  bool enabled;
  final bool custom;
  final bool ramadanOnly;

  ActivityDef({
    required this.id,
    required this.title,
    required this.description,
    required this.icon,
    this.target = 1,
    this.step = 1,
    this.counter = false,
    this.enabled = true,
    this.custom = false,
    this.ramadanOnly = false,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'description': description,
        'icon': icon,
        'target': target,
        'step': step,
        'counter': counter,
        'enabled': enabled,
        'custom': custom,
        'ramadanOnly': ramadanOnly,
      };

  factory ActivityDef.fromJson(Map<String, dynamic> j) => ActivityDef(
        id: j['id'] as String,
        title: j['title'] as String,
        description: (j['description'] ?? '') as String,
        icon: (j['icon'] ?? 'star') as String,
        target: (j['target'] ?? 1) as int,
        step: (j['step'] ?? 1) as int,
        counter: (j['counter'] ?? false) as bool,
        enabled: (j['enabled'] ?? true) as bool,
        custom: (j['custom'] ?? false) as bool,
        ramadanOnly: (j['ramadanOnly'] ?? false) as bool,
      );

  static List<ActivityDef> defaults() => [
        ActivityDef(
            id: 'prayers',
            title: 'الصلوات الخمس',
            description: 'حافظ على الصلوات الخمس في وقتها',
            icon: 'mosque',
            target: 5,
            counter: true),
        ActivityDef(
            id: 'morning',
            title: 'أذكار الصباح',
            description: 'حصّن يومك بذكر الله',
            icon: 'sun'),
        ActivityDef(
            id: 'evening',
            title: 'أذكار المساء',
            description: 'اختم نهارك بالذكر والطمأنينة',
            icon: 'moon'),
        ActivityDef(
            id: 'quran',
            title: 'قراءة القرآن',
            description: 'وردك اليومي من كتاب الله',
            icon: 'quran',
            target: 5,
            counter: true),
        ActivityDef(
            id: 'istighfar',
            title: 'الاستغفار',
            description: 'أستغفر الله ١٠٠ مرة',
            icon: 'istighfar',
            target: 100,
            step: 10,
            counter: true),
        ActivityDef(
            id: 'salawat',
            title: 'الصلاة على النبي ﷺ',
            description: 'اللهم صل وسلم على نبينا محمد ١٠٠ مرة',
            icon: 'salawat',
            target: 100,
            step: 10,
            counter: true),
        ActivityDef(
            id: 'tasbeeh',
            title: 'التسبيح',
            description: 'سبحان الله، الحمد لله، الله أكبر',
            icon: 'tasbeeh',
            target: 100,
            step: 33,
            counter: true),
        ActivityDef(
            id: 'dua',
            title: 'الدعاء الشخصي',
            description: 'ناجِ ربك بما في قلبك',
            icon: 'dua'),
        ActivityDef(
            id: 'charity',
            title: 'الصدقة',
            description: 'ولو بشق تمرة',
            icon: 'charity'),
        ActivityDef(
            id: 'night',
            title: 'قيام الليل',
            description: 'ركعتان في جوف الليل',
            icon: 'night'),
        ActivityDef(
            id: 'fasting',
            title: 'صيام اليوم',
            description: 'صيام رمضان إيماناً واحتساباً',
            icon: 'fast',
            ramadanOnly: true),
        ActivityDef(
            id: 'taraweeh',
            title: 'صلاة التراويح',
            description: 'قيام ليالي رمضان',
            icon: 'taraweeh',
            ramadanOnly: true),
      ];
}
