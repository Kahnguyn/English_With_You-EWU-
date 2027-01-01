import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase/supabase_setup.dart';
import '../../../core/utils/server_error.dart';
import '../../gamification/domain/gamification.dart';

/// Dạng câu hỏi app biết hiển thị. Thêm dạng mới: thêm vào đây và vào màn làm bài, không cần đổi bảng.
const supportedExerciseTypes = {'fill_blank', 'reorder', 'multiple_choice'};

/// Thời gian tối đa tính cho một câu (máy chủ cũng cắt ở 120 s), để câu bỏ treo không thành giờ học.
const maxExerciseDurationMs = 120000;

/// Một bài ngữ pháp kèm tiến độ của người dùng.
class GrammarLesson {
  const GrammarLesson({
    required this.id,
    required this.title,
    this.level,
    this.summary,
    required this.content,
    required this.exerciseCount,
    this.doneCount = 0,
    this.correctCount = 0,
  });

  final String id;
  final String title;
  final String? level;
  final String? summary;

  /// Lý thuyết ngắn, markdown đơn giản (## tiêu đề, - gạch đầu dòng, *nghiêng*).
  final String content;
  final int exerciseCount;

  /// Số câu đã trả lời ít nhất một lần.
  final int doneCount;

  /// Số câu đã từng trả lời đúng.
  final int correctCount;

  /// "Làm xong" = đã trả lời hết các câu của bài (đúng hay sai đều tính).
  bool get completed => exerciseCount > 0 && doneCount >= exerciseCount;
}

/// Bài ngữ pháp gợi ý: bài đầu tiên (theo thứ tự) chưa làm xong; null khi đã làm hết.
/// Chỗ duy nhất định nghĩa "bài ngữ pháp hôm nay".
GrammarLesson? nextLesson(List<GrammarLesson> lessons) {
  for (final lesson in lessons) {
    if (lesson.exerciseCount > 0 && !lesson.completed) return lesson;
  }
  return null;
}

/// Một câu hỏi. Giao diện đọc [type] và [payload], nên dạng bài mới không cần đổi bảng.
class GrammarExercise {
  const GrammarExercise({required this.id, required this.type, required this.prompt, required this.payload});

  factory GrammarExercise.fromJson(Map<String, dynamic> json) => GrammarExercise(
        id: json['id'] as String,
        type: json['type'] as String,
        prompt: json['prompt'] as String,
        payload: json['payload'] as Map<String, dynamic>,
      );

  final String id;
  final String type;
  final String prompt;
  final Map<String, dynamic> payload;

  List<String> _list(String key) => [for (final x in (payload[key] as List? ?? const [])) x.toString()];

  /// Các đáp án chấp nhận; đáp án đầu tiên là đáp án hiện cho người học.
  List<String> get accepted => _list('accepted');

  /// Mảnh từ của câu sắp xếp.
  List<String> get tokens => _list('tokens');

  /// Phương án của câu trắc nghiệm.
  List<String> get options => _list('options');

  String get explanation => payload['explanation'] as String? ?? '';
}

/// Lỗi hiển thị cho các màn ngữ pháp.
String grammarErrorMessage(Object error) =>
    isServerError(error) ? 'Máy chủ báo lỗi, thử lại sau.' : 'Không kết nối được. Kiểm tra mạng rồi thử lại.';

/// Chỗ duy nhất phần ngữ pháp đọc/ghi Supabase.
class GrammarRepository {
  GrammarRepository(this._client);

  final SupabaseClient _client;

  Future<List<GrammarLesson>> fetchLessons(String userId) async {
    final (lessons, attempts) = await (
      _client
          .from('grammar_lessons')
          .select('id, title, level, summary, content, grammar_exercises(id, type)')
          .order('sort_order', ascending: true),
      // shortcut: tải mọi lần làm bài của người dùng (vài chục dòng mỗi bài); quá vài nghìn dòng thì đếm bằng view SQL.
      _client.from('exercise_attempts').select('exercise_id, is_correct').eq('user_id', userId),
    ).wait;

    final done = <String>{};
    final correct = <String>{};
    for (final a in attempts) {
      done.add(a['exercise_id'] as String);
      if (a['is_correct'] == true) correct.add(a['exercise_id'] as String);
    }

    GrammarLesson toLesson(Map<String, dynamic> l) {
      final ids = [
        for (final e in l['grammar_exercises'] as List)
          if (supportedExerciseTypes.contains(e['type'])) e['id'] as String,
      ];
      return GrammarLesson(
        id: l['id'] as String,
        title: l['title'] as String,
        level: l['level'] as String?,
        summary: l['summary'] as String?,
        content: l['content'] as String,
        exerciseCount: ids.length,
        doneCount: ids.where(done.contains).length,
        correctCount: ids.where(correct.contains).length,
      );
    }

    return lessons.map(toLesson).toList();
  }

  /// Câu hỏi của một bài theo thứ tự; bỏ qua dạng app chưa biết hiển thị.
  Future<List<GrammarExercise>> fetchExercises(String lessonId) async {
    final rows = await _client
        .from('grammar_exercises')
        .select('id, type, prompt, payload')
        .eq('lesson_id', lessonId)
        .order('sort_order', ascending: true);
    return [
      for (final r in rows)
        if (supportedExerciseTypes.contains(r['type'])) GrammarExercise.fromJson(r),
    ];
  }

  /// Lưu một câu đã trả lời (lần làm bài + thống kê ngày + XP) trong một transaction trên máy chủ.
  Future<void> recordAttempt({
    required String exerciseId,
    required String answer,
    required bool isCorrect,
    required int durationMs,
  }) =>
      _client.rpc<void>('record_exercise_attempt', params: {
        'p_exercise_id': exerciseId,
        'p_answer': answer,
        'p_is_correct': isCorrect,
        'p_duration_ms': durationMs,
        'p_xp': xpForExercise(isCorrect: isCorrect),
      });

  /// Hỏi máy chủ: lần làm bài vừa rồi đã được ghi chưa? Dùng trước khi gửi lại, để không ghi thành hai lần.
  ///
  /// So [answer] và [durationMs] (thời gian làm, tính bằng mili giây) với lần làm MỚI NHẤT của câu này.
  /// Hai lần làm khác nhau gần như không thể trùng cả đáp án lẫn từng mili giây.
  /// RLS chỉ cho đọc các dòng của chính người dùng nên không cần lọc theo người dùng.
  Future<bool> wasAttemptSaved({
    required String exerciseId,
    required String answer,
    required int durationMs,
  }) async {
    final List<Map<String, dynamic>> rows = await _client
        .from('exercise_attempts')
        .select('answer, duration_ms')
        .eq('exercise_id', exerciseId)
        .order('id', ascending: false)
        .limit(1);
    if (rows.isEmpty) {
      return false;
    }
    final Map<String, dynamic> latest = rows.first;
    final String savedAnswer = latest['answer'] as String;
    // startsWith chứ không phải ==, vì máy chủ chỉ giữ 500 ký tự đầu của đáp án.
    return latest['duration_ms'] == durationMs && answer.startsWith(savedAnswer);
  }
}

final grammarRepositoryProvider =
    Provider<GrammarRepository>((ref) => GrammarRepository(ref.watch(supabaseClientProvider)));
