/// Model và hàm parse thuần cho Free Dictionary API (`https://api.dictionaryapi.dev/api/v2/entries/en/<word>`).
/// Không gọi mạng, không dùng Flutter: unit test trong test/features/dictionary_parse_test.dart.
library;

/// Số nghĩa tiếng Anh tối đa hiển thị gọn trong WordSheet.
const int maxDictionaryMeanings = 3;

/// Một nghĩa tiếng Anh trả về từ từ điển.
class DictionaryMeaning {
  const DictionaryMeaning({
    required this.partOfSpeech,
    required this.definition,
    this.example,
  });

  final String partOfSpeech;
  final String definition;
  final String? example;
}

/// Kết quả tra từ điển đã chuẩn hóa để hiển thị và lưu vào bảng `words`.
class DictionaryEntry {
  const DictionaryEntry({
    required this.word,
    required this.meanings,
    this.phonetic,
    this.audioUrl,
  });

  final String word;
  final String? phonetic;
  final String? audioUrl;
  final List<DictionaryMeaning> meanings;

  /// Loại từ của nghĩa đầu tiên (lưu vào `words.part_of_speech`).
  String? get firstPartOfSpeech => meanings.isEmpty ? null : meanings.first.partOfSpeech;

  /// Định nghĩa tiếng Anh đầu tiên (lưu vào `words.definition_en`).
  String? get firstDefinition => meanings.isEmpty ? null : meanings.first.definition;

  /// Câu ví dụ đầu tiên có sẵn trong các nghĩa (dùng làm `words.example_en` nếu không có câu từ bài đọc).
  String? get firstExample {
    for (final DictionaryMeaning meaning in meanings) {
      if (meaning.example != null && meaning.example!.isNotEmpty) {
        return meaning.example;
      }
    }
    return null;
  }
}

/// Đường dẫn mở trang tra từ bên ngoài (Cambridge Dictionary) khi API không có từ hoặc lỗi mạng.
Uri cambridgeDictionaryUri(String term) {
  final String slug = term.trim().toLowerCase().replaceAll(RegExp(r'\s+'), '-');
  return Uri.parse('https://dictionary.cambridge.org/dictionary/english/${Uri.encodeComponent(slug)}');
}

/// Parse JSON trả về từ Free Dictionary API thành [DictionaryEntry], hoặc `null` nếu thiếu dữ liệu / sai dạng.
DictionaryEntry? parseDictionaryResponse(dynamic json) {
  if (json is! List || json.isEmpty) {
    return null;
  }

  String? word;
  String? phonetic;
  String? audioUrl;
  final List<DictionaryMeaning> meanings = [];

  for (final dynamic item in json) {
    if (item is! Map) {
      continue;
    }

    word ??= _nonEmpty(item['word']);
    phonetic ??= _nonEmpty(item['phonetic']);

    final dynamic rawPhonetics = item['phonetics'];
    if (rawPhonetics is List) {
      for (final dynamic p in rawPhonetics) {
        if (p is! Map) {
          continue;
        }
        phonetic ??= _nonEmpty(p['text']);
        final String? candidateAudio = _normalizeAudioUrl(_nonEmpty(p['audio']));
        if (candidateAudio != null) {
          // Ưu tiên giọng Mỹ (-us.mp3) nếu có; ngược lại giữ URL hợp lệ đầu tiên.
          if (audioUrl == null ||
              (!audioUrl.toLowerCase().contains('-us') && candidateAudio.toLowerCase().contains('-us'))) {
            audioUrl = candidateAudio;
          }
        }
      }
    }

    final dynamic rawMeanings = item['meanings'];
    if (rawMeanings is List) {
      for (final dynamic m in rawMeanings) {
        if (meanings.length >= maxDictionaryMeanings) {
          break;
        }
        if (m is! Map) {
          continue;
        }
        final String partOfSpeech = _nonEmpty(m['partOfSpeech']) ?? '';
        final dynamic rawDefs = m['definitions'];
        if (rawDefs is! List) {
          continue;
        }
        for (final dynamic d in rawDefs) {
          if (meanings.length >= maxDictionaryMeanings) {
            break;
          }
          if (d is! Map) {
            continue;
          }
          final String? definition = _nonEmpty(d['definition']);
          if (definition == null) {
            continue;
          }
          meanings.add(
            DictionaryMeaning(
              partOfSpeech: partOfSpeech,
              definition: definition,
              example: _nonEmpty(d['example']),
            ),
          );
        }
      }
    }
  }

  if (word == null || meanings.isEmpty) {
    return null;
  }

  return DictionaryEntry(
    word: word,
    phonetic: phonetic,
    audioUrl: audioUrl,
    meanings: meanings,
  );
}

String? _nonEmpty(dynamic value) {
  if (value is! String) {
    return null;
  }
  final String trimmed = value.trim();
  return trimmed.isEmpty ? null : trimmed;
}

String? _normalizeAudioUrl(String? raw) {
  if (raw == null) {
    return null;
  }
  if (raw.startsWith('//')) {
    return 'https:$raw';
  }
  if (raw.startsWith('http://') || raw.startsWith('https://')) {
    return raw;
  }
  return null;
}
