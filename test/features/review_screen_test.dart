import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nhom4_ewu/core/utils/study_day.dart';
import 'package:nhom4_ewu/features/account/providers/profile_provider.dart';
import 'package:nhom4_ewu/features/flashcard/data/flashcard_repository.dart';
import 'package:nhom4_ewu/features/flashcard/domain/sm2.dart';
import 'package:nhom4_ewu/features/flashcard/presentation/review_screen.dart';
import 'package:nhom4_ewu/features/flashcard/providers/flashcard_providers.dart';

/// Records reviews instead of calling Supabase; throws when [fail] is set.
class _FakeRepo implements FlashcardRepository {
  final saved = <({String cardId, ReviewRating rating, CardSchedule next, int durationMs})>[];
  var fail = false;

  /// When set, saving stays in progress until it completes, like a real network call.
  Completer<void>? gate;

  @override
  Future<void> recordReview({
    required String cardId,
    required ReviewRating rating,
    required CardSchedule next,
    required int durationMs,
  }) async {
    if (fail) throw Exception('offline');
    saved.add((cardId: cardId, rating: rating, next: next, durationMs: durationMs));
    await gate?.future;
  }

  /// false = the first request is still on its way, as on a real server.
  @override
  Future<bool> wasReviewSaved({required String cardId, required DateTime dueAt}) async => false;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

const _newCard = ReviewCard(
  id: 'c1',
  schedule: CardSchedule(),
  isNew: true,
  word: Word(id: 'w1', term: 'wake up', phonetic: '/weɪk ʌp/', meaningVi: 'thức dậy', exampleEn: 'I wake up at six.'),
);

const _oldCard = ReviewCard(
  id: 'c2',
  schedule: CardSchedule(easeFactor: 2.5, intervalDays: 6, repetitions: 2),
  isNew: false,
  word: Word(id: 'w2', term: 'habit', meaningVi: 'thói quen'),
);

Future<_FakeRepo> _pump(WidgetTester tester, List<ReviewCard> cards) async {
  final repo = _FakeRepo();
  await tester.pumpWidget(ProviderScope(
    overrides: [
      reviewQueueProvider.overrideWith((ref, deckId) async => cards),
      flashcardRepositoryProvider.overrideWithValue(repo),
      profileProvider.overrideWith((ref) => null),
      clockProvider.overrideWithValue(() => DateTime.utc(2026, 12, 16, 3)),
    ],
    child: const MaterialApp(home: ReviewScreen()),
  ));
  await tester.pumpAndSettle();
  return repo;
}

void main() {
  setUpAll(initTimezones);

  testWidgets('flip, rate with the interval shown, then the summary', (tester) async {
    final repo = await _pump(tester, [_newCard, _oldCard]);

    expect(find.text('1/2'), findsOneWidget);
    expect(find.text('wake up'), findsOneWidget);
    expect(find.text('Thẻ mới'), findsOneWidget);
    expect(find.text('thức dậy'), findsNothing);

    await tester.tap(find.text('wake up')); // tap flips
    await tester.pumpAndSettle();
    expect(find.text('thức dậy'), findsOneWidget);
    expect(find.text('I wake up at six.'), findsOneWidget);
    expect(find.bySemanticsLabel('Khó · ôn lại sau 1 ngày'), findsOneWidget);
    expect(find.bySemanticsLabel('Vừa · ôn lại sau 1 ngày'), findsOneWidget);
    expect(find.bySemanticsLabel('Dễ · ôn lại sau 3 ngày'), findsOneWidget);

    await tester.tap(find.text('Dễ'));
    await tester.pumpAndSettle();
    expect(repo.saved.single.cardId, 'c1');
    expect(repo.saved.single.rating, ReviewRating.easy);
    expect(repo.saved.single.next.intervalDays, 3);
    expect(repo.saved.single.durationMs, lessThanOrEqualTo(maxReviewDurationMs));

    expect(find.text('2/2'), findsOneWidget);
    await tester.fling(find.text('habit'), const Offset(-300, 0), 1000); // swipe flips
    await tester.pumpAndSettle();
    expect(find.text('thói quen'), findsOneWidget);
    expect(find.bySemanticsLabel('Vừa · ôn lại sau 15 ngày'), findsOneWidget);

    await tester.tap(find.text('Khó'));
    await tester.pumpAndSettle();
    expect(repo.saved.last.next.intervalDays, 1);
    expect(repo.saved.last.next.repetitions, 0);

    expect(find.text('Hoàn thành lượt ôn!'), findsOneWidget);
    expect(find.text('Đã ôn 2 thẻ'), findsOneWidget);
    expect(find.text('Khó: 1   Vừa: 0   Dễ: 1'), findsOneWidget);
  });

  testWidgets('nothing due: empty message', (tester) async {
    await _pump(tester, const []);
    expect(find.text('Hôm nay hết thẻ cần ôn. Quay lại vào ngày mai nhé!'), findsOneWidget);
  });

  testWidgets('double tap before the rebuild: one review, no skipped card', (tester) async {
    final repo = await _pump(tester, [_newCard, _oldCard]);
    await tester.tap(find.text('Lật thẻ xem nghĩa'));
    await tester.pumpAndSettle();

    repo.gate = Completer<void>();
    await tester.tap(find.text('Vừa'));
    await tester.tap(find.text('Vừa')); // no pump in between: the button is not disabled yet
    repo.gate!.complete();
    await tester.pumpAndSettle();

    expect(repo.saved.map((r) => r.cardId), ['c1']);
    expect(find.text('2/2'), findsOneWidget);
  });

  testWidgets('save fails: message shown, the same card stays', (tester) async {
    final repo = await _pump(tester, [_newCard]);
    repo.fail = true;
    await tester.tap(find.text('Lật thẻ xem nghĩa'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Vừa'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Chưa lưu được'), findsOneWidget);
    expect(find.text('1/1'), findsOneWidget);
    expect(find.text('thức dậy'), findsOneWidget);
  });
}
