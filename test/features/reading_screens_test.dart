import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nhom4_ewu/features/auth/providers/auth_providers.dart';
import 'package:nhom4_ewu/features/dictionary/data/dictionary_repository.dart';
import 'package:nhom4_ewu/features/dictionary/providers/dictionary_providers.dart';
import 'package:nhom4_ewu/features/flashcard/presentation/word_sheet.dart';
import 'package:nhom4_ewu/features/flashcard/providers/flashcard_providers.dart';
import 'package:nhom4_ewu/features/reading/data/reading_repository.dart';
import 'package:nhom4_ewu/features/reading/presentation/reading_list_screen.dart';
import 'package:nhom4_ewu/features/reading/presentation/reading_screen.dart';
import 'package:nhom4_ewu/features/reading/providers/reading_providers.dart';

const List<ReadingPassage> _passages = [
  ReadingPassage(
    id: 'r1',
    title: 'My Morning Routine',
    level: 'A1',
    content: 'I wake up early. It is a good habit.\n\nBreakfast is important.',
    source: 'EWU tự viết',
  ),
  ReadingPassage(
    id: 'r2',
    title: 'Working From Home',
    level: 'B1',
    content: 'Working from home saves time.',
    source: 'EWU tự viết',
  ),
];

/// Gọi hàm `onTap` của TextSpan đầu tiên chứa đúng [word] trong cây Text.rich.
void _tapSpanWord(WidgetTester tester, String word) {
  final Iterable<RichText> texts = tester.widgetList<RichText>(find.byType(RichText));
  for (final RichText rich in texts) {
    GestureRecognizer? found;
    rich.text.visitChildren((InlineSpan span) {
      if (span is TextSpan && span.text == word && span.recognizer != null) {
        found = span.recognizer;
        return false;
      }
      return true;
    });
    if (found case final TapGestureRecognizer tap) {
      tap.onTap!();
      return;
    }
  }
  fail('Không tìm thấy từ chạm được "$word"');
}

/// Tìm TextSpan của từ [word] trong [TappableParagraph].
TextSpan? _findParagraphSpan(WidgetTester tester, String word) {
  for (final RichText rich in tester.widgetList<RichText>(
    find.descendant(of: find.byType(TappableParagraph), matching: find.byType(RichText)),
  )) {
    TextSpan? match;
    rich.text.visitChildren((InlineSpan span) {
      if (span is TextSpan && span.text == word) {
        match = span;
        return false;
      }
      return true;
    });
    if (match != null) {
      return match;
    }
  }
  return null;
}

void main() {
  group('ReadingListScreen', () {
    testWidgets('hiện danh sách bài đọc với trình độ và số từ', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [readingPassagesProvider.overrideWith((ref) async => _passages)],
          child: const MaterialApp(home: ReadingListScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('My Morning Routine'), findsOneWidget);
      expect(find.text('A1'), findsOneWidget);
      expect(find.text('12 từ'), findsOneWidget);
      expect(find.text('Working From Home'), findsOneWidget);
      expect(find.text('B1'), findsOneWidget);
    });

    testWidgets('trạng thái đang tải', (tester) async {
      final completer = Completer<List<ReadingPassage>>();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [readingPassagesProvider.overrideWith((ref) => completer.future)],
          child: const MaterialApp(home: ReadingListScreen()),
        ),
      );
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });

    testWidgets('danh sách trống', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [readingPassagesProvider.overrideWith((ref) async => const [])],
          child: const MaterialApp(home: ReadingListScreen()),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Chưa có bài đọc nào.'), findsOneWidget);
    });

    testWidgets('lỗi mạng hiện nút Thử lại', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [readingPassagesProvider.overrideWith((ref) async => throw Exception('offline'))],
          child: const MaterialApp(home: ReadingListScreen()),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Thử lại'), findsOneWidget);
    });
  });

  group('ReadingScreen', () {
    testWidgets('hiện nội dung, nguồn, tô nhẹ từ đã có và chạm từ mở WordSheet', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            currentUserIdProvider.overrideWithValue('u1'),
            readingPassageProvider.overrideWith((ref, id) async => _passages.first),
            knownTermsProvider.overrideWith((ref) async => {'habit'}),
            dictionaryLookupProvider.overrideWith((ref, t) async => const DictionaryLookupResult.notFound()),
          ],
          child: const MaterialApp(home: ReadingScreen(passageId: 'r1')),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('My Morning Routine'), findsOneWidget);
      expect(find.textContaining('Nguồn:'), findsNothing);

      // Từ "habit" đã có trong flashcard → được tô nền; từ "Breakfast" chưa có → không tô nền.
      final TextSpan? habitSpan = _findParagraphSpan(tester, 'habit');
      final TextSpan? breakfastSpan = _findParagraphSpan(tester, 'Breakfast');
      final TextSpan? periodSpan = _findParagraphSpan(tester, '.');
      expect(habitSpan?.style?.backgroundColor, isNotNull);
      expect(habitSpan?.semanticsLabel, 'habit (đã có)');
      expect(breakfastSpan?.style?.backgroundColor, isNull);
      expect(breakfastSpan?.semanticsLabel, isNull);
      expect(periodSpan?.semanticsLabel, isNull);

      // Chạm "Breakfast" → mở WordSheet với từ đã chuẩn hóa và câu ví dụ.
      _tapSpanWord(tester, 'Breakfast');
      await tester.pumpAndSettle();

      expect(find.descendant(of: find.byType(WordSheet), matching: find.text('breakfast')), findsOneWidget);
      expect(
        find.descendant(of: find.byType(WordSheet), matching: find.text('Breakfast is important.')),
        findsOneWidget,
      );
      expect(find.text('Thêm vào flashcard'), findsOneWidget);
    });

    testWidgets('không tìm thấy bài đọc', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            readingPassageProvider.overrideWith((ref, id) async => null),
            knownTermsProvider.overrideWith((ref) async => const {}),
          ],
          child: const MaterialApp(home: ReadingScreen(passageId: 'missing')),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Không tìm thấy bài đọc này.'), findsOneWidget);
    });

    testWidgets('lỗi mạng hiện nút Thử lại', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            readingPassageProvider.overrideWith((ref, id) async => throw Exception('offline')),
            knownTermsProvider.overrideWith((ref) async => const {}),
          ],
          child: const MaterialApp(home: ReadingScreen(passageId: 'r1')),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Thử lại'), findsOneWidget);
    });
  });
}
