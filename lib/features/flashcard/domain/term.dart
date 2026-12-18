/// Chuẩn hóa một từ trước khi lưu vào flashcard và trước khi kiểm tra trùng.
/// Đặt ở flashcard vì mọi nơi thêm thẻ (bài đọc 8.2, tra từ điển 8.3) phải dùng chung đúng một quy tắc.
library;

final RegExp _hasLetter = RegExp(r'\p{L}', unicode: true);
final RegExp _edgeNonWord = RegExp(r"^[^\p{L}\p{N}]+|[^\p{L}\p{N}]+$", unicode: true);

/// Từ rút gọn có đuôi 's nhưng KHÔNG phải sở hữu cách: giữ nguyên, không cắt 's.
const Set<String> _keepApostropheS = {
  "it's", "he's", "she's", "that's", "what's", "there's", "here's", "who's", "where's", "let's", "how's",
};

/// Đổi từ người dùng chạm (hoặc gõ) thành dạng lưu vào flashcard, hoặc `null` nếu không phải từ để học.
///
/// Quy tắc (chốt ở Phase 8.2, đổi về sau thì kiểm tra trùng sẽ lệch với thẻ đã lưu):
/// - nháy cong → nháy thẳng, chữ thường;
/// - bỏ dấu câu ở đầu và cuối, giữ dấu nháy và gạch nối ở giữa (don't, well-known);
/// - bỏ đuôi sở hữu 's (John's → john), trừ các từ rút gọn như it's, let's;
/// - không đưa về dạng gốc (running giữ nguyên running);
/// - không còn chữ cái nào (2026, "...") → null.
String? normalizeTerm(String raw) {
  String term = raw.replaceAll(RegExp('[’‘]'), "'").toLowerCase().trim();
  term = term.replaceAll(_edgeNonWord, '');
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
