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

/// Máy chủ giả. Lần lưu đầu tiên luôn báo hết thời gian chờ ở phía app.
/// [firstSaveReachedServer] cho biết lần lưu đó thật ra có tới được máy chủ hay không.
class TimeoutFlashcardRepository implements FlashcardRepository {
  TimeoutFlashcardRepository({required this.firstSaveReachedServer});

  final bool firstSaveReachedServer;

  int timesCalled = 0;

  /// Số lượt ôn máy chủ đã ghi lại.
  int timesSavedOnServer = 0;

  /// Ngày ôn kế tiếp đang nằm trên máy chủ.
  DateTime? dueAtOnServer;

  @override
  Future<void> recordReview({
    required String cardId,
    required ReviewRating rating,
    required CardSchedule next,
    required int durationMs,
  }) async {
    timesCalled = timesCalled + 1;
    final bool isFirstCall = timesCalled == 1;
    if (!isFirstCall || firstSaveReachedServer) {
      timesSavedOnServer = timesSavedOnServer + 1;
      dueAtOnServer = next.dueAt;
    }
    if (isFirstCall) {
      throw TimeoutException('mạng chậm');
    }
  }

  @override
  Future<bool> wasReviewSaved({required String cardId, required DateTime dueAt}) async {
    return dueAtOnServer == dueAt;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<void> openReviewAndRateTwice(WidgetTester tester, TimeoutFlashcardRepository repository) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        flashcardRepositoryProvider.overrideWithValue(repository),
        profileProvider.overrideWith((ref) => null),
        clockProvider.overrideWithValue(() => DateTime.utc(2026, 12, 16, 3)),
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
      ],
      child: const MaterialApp(home: ReviewScreen()),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text('Lật thẻ xem nghĩa'));
  await tester.pumpAndSettle();

  // Lần 1: app báo chưa lưu được.
  await tester.tap(find.text('Dễ'));
  await tester.pumpAndSettle();
  expect(find.textContaining('Chưa lưu được'), findsOneWidget);

  // Thông báo lỗi nằm đè lên 3 nút đánh giá trong 4 giây, chờ nó tắt đã.
  await tester.pump(const Duration(seconds: 5));
  await tester.pumpAndSettle();

  // Lần 2: người dùng bấm lại.
  await tester.tap(find.text('Dễ'));
  await tester.pumpAndSettle();
  expect(find.text('Đã ôn 1 thẻ'), findsOneWidget);
}

void main() {
  setUpAll(initTimezones);

  testWidgets('máy chủ đã lưu nhưng app báo lỗi: bấm lại không bị tính thành 2 lượt', (tester) async {
    final TimeoutFlashcardRepository repository = TimeoutFlashcardRepository(firstSaveReachedServer: true);
    await openReviewAndRateTwice(tester, repository);
    expect(repository.timesSavedOnServer, 1);
  });

  testWidgets('máy chủ chưa lưu: bấm lại thì lưu như bình thường', (tester) async {
    final TimeoutFlashcardRepository repository = TimeoutFlashcardRepository(firstSaveReachedServer: false);
    await openReviewAndRateTwice(tester, repository);
    expect(repository.timesSavedOnServer, 1);
  });
}
