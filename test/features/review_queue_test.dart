import 'package:flutter_test/flutter_test.dart';
import 'package:nhom4_ewu/features/flashcard/data/flashcard_repository.dart';
import 'package:nhom4_ewu/features/flashcard/domain/sm2.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

ReviewCard _card(String id, {required bool isNew}) =>
    ReviewCard(id: id, schedule: const CardSchedule(), isNew: isNew, word: Word(id: 'w$id', term: id));

void main() {
  final due = [
    for (var i = 0; i < 15; i++) _card('n$i', isNew: true),
    _card('r1', isNew: false),
    _card('r2', isNew: false),
  ];

  test('reviews come first, then new cards up to the daily limit', () {
    final queue = buildReviewQueue(due, newLimit: newCardsPerDay);
    expect(queue.take(2).map((c) => c.id), ['r1', 'r2']);
    expect(queue.where((c) => c.isNew).length, 10);
  });

  test('new cards already started today count against the limit', () {
    expect(buildReviewQueue(due, newLimit: newCardsPerDay - 7).where((c) => c.isNew).length, 3);
    expect(buildReviewQueue(due, newLimit: newCardsPerDay - 12).where((c) => c.isNew), isEmpty);
  });

  test('error texts', () {
    expect(flashcardErrorMessage(const PostgrestException(message: 'dup', code: '23505')), 'Bạn đã có thẻ cho từ này rồi.');
    expect(flashcardErrorMessage(Exception('socket')), contains('Kiểm tra mạng'));
  });
}
