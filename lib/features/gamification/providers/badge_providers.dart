import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../auth/providers/auth_providers.dart';
import '../../grammar/providers/grammar_providers.dart';
import '../../progress/data/dashboard_repository.dart';
import '../../progress/providers/dashboard_providers.dart';
import '../data/badge_repository.dart';
import '../domain/gamification.dart';

/// Lưới huy hiệu ở tab Tiến độ: mọi huy hiệu, cái nào đã nhận.
final badgesProvider = FutureProvider<List<BadgeStatus>>((ref) async {
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null) return const [];
  return ref.read(badgeRepositoryProvider).fetchBadges(userId);
});

/// Xét huy hiệu sau một buổi học và lưu cái mới đạt. Trả về các huy hiệu vừa nhận để hiện hộp thoại chúc mừng.
///
/// Chỉ dựa trên dữ liệu đã lưu trên máy chủ (dashboard, bài ngữ pháp, số lần ôn), không đếm trong buổi học.
/// Dùng [container] thay cho `ref` vì cùng lý do với refreshAfterReview(): màn hình có thể đã đóng.
/// Lỗi mạng thì bỏ qua: buổi học sau sẽ xét lại, huy hiệu không mất.
Future<List<AppBadge>> checkNewBadges(ProviderContainer container) async {
  try {
    final userId = container.read(currentUserIdProvider);
    if (userId == null) return const [];

    final badgeRepo = container.read(badgeRepositoryProvider);
    final (statuses, dashboard, lessons, reviews) = await (
      badgeRepo.fetchBadges(userId),
      container.read(dashboardProvider.future),
      container.read(grammarLessonsProvider.future),
      container.read(dashboardRepositoryProvider).countReviews(userId),
    ).wait;

    final progress = BadgeProgress(
      reviews: reviews,
      longestStreak: dashboard.streak.longest,
      mastered: dashboard.masteredCount,
      lessonsCompleted: lessons.where((l) => l.completed).length,
    );
    final candidates = newlyEarnedBadges(
      [for (final s in statuses) s.badge],
      {for (final s in statuses) if (s.earned) s.badge.id},
      progress,
    );
    if (candidates.isEmpty) return const [];

    final saved = await badgeRepo.awardBadges(userId, candidates.map((b) => b.id));
    container.invalidate(badgesProvider);
    return [for (final b in candidates) if (saved.contains(b.id)) b];
  } catch (error) {
    debugPrint('Chưa xét được huy hiệu: $error');
    return const [];
  }
}
