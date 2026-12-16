import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/study_day.dart';
import '../../account/providers/profile_provider.dart';
import '../../auth/providers/auth_providers.dart';
import '../../flashcard/providers/flashcard_providers.dart';
import '../data/dashboard_repository.dart';
import '../domain/streak.dart';

/// Số liệu dùng chung cho tab Hôm nay và Tiến độ. Làm mới bằng refreshAfterReview() sau mỗi lượt ôn.
final dashboardProvider = FutureProvider<Dashboard>((ref) async {
  final userId = ref.watch(currentUserIdProvider);
  // "Hôm nay" theo múi giờ trong hồ sơ; chờ hồ sơ tải xong chứ không đoán.
  final tz = (await ref.watch(profileProvider.future))?.timezone ?? defaultTimezone;
  final today = studyDay(ref.read(clockProvider)(), tz);
  if (userId == null) return Dashboard(stats: const [], masteredCount: 0, today: today);

  final repo = ref.read(dashboardRepositoryProvider);
  final (stats, mastered) = await (repo.fetchDailyStats(userId), repo.countMastered(userId)).wait;
  return Dashboard(stats: stats, masteredCount: mastered, today: today);
});
