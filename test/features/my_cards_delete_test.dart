import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nhom4_ewu/features/flashcard/data/flashcard_repository.dart';
import 'package:nhom4_ewu/features/flashcard/presentation/my_cards_screen.dart';
import 'package:nhom4_ewu/features/flashcard/providers/flashcard_providers.dart';

class FakeCards implements FlashcardRepository {
  final List<String> deleted = [];
  bool fail = false;

  @override
  Future<void> deleteWord(String wordId) async {
    if (fail) throw Exception('offline');
    deleted.add(wordId);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<void> openDeleteDialog(WidgetTester tester, FakeCards cards) async {
  await tester.pumpWidget(ProviderScope(
    overrides: [
      flashcardRepositoryProvider.overrideWithValue(cards),
      myWordsProvider.overrideWith((ref) async => [Word.fromJson({'id': 'w1', 'term': 'habit', 'meaning_vi': 'thói quen'})]),
    ],
    child: const MaterialApp(home: MyCardsScreen()),
  ));
  await tester.pumpAndSettle();
  await tester.tap(find.byTooltip('Tùy chọn'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Xóa'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('bấm Hủy thì không xóa', (tester) async {
    final cards = FakeCards();
    await openDeleteDialog(tester, cards);
    await tester.tap(find.text('Hủy'));
    await tester.pumpAndSettle();
    expect(cards.deleted, isEmpty);
  });

  testWidgets('xác nhận thì xóa đúng thẻ', (tester) async {
    final cards = FakeCards();
    await openDeleteDialog(tester, cards);
    await tester.tap(find.widgetWithText(FilledButton, 'Xóa'));
    await tester.pumpAndSettle();
    expect(cards.deleted, ['w1']);
  });

  testWidgets('xóa lỗi thì báo chưa xóa được', (tester) async {
    final cards = FakeCards()..fail = true;
    await openDeleteDialog(tester, cards);
    await tester.tap(find.widgetWithText(FilledButton, 'Xóa'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Chưa xóa được'), findsOneWidget);
  });
}
