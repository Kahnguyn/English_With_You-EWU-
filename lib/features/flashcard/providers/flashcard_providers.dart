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

/// Shared decks plus "Thẻ của tôi", with word and due counts.
final decksProvider = FutureProvider<List<DeckSummary>>((ref) async {
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null) return const [];
  final tz = await _timezone(ref);
  return ref.read(flashcardRepositoryProvider).fetchDecks(userId, dueBefore: endOfStudyDay(ref.read(clockProvider)(), tz));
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

/// Call after a card is reviewed (Phase 6: also after a grammar exercise).
void refreshAfterReview(WidgetRef ref) {
  ref.invalidate(decksProvider);
  // Tab Hôm nay và Tiến độ đọc lại streak, thời gian học, cột hôm nay.
  ref.invalidate(dashboardProvider);
}

/// Call after the user adds, edits or deletes one of their own cards.
void refreshAfterCardChange(WidgetRef ref) {
  ref.invalidate(myWordsProvider);
  ref.invalidate(decksProvider);
  // Xóa một từ đã thuộc làm giảm số "từ đã thuộc".
  ref.invalidate(dashboardProvider);
}
