import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/providers/auth_providers.dart';
import '../../progress/providers/dashboard_providers.dart';
import '../data/grammar_repository.dart';

/// Mọi bài ngữ pháp kèm tiến độ của người dùng, theo thứ tự bài.
final grammarLessonsProvider = FutureProvider<List<GrammarLesson>>((ref) async {
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null) return const [];
  return ref.read(grammarRepositoryProvider).fetchLessons(userId);
});

/// Câu hỏi của một bài.
final lessonExercisesProvider = FutureProvider.autoDispose.family<List<GrammarExercise>, String>(
  (ref, lessonId) => ref.read(grammarRepositoryProvider).fetchExercises(lessonId),
);

/// Gọi sau mỗi câu đã lưu: tải lại tiến độ bài, bài gợi ý ở Hôm nay, streak và biểu đồ ở Tiến độ.
/// Dùng [container] thay cho `ref` để vẫn chạy được khi người dùng đóng màn hình trong lúc đang lưu.
void refreshAfterExercise(ProviderContainer container) {
  container.invalidate(grammarLessonsProvider);
  container.invalidate(dashboardProvider);
}
