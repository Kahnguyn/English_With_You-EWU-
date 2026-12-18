import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/dictionary_repository.dart';

/// Tra một từ trên Free Dictionary API.
/// autoDispose: đóng WordSheet thì giải phóng, mở lại từ lỗi sẽ thử gọi lại.
final dictionaryLookupProvider =
    FutureProvider.autoDispose.family<DictionaryLookupResult, String>((ref, term) {
  return ref.read(dictionaryRepositoryProvider).lookup(term);
});
