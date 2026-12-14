/// نوع تتبّع التحدي
enum ChallengeType {
  /// مجموع عدّاد نشاط خلال المدة (مثل ١٠٠٠ استغفار)
  activitySum,

  /// عدد الأيام التي أُنجز فيها النشاط
  activityDays,

  /// أيام متتالية بلا انقطاع
  activityStreak,

  /// يسجّل المستخدم إنجاز كل يوم بنفسه
  manual,
}

enum ChallengeCategory { daily, weekly, special, personal }

/// ready: بلغ المستخدم العدد المطلوب ويمكنه الضغط على «أكملت التحدي»
enum ChallengeStatus { notStarted, active, ready, completed, lapsed }

class Challenge {
  final String id;
  final String title;
  final String description;
  final ChallengeCategory category;
  final ChallengeType type;
  final String? activityId;
  final int target;
  final int durationDays;
  final int difficulty; // 1 سهل - 2 متوسط - 3 صعب
  final String badge;
  final String icon;
  final String? stage; // rajab / shaban / ramadan
  final bool custom;

  const Challenge({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.type,
    this.activityId,
    required this.target,
    required this.durationDays,
    this.difficulty = 1,
    required this.badge,
    this.icon = 'star',
    this.stage,
    this.custom = false,
  });

  String get difficultyLabel => const ['', 'سهل', 'متوسط', 'صعب'][difficulty];

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'description': description,
        'durationDays': durationDays,
        'difficulty': difficulty,
        'icon': icon,
      };

  /// التحديات الشخصية يدوية دائماً: يسجّل المستخدم إنجاز كل يوم.
  factory Challenge.personalFromJson(Map<String, dynamic> j) => Challenge(
        id: j['id'] as String,
        title: j['title'] as String,
        description: (j['description'] ?? '') as String,
        category: ChallengeCategory.personal,
        type: ChallengeType.manual,
        target: j['durationDays'] as int,
        durationDays: j['durationDays'] as int,
        difficulty: (j['difficulty'] ?? 1) as int,
        badge: 'وسام: ${j['title']}',
        icon: (j['icon'] ?? 'star') as String,
        custom: true,
      );
}

/// حالة تقدّم المستخدم في تحدٍّ ما (تُحفظ في Hive)
class ChallengeState {
  String startedAt; // yyyy-MM-dd
  bool completed;
  bool forced; // أكمله المستخدم بنفسه بزر «أكملت التحدي»
  List<String> manualDates;
  int manualCount; // عدد مرات تسجيل الإنجاز (+١ في كل ضغطة)

  ChallengeState({
    required this.startedAt,
    this.completed = false,
    this.forced = false,
    List<String>? manualDates,
    this.manualCount = 0,
  }) : manualDates = manualDates ?? [];

  Map<String, dynamic> toJson() => {
        'startedAt': startedAt,
        'completed': completed,
        'forced': forced,
        'manualDates': manualDates,
        'manualCount': manualCount,
      };

  factory ChallengeState.fromJson(Map<String, dynamic> j) => ChallengeState(
        startedAt: j['startedAt'] as String,
        completed: (j['completed'] ?? false) as bool,
        forced: (j['forced'] ?? false) as bool,
        manualDates: List<String>.from((j['manualDates'] ?? []) as List),
        manualCount: ((j['manualCount'] ?? (j['manualDates'] as List?)?.length ?? 0) as num).toInt(),
      );
}

class ChallengeProgress {
  final ChallengeStatus status;
  final int current;
  final int target;
  final bool doneToday; // للتحديات اليدوية
  const ChallengeProgress(this.status, this.current, this.target, {this.doneToday = false});

  double get fraction => target == 0 ? 0 : (current / target).clamp(0.0, 1.0);
}
