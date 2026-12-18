import 'package:flutter_test/flutter_test.dart';
import 'package:nhom4_ewu/features/reading/domain/reading_text.dart';

void main() {
  group('normalizeTerm', () {
    test('chữ thường, bỏ dấu câu đầu và cuối', () {
      expect(normalizeTerm('Hello,'), 'hello');
      expect(normalizeTerm('"Breakfast'), 'breakfast');
      expect(normalizeTerm('(luggage).'), 'luggage');
      expect(normalizeTerm('DEADLINE!'), 'deadline');
    });

    test('giữ dấu nháy và gạch nối ở giữa từ', () {
      expect(normalizeTerm("Don't"), "don't");
      expect(normalizeTerm('well-known.'), 'well-known');
      expect(normalizeTerm("I'd"), "i'd");
    });

    test('nháy cong thành nháy thẳng', () {
      expect(normalizeTerm('don’t'), "don't");
      expect(normalizeTerm('‘Hello’'), 'hello');
    });

    test("bỏ đuôi sở hữu 's, trừ từ rút gọn", () {
      expect(normalizeTerm("John's"), 'john');
      expect(normalizeTerm('mother’s'), 'mother');
      expect(normalizeTerm("It's"), "it's");
      expect(normalizeTerm("let's"), "let's");
    });

    test('không đưa về dạng gốc', () {
      expect(normalizeTerm('running'), 'running');
      expect(normalizeTerm('Groceries'), 'groceries');
    });

    test('không có chữ cái thì không phải từ để học', () {
      expect(normalizeTerm('2026'), isNull);
      expect(normalizeTerm('...'), isNull);
      expect(normalizeTerm(''), isNull);
      expect(normalizeTerm('   '), isNull);
    });

    test('gộp nhiều dấu cách', () {
      expect(normalizeTerm('  check   in '), 'check in');
    });

    test('cùng một từ viết khác nhau ra cùng một kết quả (để kiểm tra trùng)', () {
      final Set<String?> forms = {'Habit', 'habit.', '"HABIT"', 'habit,'}.map(normalizeTerm).toSet();
      expect(forms, {'habit'});
    });
  });

  group('tokenizePassage', () {
    test('ghép lại các mẩu thì ra đúng đoạn văn gốc', () {
      const String text = 'Mr. Nam said, "I\'d like to check in, please." It was 2 o\'clock — late!';
      final List<ReadingToken> tokens = tokenizeParagraph(text);
      expect(tokens.map((t) => t.text).join(), text);
      for (final ReadingToken t in tokens) {
        expect(text.substring(t.start, t.start + t.text.length), t.text);
      }
    });

    test('tách từ, giữ dấu câu ở ngoài từ', () {
      final List<ReadingToken> tokens = tokenizeParagraph('Hello, world!');
      expect(tokens.map((t) => t.text).toList(), ['Hello', ', ', 'world', '!']);
      expect(tokens.map((t) => t.isWord).toList(), [true, false, true, false]);
    });

    test('từ có nháy và gạch nối là một từ; số không chạm được', () {
      final List<ReadingToken> words =
          tokenizeParagraph("Don't miss the well-known café in 2026.").where((t) => t.isWord).toList();
      expect(words.map((t) => t.text).toList(), ["Don't", 'miss', 'the', 'well-known', 'café', 'in']);
    });

    test('tách đoạn theo dòng trống, xuống dòng đơn thành dấu cách', () {
      final List<ReadingParagraph> paragraphs = tokenizePassage('First line\nsame paragraph.\r\n\r\n  Second one.  \n\n\n');
      expect(paragraphs.map((p) => p.text).toList(), ['First line same paragraph.', 'Second one.']);
    });

    test('bài rỗng thì không có đoạn nào', () {
      expect(tokenizePassage('  \n\n '), isEmpty);
    });
  });

  group('sentenceAround', () {
    const String paragraph =
        'Mr. Nam arrived at two. He said, "Good afternoon. I\'d like to check in, please." The receptionist smiled!';

    int indexOf(String word) => paragraph.indexOf(word);

    test('lấy đúng câu chứa từ', () {
      expect(sentenceAround(paragraph, indexOf('receptionist')), 'The receptionist smiled!');
    });

    test('"Mr." không làm cắt câu', () {
      expect(sentenceAround(paragraph, indexOf('arrived')), 'Mr. Nam arrived at two.');
    });

    test('câu trong lời thoại bỏ dấu ngoặc kép lẻ', () {
      expect(sentenceAround(paragraph, indexOf('like')), "I'd like to check in, please.");
    });

    test('đoạn không có dấu chấm thì lấy cả đoạn', () {
      expect(sentenceAround('no punctuation here', 3), 'no punctuation here');
    });

    test('vị trí ngoài phạm vi không lỗi', () {
      expect(sentenceAround('One. Two.', 999), 'Two.');
      expect(sentenceAround('', 0), '');
    });
  });

  test('countWords', () {
    expect(countWords("Hello, world! Don't stop."), 4);
  });
}
