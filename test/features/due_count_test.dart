import 'package:flutter_test/flutter_test.dart';
import 'package:nhom4_ewu/features/flashcard/data/flashcard_repository.dart';

// Tạo nhanh một bộ từ để thử. Các thông tin không liên quan thì để giá trị cố định.
DeckSummary makeDeck({required int due, required int newDue, required int remaining}) {
  return DeckSummary(
    id: 'd',
    title: 'Bộ thử',
    wordCount: 20,
    cardCount: 20,
    dueCount: due,
    newDueCount: newDue,
    remainingNewCards: remaining,
  );
}

void main() {
  test('người mới bấm "Học bộ này" với bộ 20 từ: hôm nay chỉ có 10 thẻ cần ôn', () {
    final DeckSummary deck = makeDeck(due: 20, newDue: 20, remaining: 10);
    expect(deck.dueToday, 10);
    expect(totalDue([deck]), 10);
  });

  test('học đủ 10 thẻ mới rồi: không còn thẻ cần ôn dù bộ vẫn còn 10 thẻ mới', () {
    final DeckSummary deck = makeDeck(due: 10, newDue: 10, remaining: 0);
    expect(deck.dueToday, 0);
    expect(totalDue([deck]), 0);
  });

  test('hai bộ mới dùng chung giới hạn 10 thẻ mới', () {
    final DeckSummary first = makeDeck(due: 20, newDue: 20, remaining: 10);
    final DeckSummary second = makeDeck(due: 20, newDue: 20, remaining: 10);
    expect(totalDue([first, second]), 10);
  });

  test('thẻ ôn lại không bị giới hạn: 5 thẻ cũ + 3 thẻ mới còn được học', () {
    final DeckSummary deck = makeDeck(due: 25, newDue: 20, remaining: 3);
    expect(deck.dueToday, 8);
    expect(totalDue([deck]), 8);
  });

  test('đã học quá giới hạn (số còn lại bị âm) thì tính là 0, không bị trừ vào thẻ cũ', () {
    final DeckSummary deck = makeDeck(due: 6, newDue: 2, remaining: -3);
    expect(deck.dueToday, 4);
  });

  test('không có bộ từ nào', () {
    expect(totalDue([]), 0);
  });
}
