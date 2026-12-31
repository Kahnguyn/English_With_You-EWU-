import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase/supabase_setup.dart';
import '../../../core/utils/server_error.dart';

/// Một bộ từ chung (owner_id null) kèm số từ.
class AdminDeck {
  const AdminDeck({
    required this.id,
    required this.title,
    this.description,
    this.level,
    this.sortOrder = 0,
    this.wordCount = 0,
  });

  factory AdminDeck.fromJson(Map<String, dynamic> json) => AdminDeck(
        id: json['id'] as String,
        title: json['title'] as String,
        description: json['description'] as String?,
        level: json['level'] as String?,
        sortOrder: json['sort_order'] as int? ?? 0,
        wordCount: _count(json['words']),
      );

  final String id;
  final String title;
  final String? description;
  final String? level;
  final int sortOrder;
  final int wordCount;
}

/// Một từ trong bộ từ chung, đủ các cột admin sửa được.
class AdminWord {
  const AdminWord({
    required this.id,
    required this.deckId,
    required this.term,
    this.partOfSpeech,
    this.phonetic,
    this.meaningVi,
    this.definitionEn,
    this.exampleEn,
  });

  factory AdminWord.fromJson(Map<String, dynamic> json) => AdminWord(
        id: json['id'] as String,
        deckId: json['deck_id'] as String,
        term: json['term'] as String,
        partOfSpeech: json['part_of_speech'] as String?,
        phonetic: json['phonetic'] as String?,
        meaningVi: json['meaning_vi'] as String?,
        definitionEn: json['definition_en'] as String?,
        exampleEn: json['example_en'] as String?,
      );

  final String id;
  final String deckId;
  final String term;
  final String? partOfSpeech;
  final String? phonetic;
  final String? meaningVi;
  final String? definitionEn;
  final String? exampleEn;
}

/// Một bài ngữ pháp kèm số câu hỏi.
class AdminLesson {
  const AdminLesson({
    required this.id,
    required this.title,
    required this.content,
    this.level,
    this.summary,
    this.sortOrder = 0,
    this.exerciseCount = 0,
  });

  factory AdminLesson.fromJson(Map<String, dynamic> json) => AdminLesson(
        id: json['id'] as String,
        title: json['title'] as String,
        content: json['content'] as String,
        level: json['level'] as String?,
        summary: json['summary'] as String?,
        sortOrder: json['sort_order'] as int? ?? 0,
        exerciseCount: _count(json['grammar_exercises']),
      );

  final String id;
  final String title;
  final String content;
  final String? level;
  final String? summary;
  final int sortOrder;
  final int exerciseCount;
}

/// Một câu hỏi ngữ pháp.
class AdminExercise {
  const AdminExercise({
    required this.id,
    required this.lessonId,
    required this.type,
    required this.prompt,
    required this.payload,
    this.sortOrder = 0,
  });

  factory AdminExercise.fromJson(Map<String, dynamic> json) => AdminExercise(
        id: json['id'] as String,
        lessonId: json['lesson_id'] as String,
        type: json['type'] as String,
        prompt: json['prompt'] as String,
        payload: json['payload'] as Map<String, dynamic>,
        sortOrder: json['sort_order'] as int? ?? 0,
      );

  final String id;
  final String lessonId;
  final String type;
  final String prompt;
  final Map<String, dynamic> payload;
  final int sortOrder;
}

/// Một bài đọc (Phase 8.2), đủ các cột admin sửa được.
class AdminReading {
  const AdminReading({
    required this.id,
    required this.title,
    required this.content,
    required this.source,
    this.level,
    this.sortOrder = 0,
  });

  factory AdminReading.fromJson(Map<String, dynamic> json) => AdminReading(
        id: json['id'] as String,
        title: json['title'] as String,
        content: json['content'] as String,
        source: json['source'] as String,
        level: json['level'] as String?,
        sortOrder: json['sort_order'] as int? ?? 0,
      );

  final String id;
  final String title;

  /// Văn bản thường, các đoạn cách nhau bằng một dòng trống (cùng dạng màn đọc bài tách từ).
  final String content;
  final String source;
  final String? level;
  final int sortOrder;
}

/// `words(count)` trả về [{count: 20}]; bảng con rỗng có thể là danh sách rỗng.
int _count(Object? rows) {
  if (rows is List && rows.isNotEmpty) return (rows.first as Map<String, dynamic>)['count'] as int? ?? 0;
  return 0;
}

/// Lỗi hiển thị cho các màn quản trị. 42501 = RLS từ chối (tài khoản không phải admin).
String adminErrorMessage(Object error) {
  if (error is PostgrestException) {
    if (error.code == '42501') return 'Tài khoản này không có quyền sửa nội dung.';
    // .single() không thấy dòng nào: mục đã bị xóa ở máy khác, hoặc RLS lọc mất vì không có quyền.
    if (error.code == 'PGRST116') return 'Không tìm thấy mục này hoặc bạn không có quyền sửa.';
    return 'Máy chủ báo lỗi, thử lại sau.';
  }
  if (isServerError(error)) return 'Máy chủ báo lỗi, thử lại sau.';
  return 'Không kết nối được. Kiểm tra mạng rồi thử lại.';
}

