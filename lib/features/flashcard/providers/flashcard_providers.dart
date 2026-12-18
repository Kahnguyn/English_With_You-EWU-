import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/study_day.dart';
import '../../account/providers/profile_provider.dart';
import '../../auth/providers/auth_providers.dart';
import '../../progress/providers/dashboard_providers.dart';
import '../data/flashcard_repository.dart';
import '../domain/sm2.dart';

/// The clock for "today". Screens and providers read the time here, never DateTime.now(), so tests can fix it.
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// The signed-in user's timezone for study days; waits for the profile instead of guessing.
Future<String> _timezone(Ref ref) async => (await ref.watch(profileProvider.future))?.timezone ?? defaultTimezone;

/// Danh sách bộ từ chung và bộ "Thẻ của tôi", kèm số từ và số thẻ đến hạn.
final decksProvider = FutureProvider<List<DeckSummary>>((ref) async {
  final String? userId = ref.watch(currentUserIdProvider);
  if (userId == null) {
    return const [];
  }

  // "Hôm nay" bắt đầu và kết thúc lúc nào là tùy múi giờ của người dùng.
  final String timezone = await _timezone(ref);
  final DateTime now = ref.read(clockProvider)();
  final DateTime startOfToday = startOfStudyDay(studyDay(now, timezone), timezone);
  final DateTime endOfToday = endOfStudyDay(now, timezone);

  // Đếm số thẻ mới đã học hôm nay để biết còn được học bao nhiêu thẻ mới nữa.
  final FlashcardRepository repository = ref.read(flashcardRepositoryProvider);
  final int newCardsToday = await repository.countNewCardsStartedSince(userId, startOfToday);

  return repository.fetchDecks(
    userId,
    dueBefore: endOfToday,
    remainingNewCards: newCardsPerDay - newCardsToday,
  );
});

/// Today's review session. Arg: null = every deck, [myCardsDeckId] = own cards, else a deck id.
/// Due = due_at before the end of today's study day; new cards capped at [newCardsPerDay] per study day.
final reviewQueueProvider = FutureProvider.autoDispose.family<List<ReviewCard>, String?>((ref, deckId) async {
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null) return const [];
  final tz = await _timezone(ref);
  final now = ref.read(clockProvider)();
  final repo = ref.read(flashcardRepositoryProvider);
  final (due, startedToday) = await (
    repo.fetchDueCards(userId, dueBefore: endOfStudyDay(now, tz), deckId: deckId),
    repo.countNewCardsStartedSince(userId, startOfStudyDay(studyDay(now, tz), tz)),
  ).wait;
  return buildReviewQueue(due, newLimit: newCardsPerDay - startedToday);
});

/// Words in "Thẻ của tôi", newest first.
final myWordsProvider = FutureProvider<List<Word>>((ref) async {
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null) return const [];
  return ref.read(flashcardRepositoryProvider).fetchMyWords(userId);
});

/// Từ đã có trong flashcard (viết thường). Bài đọc dùng để tô từ và chặn thêm trùng.
/// autoDispose: mỗi lần mở bài đọc thì tải lại, nên thấy cả thẻ vừa thêm ở màn khác.
final knownTermsProvider = FutureProvider.autoDispose<Set<String>>((ref) async {
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null) return const {};
  return ref.read(flashcardRepositoryProvider).fetchKnownTerms(userId);
});

/// Gọi sau khi ôn xong một thẻ: tải lại số thẻ cần ôn, streak, thời gian học và biểu đồ.
///
/// [container] là nơi Riverpod cất dữ liệu. Dùng container chứ không dùng `ref` của màn hình, vì
/// người dùng có thể bấm nút đóng màn hình trong lúc đang lưu. Màn hình đóng rồi mà còn dùng `ref`
/// thì app báo lỗi và số liệu không được cập nhật; container thì vẫn còn sống.
void refreshAfterReview(ProviderContainer container) {
  container.invalidate(decksProvider);
  container.invalidate(dashboardProvider);
}

/// Gọi sau khi người dùng thêm, sửa hoặc xóa thẻ của mình.
/// Dùng [container] vì cùng lý do với [refreshAfterReview].
void refreshAfterCardChange(ProviderContainer container) {
  container.invalidate(myWordsProvider);
  container.invalidate(decksProvider);
  container.invalidate(knownTermsProvider);
  // Xóa một từ đã thuộc thì số "từ đã thuộc" ở tab Tiến độ cũng giảm.
  container.invalidate(dashboardProvider);
}
