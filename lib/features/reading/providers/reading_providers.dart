import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/reading_repository.dart';

/// Danh sách bài đọc.
final readingPassagesProvider = FutureProvider<List<ReadingPassage>>((ref) {
  return ref.read(readingRepositoryProvider).fetchPassages();
});

/// Một bài đọc theo id; `null` = không tìm thấy.
final readingPassageProvider = FutureProvider.autoDispose.family<ReadingPassage?, String>((ref, id) {
  return ref.read(readingRepositoryProvider).fetchPassage(id);
});
