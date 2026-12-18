import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nhom4_ewu/core/tts/speaker.dart';
import 'package:nhom4_ewu/features/auth/providers/auth_providers.dart';
import 'package:nhom4_ewu/features/dictionary/data/dictionary_repository.dart';
import 'package:nhom4_ewu/features/dictionary/data/word_audio_player.dart';
import 'package:nhom4_ewu/features/dictionary/domain/dictionary_entry.dart';
import 'package:nhom4_ewu/features/dictionary/providers/dictionary_providers.dart';
import 'package:nhom4_ewu/features/flashcard/data/flashcard_repository.dart';
import 'package:nhom4_ewu/features/flashcard/presentation/word_sheet.dart';
import 'package:nhom4_ewu/features/flashcard/providers/flashcard_providers.dart';
import 'package:nhom4_ewu/features/vocabulary/presentation/vocabulary_screen.dart';

const DictionaryEntry _habitEntry = DictionaryEntry(
  word: 'habit',
  phonetic: '/ˈhæb.ɪt/',
  audioUrl: 'https://api.dictionaryapi.dev/media/pronunciations/en/habit-us.mp3',
  meanings: [
    DictionaryMeaning(
      partOfSpeech: 'noun',
      definition: 'An action performed on a regular basis.',
      example: 'Reading before bed is a good habit.',
    ),
    DictionaryMeaning(
      partOfSpeech: 'verb',
      definition: 'To clothe or dress.',
    ),
  ],
);

class _FakeAudioPlayer extends WordAudioPlayer {
  _FakeAudioPlayer({this.succeeds = true});

  final bool succeeds;
  String? lastUrl;

  @override
  Future<bool> playUrl(String url) async {
    lastUrl = url;
    return succeeds;
  }

  @override
  Future<void> dispose() async {}
}

class _FakeSpeaker extends Speaker {
  String? lastSpoken;

  @override
  Future<bool> speak(String text) async {
    lastSpoken = text;
    return true;
  }

  @override
  Future<void> stop() async {}
}

class _FakeFlashcardRepository implements FlashcardRepository {
  Map<String, String?>? addedFields;
  String? addedSource;

  @override
  Future<Set<String>> fetchKnownTerms(String userId) async => const {};

