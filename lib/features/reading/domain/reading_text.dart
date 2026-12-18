/// Hàm thuần cho bài đọc: tách từ để chạm được, chuẩn hóa từ trước khi lưu, lấy câu chứa từ.
/// Không gọi mạng, không dùng Flutter: unit test trong test/features/reading_text_test.dart.
library;

import '../../flashcard/domain/term.dart';

export '../../flashcard/domain/term.dart' show normalizeTerm;

/// Một mẩu chữ trong đoạn văn. Ghép `text` của mọi mẩu theo thứ tự thì ra đúng đoạn văn ban đầu.
class ReadingToken {
  const ReadingToken({required this.text, required this.isWord, required this.start});

  final String text;

  /// `true` = một từ chạm được; `false` = khoảng trắng hoặc dấu câu, chỉ để hiển thị.
  final bool isWord;

  /// Vị trí ký tự đầu tiên của mẩu này trong đoạn văn (dùng để tìm câu chứa từ).
  final int start;
}

/// Một đoạn văn đã tách từ.
class ReadingParagraph {
  const ReadingParagraph({required this.text, required this.tokens});

  final String text;
  final List<ReadingToken> tokens;
}

/// Một từ: chữ cái hoặc chữ số, có thể nối bằng dấu nháy hoặc gạch nối ở GIỮA
/// (don't, I'd, well-known). Dấu nháy hoặc gạch nối ở đầu/cuối không thuộc về từ.
final RegExp _wordPattern = RegExp(r"[\p{L}\p{N}]+(?:['’‘\-][\p{L}\p{N}]+)*", unicode: true);

/// Tách nội dung bài đọc thành các đoạn (cách nhau bằng dòng trống), mỗi đoạn tách thành các mẩu.
/// Xuống dòng đơn trong một đoạn được coi như một dấu cách.
List<ReadingParagraph> tokenizePassage(String content) {
  final List<ReadingParagraph> paragraphs = [];
  final String normalizedNewlines = content.replaceAll('\r\n', '\n');
  for (final String block in normalizedNewlines.split(RegExp(r'\n\s*\n'))) {
    final String text = block.trim().replaceAll(RegExp(r'\s*\n\s*'), ' ');
    if (text.isEmpty) {
      continue;
    }
    paragraphs.add(ReadingParagraph(text: text, tokens: tokenizeParagraph(text)));
  }
  return paragraphs;
}

/// Tách một đoạn thành các mẩu, giữ nguyên dấu câu và khoảng trắng để hiển thị đúng như bài gốc.
List<ReadingToken> tokenizeParagraph(String text) {
  final List<ReadingToken> tokens = [];
  int position = 0;
  for (final RegExpMatch match in _wordPattern.allMatches(text)) {
    if (match.start > position) {
      tokens.add(ReadingToken(text: text.substring(position, match.start), isWord: false, start: position));
    }
    final String word = match.group(0)!;
    // Số thuần (2026) không có nghĩa để học: hiển thị bình thường, không chạm được.
    tokens.add(ReadingToken(text: word, isWord: normalizeTerm(word) != null, start: match.start));
    position = match.end;
  }
  if (position < text.length) {
    tokens.add(ReadingToken(text: text.substring(position), isWord: false, start: position));
  }
  return tokens;
}

/// Viết tắt có dấu chấm nhưng không kết thúc câu.
const Set<String> _abbreviations = {'mr', 'mrs', 'ms', 'dr', 'st', 'e.g', 'i.e', 'etc', 'vs'};

/// Câu chứa ký tự ở vị trí [offset] trong [paragraph], đã bỏ khoảng trắng đầu cuối.
/// Dùng làm câu ví dụ (`example_en`) cho thẻ thêm từ bài đọc.
String sentenceAround(String paragraph, int offset) {
  if (paragraph.isEmpty) {
    return '';
  }
  final int at = offset.clamp(0, paragraph.length - 1);

  bool endsSentence(int i) {
    final String c = paragraph[i];
    if (c != '.' && c != '!' && c != '?') {
      return false;
    }
    if (c == '.') {
      // "Mr. Nam" không phải hết câu.
      final RegExpMatch? before = RegExp(r'([\p{L}.]+)$', unicode: true).firstMatch(paragraph.substring(0, i));
      if (before != null && _abbreviations.contains(before.group(1)!.toLowerCase())) {
        return false;
      }
    }
    return true;
  }

  // Lùi về đầu câu: ngay sau dấu kết câu (và dấu ngoặc kép đóng nếu có) gần nhất trước [at].
  int start = 0;
  for (int i = at - 1; i >= 0; i--) {
    if (endsSentence(i)) {
      start = i + 1;
      while (start < paragraph.length && '"”’\''.contains(paragraph[start])) {
        start++;
      }
      break;
    }
  }

  // Tiến tới cuối câu: dấu kết câu đầu tiên từ [at], lấy luôn dấu ngoặc kép đóng theo sau.
  int end = paragraph.length;
  for (int i = at; i < paragraph.length; i++) {
    if (endsSentence(i)) {
      end = i + 1;
      while (end < paragraph.length && '"”’\''.contains(paragraph[end])) {
        end++;
      }
      break;
    }
  }

  String sentence = paragraph.substring(start, end).trim();
  // Lời thoại dài nhiều câu: câu lấy ra có thể chỉ còn một dấu ngoặc kép (mở hoặc đóng). Bỏ dấu lẻ đó.
  final int quoteCount = RegExp('["“”]').allMatches(sentence).length;
  if (quoteCount.isOdd) {
    if (sentence.startsWith(RegExp('["“]'))) {
      sentence = sentence.substring(1).trim();
    } else if (sentence.endsWith('"') || sentence.endsWith('”')) {
      sentence = sentence.substring(0, sentence.length - 1).trim();
    }
  }
  return sentence;
}

/// Số từ (chạm được) trong bài, hiện ở danh sách bài đọc.
int countWords(String content) => _wordPattern.allMatches(content).length;
