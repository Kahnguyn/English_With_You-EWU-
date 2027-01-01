/// Chuẩn hóa một từ trước khi lưu vào flashcard và trước khi kiểm tra trùng.
/// Đặt ở flashcard vì mọi nơi thêm thẻ (bài đọc 8.2, tra từ điển 8.3) phải dùng chung đúng một quy tắc.
library;

final RegExp _hasLetter = RegExp(r'\p{L}', unicode: true);
// Giữ "(" ")" và đuôi "+" "#" vì có thể thuộc về từ: "run (v)", "C++", "C#".
final RegExp _edgeNonWord = RegExp(r"^[^\p{L}\p{N}(]+|[^\p{L}\p{N})+#]+$", unicode: true);

final RegExp _wrappedInBrackets = RegExp(r'^\(+([^()]*)\)+$');

/// Từ rút gọn có đuôi 's nhưng KHÔNG phải sở hữu cách: giữ nguyên, không cắt 's.
const Set<String> _keepApostropheS = {
  "it's", "he's", "she's", "that's", "what's", "there's", "here's", "who's", "where's", "let's", "how's",
};

/// Đổi từ người dùng chạm (hoặc gõ) thành dạng lưu vào flashcard, hoặc `null` nếu không phải từ để học.
///
/// Quy tắc (chốt ở Phase 8.2, đổi về sau thì kiểm tra trùng sẽ lệch với thẻ đã lưu):
/// - nháy cong → nháy thẳng, chữ thường;
/// - bỏ dấu câu ở đầu và cuối, giữ dấu nháy và gạch nối ở giữa (don't, well-known);
/// - giữ ngoặc đủ cặp (run (v)) và đuôi + # (c++, c#); bỏ ngoặc bao cả từ hoặc bị lẻ;
/// - bỏ đuôi sở hữu 's (John's → john), trừ các từ rút gọn như it's, let's;
/// - không đưa về dạng gốc (running giữ nguyên running);
/// - không còn chữ cái nào (2026, "...") → null.
String? normalizeTerm(String raw) {
  String term = raw.replaceAll(RegExp('[’‘]'), "'").toLowerCase().trim();
  term = _trimEdges(term);
  if (term.endsWith("'s") && !_keepApostropheS.contains(term)) {
    term = term.substring(0, term.length - 2);
  }
  // Gõ tay vào ô (sau này 8.3) có thể có nhiều dấu cách: gộp lại thành một.
  term = term.replaceAll(RegExp(r'\s+'), ' ');
  if (!_hasLetter.hasMatch(term)) {
    return null;
  }
  return term;
}

/// Cắt dấu ở hai đầu. Lặp lại vì bỏ một ngoặc có thể để lộ thêm dấu câu bên trong.
String _trimEdges(String term) {
  String before;
  do {
    before = term;
    term = term.replaceAll(_edgeNonWord, '');
    final int extraOpen = '('.allMatches(term).length - ')'.allMatches(term).length;
    if (term.startsWith('(') && extraOpen > 0) {
      term = term.substring(1);
    } else if (term.endsWith(')') && extraOpen < 0) {
      term = term.substring(0, term.length - 1);
    } else {
      term = term.replaceFirstMapped(_wrappedInBrackets, (m) => m[1]!);
    }
  } while (term != before);
  return term;
}
