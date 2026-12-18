// Logic thuần của màn quản trị: kiểm tra dữ liệu form và dựng `payload` cho câu hỏi ngữ pháp.
// Không phụ thuộc Flutter hay Supabase nên test được bằng unit test.
// Quyền thật nằm ở RLS và is_admin(); các hàm này chỉ giúp admin nhập đúng dạng.

import 'dart:math';

import '../../grammar/domain/grading.dart';

/// Các dạng câu hỏi admin tạo được, đúng với `check` của bảng grammar_exercises.
const exerciseTypeLabels = {
  'fill_blank': 'Điền từ',
  'reorder': 'Sắp xếp câu',
  'multiple_choice': 'Trắc nghiệm',
};

/// Lỗi của ô bắt buộc, null khi hợp lệ.
String? requiredField(String? value, String label) =>
    (value == null || value.trim().isEmpty) ? 'Nhập $label' : null;

/// Chuỗi trống → null, để cột tùy chọn lưu NULL chứ không lưu ''.
String? emptyToNull(String? value) {
  final v = value?.trim();
  return (v == null || v.isEmpty) ? null : v;
}

/// Tách mỗi dòng thành một mục, bỏ dòng trống. Dùng cho ô "đáp án chấp nhận" và "phương án".
List<String> splitLines(String text) =>
    [for (final line in text.split('\n')) if (line.trim().isNotEmpty) line.trim()];

/// Từ có khớp ô tìm kiếm không: không phân biệt hoa thường, tìm trong từ và nghĩa.
bool matchesSearch(String query, Iterable<String?> fields) {
  final q = query.trim().toLowerCase();
  if (q.isEmpty) return true;
  return fields.any((f) => f != null && f.toLowerCase().contains(q));
}

/// Nội dung một câu hỏi khi admin đang soạn. [toPayload] cho ra đúng dạng mà màn làm bài đọc.
class ExerciseDraft {
  const ExerciseDraft({
    required this.type,
    required this.prompt,
    this.accepted = const [],
    this.options = const [],
    this.tokens = const [],
    this.explanation = '',
  });

  /// Đọc ngược từ một câu đã lưu để sửa.
  factory ExerciseDraft.fromPayload(String type, String prompt, Map<String, dynamic> payload) {
    List<String> list(String key) => [for (final x in (payload[key] as List? ?? const [])) x.toString()];
    return ExerciseDraft(
      type: type,
      prompt: prompt,
      accepted: list('accepted'),
      options: list('options'),
      tokens: list('tokens'),
      explanation: payload['explanation'] as String? ?? '',
    );
  }

  final String type;
  final String prompt;

  /// Đáp án chấp nhận; cái đầu tiên là đáp án hiện cho người học khi trả lời sai.
  final List<String> accepted;

  /// Phương án của câu trắc nghiệm.
  final List<String> options;

  /// Mảnh từ (đã trộn) của câu sắp xếp.
  final List<String> tokens;
  final String explanation;

  /// Lỗi đầu tiên tìm thấy, null khi lưu được.
  String? validate() {
    if (!exerciseTypeLabels.containsKey(type)) return 'Dạng câu hỏi không hợp lệ';
    if (prompt.trim().isEmpty) return 'Nhập đề bài';
    if (accepted.isEmpty) return 'Cần ít nhất một đáp án đúng';
    switch (type) {
      case 'fill_blank':
        if (!prompt.contains('___')) return 'Đề bài điền từ phải có chỗ trống ___';
      case 'multiple_choice':
        if (options.length < 2) return 'Cần ít nhất 2 phương án';
        if (options.toSet().length != options.length) return 'Các phương án bị trùng nhau';
        if (accepted.length != 1) return 'Chọn đúng một phương án đúng';
        if (!options.contains(accepted.first)) return 'Đáp án đúng phải là một trong các phương án';
      case 'reorder':
        if (tokens.length < 2) return 'Câu sắp xếp cần ít nhất 2 từ';
        final expected = _wordBag(tokens);
        for (final sentence in accepted) {
          if (!_sameBag(_wordBag(sentence.split(' ')), expected)) {
            return 'Đáp án "$sentence" phải dùng đúng các mảnh từ của câu';
          }
        }
    }
    return null;
  }

  /// Payload lưu vào cột `grammar_exercises.payload`. Chỉ gọi khi [validate] trả về null.
  Map<String, dynamic> toPayload() => {
        if (type == 'multiple_choice') 'options': options,
        if (type == 'reorder') 'tokens': tokens,
        'accepted': accepted,
        'explanation': explanation.trim(),
      };
}

/// Đếm từng mảnh từ theo cách chấm bài (chữ thường, bỏ dấu câu cuối) để so hai câu có cùng mảnh không.
Map<String, int> _wordBag(Iterable<String> words) {
  final bag = <String, int>{};
  for (final w in words) {
    final key = normalizeAnswer(w);
    if (key.isEmpty) continue;
    bag[key] = (bag[key] ?? 0) + 1;
  }
  return bag;
}

bool _sameBag(Map<String, int> a, Map<String, int> b) =>
    a.length == b.length && a.entries.every((e) => b[e.key] == e.value);

/// Tách câu đúng thành mảnh từ rồi trộn, sao cho thứ tự khác câu gốc (câu 1 từ thì giữ nguyên).
List<String> scrambleSentence(String sentence, [Random? random]) {
  final words = [for (final w in sentence.trim().split(RegExp(r'\s+'))) if (w.isNotEmpty) w];
  if (words.length < 2 || words.toSet().length < 2) return words;
  final rng = random ?? Random();
  final shuffled = List.of(words);
  do {
    shuffled.shuffle(rng);
  } while (_listEquals(shuffled, words));
  return shuffled;
}

bool _listEquals(List<String> a, List<String> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}
