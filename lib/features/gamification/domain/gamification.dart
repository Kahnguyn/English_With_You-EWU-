// Logic thuần của XP và huy hiệu. Không phụ thuộc Flutter hay Supabase nên test được bằng unit test.
// Máy chủ chỉ lưu kết quả (daily_stats.xp, user_badges); số XP và điều kiện huy hiệu quyết định ở đây.

/// XP cho một lần ôn thẻ (bấm Khó, Vừa hay Dễ đều được).
const xpPerReview = 10;

/// XP cho một câu ngữ pháp trả lời đúng. Trả lời sai không có XP.
const xpPerCorrectAnswer = 20;

int xpForReview() => xpPerReview;

int xpForExercise({required bool isCorrect}) => isCorrect ? xpPerCorrectAnswer : 0;

/// Số liệu đã lưu dùng để xét huy hiệu. Mọi số đều đếm từ dữ liệu trên máy chủ, không đếm trong buổi học.
class BadgeProgress {
  const BadgeProgress({
    this.reviews = 0,
    this.longestStreak = 0,
    this.mastered = 0,
    this.lessonsCompleted = 0,
  });

  /// Tổng số lần ôn thẻ (số dòng review_logs).
  final int reviews;

  /// Streak dài nhất từng đạt: đã đạt mốc thì giữ huy hiệu dù hôm nay streak về 0.
  final int longestStreak;

  /// Số từ đã thuộc, đếm theo isMastered() của Phase 4.
  final int mastered;

  /// Số bài ngữ pháp đã làm xong (GrammarLesson.completed).
  final int lessonsCompleted;
}

/// Một huy hiệu trong bảng `badges`.
class AppBadge {
  const AppBadge({
    required this.id,
    required this.code,
    required this.name,
    required this.description,
    required this.icon,
    required this.rule,
  });

  factory AppBadge.fromJson(Map<String, dynamic> json) => AppBadge(
        id: json['id'] as String,
        code: json['code'] as String,
        name: json['name'] as String,
        description: json['description'] as String,
        icon: json['icon'] as String,
        rule: json['rule'] as Map<String, dynamic>,
      );

  final String id;
  final String code;
  final String name;
  final String description;
  final String icon;

  /// Ví dụ {"type": "streak", "min": 7}.
  final Map<String, dynamic> rule;
}

/// Đạt điều kiện [rule] chưa. Loại điều kiện app chưa biết thì coi như chưa đạt (không trao nhầm).
bool meetsBadgeRule(Map<String, dynamic> rule, BadgeProgress progress) {
  final min = rule['min'];
  if (min is! num) return false;
  final int? value = switch (rule['type']) {
    'reviews' => progress.reviews,
    'streak' => progress.longestStreak,
    'mastered' => progress.mastered,
    'lessons_completed' => progress.lessonsCompleted,
    _ => null,
  };
  return value != null && value >= min;
}

/// Huy hiệu vừa đạt điều kiện mà người dùng chưa có, theo thứ tự của [badges].
List<AppBadge> newlyEarnedBadges(List<AppBadge> badges, Set<String> earnedIds, BadgeProgress progress) => [
      for (final badge in badges)
        if (!earnedIds.contains(badge.id) && meetsBadgeRule(badge.rule, progress)) badge,
    ];