/// Chỗ duy nhất màn quản trị đọc/ghi Supabase. Chỉ đụng tới nội dung chung (owner_id null);
/// quyền thật nằm ở RLS: tài khoản không phải admin gọi các hàm ghi ở đây sẽ bị máy chủ từ chối.
class AdminRepository {
  AdminRepository(this._client);

  final SupabaseClient _client;

  static const _wordColumns = 'id, deck_id, term, part_of_speech, phonetic, meaning_vi, definition_en, example_en';

  Future<List<AdminDeck>> fetchDecks() async {
    final rows = await _client
        .from('decks')
        .select('id, title, description, level, sort_order, words(count)')
        .isFilter('owner_id', null)
        .order('sort_order', ascending: true);
    return rows.map(AdminDeck.fromJson).toList();
  }

  /// [id] null = thêm mới.
  Future<void> saveDeck(String? id, Map<String, Object?> fields) async {
    if (id == null) {
      await _client.from('decks').insert({...fields, 'owner_id': null});
    } else {
      await _client.from('decks').update(fields).eq('id', id).isFilter('owner_id', null).select('id').single();
    }
  }

  /// Xóa luôn các từ trong bộ và tiến độ của người học với các từ đó (on delete cascade).
  Future<void> deleteDeck(String id) async {
    await _client.from('decks').delete().eq('id', id).isFilter('owner_id', null).select('id').single();
  }

  Future<List<AdminWord>> fetchWords(String deckId) async {
    final rows = await _client
        .from('words')
        .select(_wordColumns)
        .eq('deck_id', deckId)
        .isFilter('owner_id', null)
        .order('term', ascending: true);
    return rows.map(AdminWord.fromJson).toList();
  }

  /// [id] null = thêm mới vào bộ [deckId].
  Future<void> saveWord(String? id, String deckId, Map<String, Object?> fields) async {
    if (id == null) {
      await _client.from('words').insert({...fields, 'deck_id': deckId, 'owner_id': null, 'source': 'EWU admin'});
    } else {
      await _client.from('words').update(fields).eq('id', id).isFilter('owner_id', null).select('id').single();
    }
  }

  /// Xóa luôn thẻ ôn và lịch sử ôn của người học với từ này (on delete cascade).
  Future<void> deleteWord(String id) async {
    await _client.from('words').delete().eq('id', id).isFilter('owner_id', null).select('id').single();
  }

  Future<List<AdminLesson>> fetchLessons() async {
    final rows = await _client
        .from('grammar_lessons')
        .select('id, title, level, summary, content, sort_order, grammar_exercises(count)')
        .order('sort_order', ascending: true);
    return rows.map(AdminLesson.fromJson).toList();
  }

  Future<void> saveLesson(String? id, Map<String, Object?> fields) async {
    if (id == null) {
      await _client.from('grammar_lessons').insert(fields);
    } else {
      await _client.from('grammar_lessons').update(fields).eq('id', id).select('id').single();
    }
  }

  /// Xóa luôn câu hỏi của bài và kết quả làm bài của người học (on delete cascade).
  Future<void> deleteLesson(String id) async {
    await _client.from('grammar_lessons').delete().eq('id', id).select('id').single();
  }

  Future<List<AdminExercise>> fetchExercises(String lessonId) async {
    final rows = await _client
        .from('grammar_exercises')
        .select('id, lesson_id, type, prompt, payload, sort_order')
        .eq('lesson_id', lessonId)
        .order('sort_order', ascending: true);
    return rows.map(AdminExercise.fromJson).toList();
  }

  Future<void> saveExercise(String? id, String lessonId, Map<String, Object?> fields) async {
    if (id == null) {
      await _client.from('grammar_exercises').insert({...fields, 'lesson_id': lessonId});
    } else {
      await _client.from('grammar_exercises').update(fields).eq('id', id).select('id').single();
    }
  }

  Future<void> deleteExercise(String id) async {
    await _client.from('grammar_exercises').delete().eq('id', id).select('id').single();
  }

  Future<List<AdminReading>> fetchReadings() async {
    final rows = await _client
        .from('reading_passages')
        .select('id, title, level, content, source, sort_order')
        .order('sort_order', ascending: true);
    return rows.map(AdminReading.fromJson).toList();
  }

  Future<void> saveReading(String? id, Map<String, Object?> fields) async {
    if (id == null) {
      await _client.from('reading_passages').insert(fields);
    } else {
      await _client.from('reading_passages').update(fields).eq('id', id).select('id').single();
    }
  }

  /// Thẻ người học đã thêm từ bài này là thẻ riêng của họ, không bị xóa theo.
  Future<void> deleteReading(String id) async {
    await _client.from('reading_passages').delete().eq('id', id).select('id').single();
  }
}

final adminRepositoryProvider =
    Provider<AdminRepository>((ref) => AdminRepository(ref.watch(supabaseClientProvider)));
