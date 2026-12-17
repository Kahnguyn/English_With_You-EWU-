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
import 'package:nhom4_ewu/features/grammar/data/grammar_repository.dart';
import 'package:nhom4_ewu/features/grammar/presentation/practice_screen.dart';
import 'package:nhom4_ewu/features/grammar/providers/grammar_providers.dart';

// Các test ở đây mô phỏng mạng chậm: bấm lưu, rồi đóng màn hình TRƯỚC khi máy chủ trả lời.

class SlowFlashcardRepository implements FlashcardRepository {
  // Máy chủ "trả lời" khi test gọi answer.complete().
  final Completer<void> answer = Completer<void>();

  @override
  Future<void> recordReview({
    required String cardId,
    required ReviewRating rating,
    required CardSchedule next,
    required int durationMs,
  }) {
    return answer.future;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class SlowGrammarRepository implements GrammarRepository {
  final Completer<void> answer = Completer<void>();

  @override
  Future<void> recordAttempt({
    required String exerciseId,
    required String answer,
    required bool isCorrect,
    required int durationMs,
  }) {
    return this.answer.future;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  setUpAll(initTimezones);

  testWidgets('ôn thẻ: đóng màn hình lúc đang lưu thì không lỗi và số liệu vẫn được tải lại', (tester) async {
    final SlowFlashcardRepository repository = SlowFlashcardRepository();
    int timesLoaded = 0;
    final ValueNotifier<bool> screenIsOpen = ValueNotifier(true);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          flashcardRepositoryProvider.overrideWithValue(repository),
          profileProvider.overrideWith((ref) => null),
          reviewQueueProvider.overrideWith((ref, deckId) async {
            return const [
              ReviewCard(
                id: 'c1',
                schedule: CardSchedule(),
                isNew: true,
                word: Word(id: 'w1', term: 'habit', meaningVi: 'thói quen'),
              ),
            ];
          }),
          decksProvider.overrideWith((ref) async {
            timesLoaded = timesLoaded + 1;
            return const [];
          }),
        ],
        child: MaterialApp(
          home: ValueListenableBuilder<bool>(
            valueListenable: screenIsOpen,
            builder: (BuildContext context, bool isOpen, Widget? child) {
              return Consumer(
                builder: (BuildContext context, WidgetRef ref, Widget? child) {
                  ref.watch(decksProvider); // giống tab Từ vựng đang nằm phía sau
                  if (isOpen) {
                    return const ReviewScreen();
                  }
                  return const Text('đã đóng');
                },
              );
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(timesLoaded, 1);

    await tester.tap(find.text('Lật thẻ xem nghĩa'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dễ'));
    await tester.pump();

    // Đóng màn hình, sau đó máy chủ mới trả lời.
    screenIsOpen.value = false;
    await tester.pumpAndSettle();
    repository.answer.complete();
    await tester.pumpAndSettle();

    // Không có lỗi nào bị ném ra, và số thẻ được tải lại lần thứ hai.
    expect(tester.takeException(), isNull);
    expect(timesLoaded, 2);
  });

  testWidgets('làm bài ngữ pháp: đóng màn hình lúc đang lưu thì không lỗi', (tester) async {
    final SlowGrammarRepository repository = SlowGrammarRepository();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          grammarRepositoryProvider.overrideWithValue(repository),
          lessonExercisesProvider.overrideWith((ref, lessonId) async {
            return const [
              GrammarExercise(
                id: 'e1',
                type: 'multiple_choice',
                prompt: '___ you ready?',
                payload: {
                  'options': ['Are', 'Is'],
                  'accepted': ['Are'],
                },
              ),
            ];
          }),
        ],
        child: const MaterialApp(home: PracticeScreen(lessonId: 'l1')),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Are'));
    await tester.pump();
    await tester.tap(find.text('Kiểm tra'));
    await tester.pump();

    // Thay cả app bằng màn hình trống, tức là màn hình làm bài đã đóng.
    await tester.pumpWidget(const SizedBox());
    repository.answer.completeError(Exception('mất mạng'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
