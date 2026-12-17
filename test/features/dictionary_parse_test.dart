import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nhom4_ewu/features/dictionary/domain/dictionary_entry.dart';

dynamic _loadFixture(String name) => jsonDecode(File('test/fixtures/$name').readAsStringSync());

void main() {
  group('parseDictionaryResponse', () {
    test('parse JSON mẫu đầy đủ: ưu tiên audio -us, đủ phiên âm, nghĩa và ví dụ', () {
      final DictionaryEntry? entry = parseDictionaryResponse(_loadFixture('dictionary_habit.json'));

      expect(entry, isNotNull);
      expect(entry!.word, 'habit');
      expect(entry.phonetic, '/ˈhæb.ɪt/');
      expect(entry.audioUrl, 'https://api.dictionaryapi.dev/media/pronunciations/en/habit-us.mp3');
      expect(entry.meanings.length, 3);
      expect(entry.firstPartOfSpeech, 'noun');
      expect(entry.firstDefinition, 'An action performed on a regular basis.');
      expect(entry.firstExample, 'Reading before bed is a good habit.');
    });

    test('parse JSON thiếu trường: lấy phonetic từ mảng phonetics, chuẩn hóa //, cắt tối đa 3 nghĩa', () {
      final DictionaryEntry? entry = parseDictionaryResponse(_loadFixture('dictionary_partial.json'));

      expect(entry, isNotNull);
      expect(entry!.word, 'schedule');
      expect(entry.phonetic, '/ˈskedʒ.uːl/');
      expect(entry.audioUrl, 'https://api.dictionaryapi.dev/media/pronunciations/en/schedule-us.mp3');
      expect(entry.meanings.length, maxDictionaryMeanings);
      expect(entry.meanings.last.definition, 'To plan an activity or event for a certain time.');
      expect(entry.firstExample, 'Check the bus schedule before leaving.');
    });

    test('trả về null khi JSON rỗng, 404 object hoặc thiếu nghĩa', () {
      expect(parseDictionaryResponse(null), isNull);
      expect(parseDictionaryResponse(const <dynamic>[]), isNull);
      expect(parseDictionaryResponse(const {'title': 'No Definitions Found'}), isNull);
      expect(parseDictionaryResponse(const [{'word': 'empty', 'meanings': <dynamic>[]}]), isNull);
    });
  });

  test('cambridgeDictionaryUri tạo đúng URL cho từ đơn và cụm từ', () {
    expect(
      cambridgeDictionaryUri('Habit').toString(),
      'https://dictionary.cambridge.org/dictionary/english/habit',
    );
    expect(
      cambridgeDictionaryUri('check in').toString(),
      'https://dictionary.cambridge.org/dictionary/english/check-in',
    );
  });
}
