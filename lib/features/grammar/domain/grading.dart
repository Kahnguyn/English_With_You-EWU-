// Chấm đáp án ngữ pháp: hàm thuần, không phụ thuộc Flutter hay Supabase.

/// Đưa câu trả lời về một dạng chuẩn để so sánh:
/// bỏ khoảng trắng thừa, chữ thường, dấu nháy cong → thẳng, bỏ dấu câu cuối (. ! ?).
String normalizeAnswer(String answer) => answer
    .replaceAll(RegExp('[‘’‛′`]'), "'")
    .replaceAll(RegExp('[“”„″]'), '"')
    .toLowerCase()
    .trim()
    .replaceAll(RegExp(r'[.!?\s]+$'), '')
    .replaceAll(RegExp(r'\s+'), ' ');

/// Đúng khi [answer] trùng (sau chuẩn hóa) với một trong các đáp án chấp nhận.
bool isAnswerCorrect(String answer, List<String> accepted) {
  final a = normalizeAnswer(answer);
  return a.isNotEmpty && accepted.any((x) => normalizeAnswer(x) == a);
}
