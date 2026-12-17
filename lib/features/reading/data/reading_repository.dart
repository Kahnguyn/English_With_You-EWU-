import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase/supabase_setup.dart';

/// Một dòng của `public.reading_passages`.
class ReadingPassage {
  const ReadingPassage({
    required this.id,
    required this.title,
    required this.content,
    required this.source,
    this.level,
  });

  factory ReadingPassage.fromJson(Map<String, dynamic> json) => ReadingPassage(
        id: json['id'] as String,
        title: json['title'] as String,
        level: json['level'] as String?,
        content: json['content'] as String,
        source: json['source'] as String,
      );

  final String id;
  final String title;
  final String? level;

  /// Văn bản thường, các đoạn cách nhau bằng một dòng trống.
  final String content;
  final String source;
}

const _columns = 'id, title, level, content, source';

class ReadingRepository {
  ReadingRepository(this._client);

  final SupabaseClient _client;

  /// Mọi bài đọc, theo thứ tự sắp sẵn (dễ trước, khó sau).
  Future<List<ReadingPassage>> fetchPassages() async {
    final rows = await _client.from('reading_passages').select(_columns).order('sort_order', ascending: true);
    return rows.map(ReadingPassage.fromJson).toList();
  }

  /// Một bài; `null` nếu không có (đã bị xóa).
  Future<ReadingPassage?> fetchPassage(String id) async {
    final row = await _client.from('reading_passages').select(_columns).eq('id', id).maybeSingle();
    return row == null ? null : ReadingPassage.fromJson(row);
  }
}

final readingRepositoryProvider =
    Provider<ReadingRepository>((ref) => ReadingRepository(ref.watch(supabaseClientProvider)));
