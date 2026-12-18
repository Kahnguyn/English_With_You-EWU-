import 'package:flutter_test/flutter_test.dart';
import 'package:nhom4_ewu/features/gamification/domain/gamification.dart';

AppBadge _badge(String code, String type, int min) => AppBadge(
      id: 'id-$code',
      code: code,
      name: code,
      description: '',
      icon: 'star',
      rule: {'type': type, 'min': min},
    );

void main() {
  group('XP', () {
    test('10 XP mỗi lần ôn thẻ', () => expect(xpForReview(), 10));
    test('20 XP mỗi câu đúng, 0 XP câu sai', () {
      expect(xpForExercise(isCorrect: true), 20);
      expect(xpForExercise(isCorrect: false), 0);
    });
  });

  group('meetsBadgeRule', () {
    test('đúng mốc thì đạt, thiếu 1 thì chưa', () {
      expect(meetsBadgeRule({'type': 'reviews', 'min': 1}, const BadgeProgress(reviews: 1)), isTrue);
      expect(meetsBadgeRule({'type': 'reviews', 'min': 1}, const BadgeProgress()), isFalse);
      expect(meetsBadgeRule({'type': 'streak', 'min': 3}, const BadgeProgress(longestStreak: 3)), isTrue);
      expect(meetsBadgeRule({'type': 'streak', 'min': 7}, const BadgeProgress(longestStreak: 6)), isFalse);
      expect(meetsBadgeRule({'type': 'mastered', 'min': 50}, const BadgeProgress(mastered: 50)), isTrue);
      expect(meetsBadgeRule({'type': 'mastered', 'min': 100}, const BadgeProgress(mastered: 99)), isFalse);
      expect(meetsBadgeRule({'type': 'lessons_completed', 'min': 3}, const BadgeProgress(lessonsCompleted: 3)), isTrue);
    });

    test('streak xét theo streak dài nhất: đã đạt thì không mất', () {
      // Hôm nay streak hiện tại về 0 nhưng từng học 7 ngày liền.
      expect(meetsBadgeRule({'type': 'streak', 'min': 7}, const BadgeProgress(longestStreak: 7)), isTrue);
    });

    test('loại điều kiện lạ hoặc thiếu min thì không trao', () {
      expect(meetsBadgeRule({'type': 'friends', 'min': 1}, const BadgeProgress(reviews: 99)), isFalse);
      expect(meetsBadgeRule({'type': 'reviews'}, const BadgeProgress(reviews: 99)), isFalse);
      expect(meetsBadgeRule({'type': 'reviews', 'min': '1'}, const BadgeProgress(reviews: 99)), isFalse);
    });
  });

  group('newlyEarnedBadges', () {
    final badges = [
      _badge('first_review', 'reviews', 1),
      _badge('streak_3', 'streak', 3),
      _badge('mastered_50', 'mastered', 50),
    ];

    test('chỉ trả huy hiệu đạt điều kiện và chưa có', () {
      final earned = newlyEarnedBadges(badges, {'id-first_review'}, const BadgeProgress(reviews: 5, longestStreak: 3));
      expect(earned.map((b) => b.code), ['streak_3']);
    });

    test('đã có hết thì không trao lại', () {
      final earned = newlyEarnedBadges(
        badges,
        {'id-first_review', 'id-streak_3', 'id-mastered_50'},
        const BadgeProgress(reviews: 100, longestStreak: 10, mastered: 60),
      );
      expect(earned, isEmpty);
    });

    test('giữ đúng thứ tự huy hiệu', () {
      final earned = newlyEarnedBadges(badges, {}, const BadgeProgress(reviews: 1, longestStreak: 3, mastered: 50));
      expect(earned.map((b) => b.code), ['first_review', 'streak_3', 'mastered_50']);
    });
  });
}
