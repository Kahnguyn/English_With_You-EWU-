import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../flashcard/providers/flashcard_providers.dart';
import '../../grammar/providers/grammar_providers.dart';
import '../../progress/providers/dashboard_providers.dart';
import '../../reading/providers/reading_providers.dart';
import '../data/admin_repository.dart';

/// Bộ từ chung, theo thứ tự hiển thị.
final adminDecksProvider = FutureProvider.autoDispose<List<AdminDeck>>(
  (ref) => ref.read(adminRepositoryProvider).fetchDecks(),
);

/// Từ của một bộ chung, xếp theo chữ cái.
final adminWordsProvider = FutureProvider.autoDispose.family<List<AdminWord>, String>(
  (ref, deckId) => ref.read(adminRepositoryProvider).fetchWords(deckId),
);

/// Bài ngữ pháp, theo thứ tự hiển thị.
final adminLessonsProvider = FutureProvider.autoDispose<List<AdminLesson>>(
  (ref) => ref.read(adminRepositoryProvider).fetchLessons(),
);

/// Câu hỏi của một bài.
final adminExercisesProvider = FutureProvider.autoDispose.family<List<AdminExercise>, String>(
  (ref, lessonId) => ref.read(adminRepositoryProvider).fetchExercises(lessonId),
);

/// Bài đọc, theo thứ tự hiển thị.
final adminReadingsProvider = FutureProvider.autoDispose<List<AdminReading>>(
  (ref) => ref.read(adminRepositoryProvider).fetchReadings(),
);

/// Gọi sau mỗi lần thêm, sửa, xóa nội dung: tải lại danh sách quản trị VÀ các màn của người học,
/// để người học (kể cả chính admin đang dùng máy này) thấy thay đổi ngay khi mở lại tab.
/// Dùng [container] vì cùng lý do với refreshAfterReview(): màn hình có thể đã đóng trong lúc lưu.
void refreshAfterContentChange(ProviderContainer container) {
  container.invalidate(adminDecksProvider);
  container.invalidate(adminWordsProvider);
  container.invalidate(adminLessonsProvider);
  container.invalidate(adminExercisesProvider);
  container.invalidate(decksProvider);
  container.invalidate(reviewQueueProvider);
  container.invalidate(grammarLessonsProvider);
  container.invalidate(lessonExercisesProvider);
  container.invalidate(adminReadingsProvider);
  container.invalidate(readingPassagesProvider);
  container.invalidate(readingPassageProvider);
  // Xóa từ đã thuộc hoặc xóa bài đã làm thì số liệu tiến độ cũng đổi.
  container.invalidate(dashboardProvider);
}