  @override
  Future<void> addWord(String userId, Map<String, String?> fields, {String source = 'user'}) async {
    addedFields = Map<String, String?>.from(fields);
    addedSource = source;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<void> _openSheet(
  WidgetTester tester, {
  required _FakeFlashcardRepository repo,
  required FutureOr<DictionaryLookupResult> Function(String term) lookup,
  String term = 'habit',
  String? example,
  String defaultSource = 'user',
  _FakeAudioPlayer? audioPlayer,
  _FakeSpeaker? speaker,
  void Function(Uri uri)? onLaunch,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        currentUserIdProvider.overrideWithValue('u1'),
        flashcardRepositoryProvider.overrideWithValue(repo),
        knownTermsProvider.overrideWith((ref) async => const {}),
        dictionaryLookupProvider.overrideWith((ref, t) => lookup(t)),
        wordAudioPlayerProvider.overrideWithValue(audioPlayer ?? _FakeAudioPlayer()),
        speakerProvider.overrideWithValue(speaker ?? _FakeSpeaker()),
        externalLookupLauncherProvider.overrideWithValue((Uri uri) async {
          onLaunch?.call(uri);
          return true;
        }),
      ],
      child: MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showWordSheet(
                context,
                term: term,
                example: example,
                defaultSource: defaultSource,
              ),
              child: const Text('Mở'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Mở'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('hiện phiên âm, nghĩa tiếng Anh, phát audio just_audio và lưu đủ cột vào flashcard', (tester) async {
    final repo = _FakeFlashcardRepository();
    final audio = _FakeAudioPlayer(succeeds: true);
    final speaker = _FakeSpeaker();

    await _openSheet(
      tester,
      repo: repo,
      lookup: (_) async => const DictionaryLookupResult.found(_habitEntry),
      audioPlayer: audio,
      speaker: speaker,
    );

    expect(find.text('/ˈhæb.ɪt/'), findsOneWidget);
    expect(find.textContaining('An action performed on a regular basis.', findRichText: true), findsOneWidget);
    expect(find.text('Reading before bed is a good habit.'), findsOneWidget);

    // Bấm loa: phát audio thật từ URL, không gọi TTS.
    await tester.tap(find.byIcon(Icons.volume_up));
    await tester.pumpAndSettle();
    expect(audio.lastUrl, _habitEntry.audioUrl);
    expect(speaker.lastSpoken, isNull);

    // Nhập nghĩa tiếng Việt và lưu.
    await tester.enterText(find.byType(TextFormField), 'thói quen');
    await tester.tap(find.text('Thêm vào flashcard'));
    await tester.pumpAndSettle();

    expect(repo.addedSource, freeDictionarySource);
    expect(repo.addedFields, {
      'term': 'habit',
      'meaning_vi': 'thói quen',
      'part_of_speech': 'noun',
      'phonetic': '/ˈhæb.ɪt/',
      'definition_en': 'An action performed on a regular basis.',
      'example_en': 'Reading before bed is a good habit.',
      'audio_url': _habitEntry.audioUrl,
    });
  });

  testWidgets('mở từ bài đọc thì ưu tiên câu ví dụ của bài đọc thay vì ví dụ từ API', (tester) async {
    final repo = _FakeFlashcardRepository();
    await _openSheet(
      tester,
      repo: repo,
      lookup: (_) async => const DictionaryLookupResult.found(_habitEntry),
      example: 'It is a good habit from the passage.',
      defaultSource: 'reading',
    );

    await tester.enterText(find.byType(TextFormField), 'thói quen');
    await tester.tap(find.text('Thêm vào flashcard'));
    await tester.pumpAndSettle();

    expect(repo.addedFields?['example_en'], 'It is a good habit from the passage.');
    expect(repo.addedSource, freeDictionarySource);
  });

  testWidgets('audio lỗi thì tự rơi về flutter_tts', (tester) async {
    final repo = _FakeFlashcardRepository();
    final audio = _FakeAudioPlayer(succeeds: false);
    final speaker = _FakeSpeaker();

    await _openSheet(
      tester,
      repo: repo,
      lookup: (_) async => const DictionaryLookupResult.found(_habitEntry),
      audioPlayer: audio,
      speaker: speaker,
    );

    await tester.tap(find.byIcon(Icons.volume_up));
    await tester.pumpAndSettle();

    expect(audio.lastUrl, _habitEntry.audioUrl);
    expect(speaker.lastSpoken, 'habit');
  });

  testWidgets('từ không tìm thấy (404): hiện thông báo, nút Tra trên Cambridge và vẫn cho thêm thẻ', (tester) async {
    final repo = _FakeFlashcardRepository();
    Uri? launchedUri;

    await _openSheet(
      tester,
      repo: repo,
      term: 'xyznotaword',
      lookup: (_) async => const DictionaryLookupResult.notFound(),
      defaultSource: 'user',
      onLaunch: (uri) => launchedUri = uri,
    );

    expect(find.text('Không tìm thấy trong từ điển.'), findsOneWidget);
    await tester.tap(find.text('Tra trên Cambridge'));
    await tester.pumpAndSettle();
    expect(launchedUri.toString(), 'https://dictionary.cambridge.org/dictionary/english/xyznotaword');

    // Vẫn tự nhập nghĩa tiếng Việt và lưu được với source = 'user'.
    await tester.enterText(find.byType(TextFormField), 'từ thử nghiệm');
    await tester.tap(find.text('Thêm vào flashcard'));
    await tester.pumpAndSettle();

    expect(repo.addedSource, 'user');
    expect(repo.addedFields?['definition_en'], isNull);
  });

  testWidgets('lỗi mạng khi tra từ: hiện nút Thử lại và Tra trên Cambridge', (tester) async {
    final repo = _FakeFlashcardRepository();
    await _openSheet(
      tester,
      repo: repo,
      lookup: (_) async => const DictionaryLookupResult.error(),
    );

    expect(find.text('Không tra được từ điển. Kiểm tra mạng rồi thử lại.'), findsOneWidget);
    expect(find.text('Thử lại'), findsOneWidget);
    expect(find.text('Tra trên Cambridge'), findsOneWidget);
  });

  testWidgets('ô tra từ ở tab Từ vựng mở WordSheet và báo lỗi khi nhập không hợp lệ', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currentUserIdProvider.overrideWithValue('u1'),
          decksProvider.overrideWith((ref) async => const [
                DeckSummary(id: myCardsDeckId, title: 'Thẻ của tôi', wordCount: 0, cardCount: 0, dueCount: 0),
              ]),
          knownTermsProvider.overrideWith((ref) async => const {}),
          dictionaryLookupProvider.overrideWith((ref, t) async => const DictionaryLookupResult.found(_habitEntry)),
        ],
        child: const MaterialApp(home: VocabularyScreen()),
      ),
    );
    await tester.pumpAndSettle();

    // Nhập số thuần -> báo lỗi, không mở sheet.
    await tester.enterText(find.byType(TextField), '2026');
    await tester.tap(find.byTooltip('Tra từ'));
    await tester.pumpAndSettle();
    expect(find.text('Nhập một từ tiếng Anh để tra'), findsOneWidget);
    expect(find.byType(WordSheet), findsNothing);

    // Nhập từ hợp lệ -> mở WordSheet.
    await tester.enterText(find.byType(TextField), 'Habit!');
    await tester.tap(find.byTooltip('Tra từ'));
    await tester.pumpAndSettle();
    expect(find.byType(WordSheet), findsOneWidget);
    expect(find.text('/ˈhæb.ɪt/'), findsOneWidget);
  });
}
