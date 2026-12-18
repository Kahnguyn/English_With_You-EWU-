import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nhom4_ewu/core/tts/speaker.dart';
import 'package:nhom4_ewu/features/auth/providers/auth_providers.dart';
import 'package:nhom4_ewu/features/dictionary/data/dictionary_repository.dart';
import 'package:nhom4_ewu/features/dictionary/providers/dictionary_providers.dart';
import 'package:nhom4_ewu/features/flashcard/data/flashcard_repository.dart';
import 'package:nhom4_ewu/features/flashcard/presentation/word_sheet.dart';
import 'package:nhom4_ewu/features/flashcard/providers/flashcard_providers.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show PostgrestException;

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
  _FakeFlashcardRepository({Set<String>? knownOnServer, this.addError})
      : knownOnServer = knownOnServer ?? <String>{};

  final Set<String> knownOnServer;
  Object? addError;

  String? addedUserId;
  Map<String, String?>? addedFields;
  String? addedSource;
  int addCalls = 0;

  @override
  Future<Set<String>> fetchKnownTerms(String userId) async => Set<String>.from(knownOnServer);

  @override
  Future<void> addWord(String userId, Map<String, String?> fields, {String source = 'user'}) async {
    addCalls++;
    if (addError != null) {
      throw addError!;
    }
    addedUserId = userId;
    addedFields = Map<String, String?>.from(fields);
    addedSource = source;
    final String? term = fields['term'];
    if (term != null) {
      knownOnServer.add(term.toLowerCase());
    }
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<void> _openSheet(
  WidgetTester tester, {
  required _FakeFlashcardRepository repo,
  required String term,
  String? example,
  FutureOr<Set<String>> Function()? loadKnown,
  _FakeSpeaker? speaker,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        currentUserIdProvider.overrideWithValue('u1'),
        flashcardRepositoryProvider.overrideWithValue(repo),
        speakerProvider.overrideWithValue(speaker ?? _FakeSpeaker()),
        dictionaryLookupProvider.overrideWith((ref, t) async => const DictionaryLookupResult.notFound()),
        if (loadKnown != null) knownTermsProvider.overrideWith((ref) => loadKnown()),
      ],
      child: MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showWordSheet(context, term: term, example: example),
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
  testWidgets('từ đã có trong flashcard thì báo trùng và không hiện nút thêm', (tester) async {
    final repo = _FakeFlashcardRepository(knownOnServer: {'habit'});
    await _openSheet(tester, repo: repo, term: 'Habit,', example: 'It is a good habit.');

    expect(find.text('habit'), findsOneWidget);
    expect(find.text('Đã có trong flashcard'), findsOneWidget);
    expect(find.text('Thêm vào flashcard'), findsNothing);
    expect(find.byType(TextFormField), findsNothing);
  });

  testWidgets('để trống nghĩa tiếng Việt thì báo lỗi và không gọi lưu', (tester) async {
    final repo = _FakeFlashcardRepository();
    await _openSheet(tester, repo: repo, term: 'Routine');

    await tester.tap(find.text('Thêm vào flashcard'));
    await tester.pumpAndSettle();

    expect(find.text('Không được để trống'), findsOneWidget);
    expect(repo.addCalls, 0);
  });

  testWidgets('thêm thành công: lưu từ đã chuẩn hóa, câu ví dụ, source = reading', (tester) async {
    final repo = _FakeFlashcardRepository();
    await _openSheet(
      tester,
      repo: repo,
      term: '"Commute,"',
      example: 'I commute to school by bus.',
    );

    expect(find.text('commute'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField), '  đi lại hằng ngày  ');
    await tester.tap(find.text('Thêm vào flashcard'));
    await tester.pumpAndSettle();

    expect(repo.addCalls, 1);
    expect(repo.addedUserId, 'u1');
    expect(repo.addedSource, 'reading');
    expect(repo.addedFields, {
      'term': 'commute',
      'meaning_vi': 'đi lại hằng ngày',
      'part_of_speech': null,
      'phonetic': null,
      'definition_en': null,
      'example_en': 'I commute to school by bus.',
      'audio_url': null,
    });
    expect(find.text('Đã thêm "commute". Thẻ đã vào danh sách ôn.'), findsOneWidget);
    // Sheet đã đóng.
    expect(find.text('Thêm vào flashcard'), findsNothing);
  });

  testWidgets('nút loa phát âm từ đã chuẩn hóa', (tester) async {
    final repo = _FakeFlashcardRepository();
    final speaker = _FakeSpeaker();
    await _openSheet(tester, repo: repo, term: 'Luggage.', speaker: speaker);

    await tester.tap(find.byIcon(Icons.volume_up));
    await tester.pumpAndSettle();

    expect(speaker.lastSpoken, 'luggage');
  });

  testWidgets('phát hiện trùng trên máy chủ ngay lúc bấm thêm (vd vừa học bộ từ chung)', (tester) async {
    final repo = _FakeFlashcardRepository(knownOnServer: {'souvenir'});
    // Danh sách trên máy ban đầu rỗng (cũ), nhưng lúc bấm Thêm máy chủ đã có.
    await _openSheet(tester, repo: repo, term: 'souvenir', loadKnown: () async => const {});

    await tester.enterText(find.byType(TextFormField), 'quà lưu niệm');
    await tester.tap(find.text('Thêm vào flashcard'));
    await tester.pumpAndSettle();

    expect(repo.addCalls, 0);
    expect(find.text('Đã có trong flashcard'), findsOneWidget);
  });

  testWidgets('máy chủ trả mã trùng 23505 thì báo Đã có trong flashcard', (tester) async {
    final repo = _FakeFlashcardRepository(
      addError: const PostgrestException(message: 'duplicate key', code: '23505'),
    );
    await _openSheet(tester, repo: repo, term: 'delay');

    await tester.enterText(find.byType(TextFormField), 'sự trì hoãn');
    await tester.tap(find.text('Thêm vào flashcard'));
    await tester.pumpAndSettle();

    expect(find.text('Đã có trong flashcard'), findsOneWidget);
  });

  testWidgets('mất mạng khi thêm thì báo lỗi và giữ nguyên nghĩa đã nhập', (tester) async {
    final repo = _FakeFlashcardRepository(addError: TimeoutException('offline'));
    await _openSheet(tester, repo: repo, term: 'schedule');

    await tester.enterText(find.byType(TextFormField), 'lịch trình');
    await tester.tap(find.text('Thêm vào flashcard'));
    await tester.pumpAndSettle();

    expect(find.text('Không kết nối được. Kiểm tra mạng rồi thử lại.'), findsOneWidget);
    expect(find.text('lịch trình'), findsOneWidget);
    expect(find.text('Thêm vào flashcard'), findsOneWidget);
  });

  testWidgets('lỗi tải danh sách từ đã có thì hiện nút Thử lại', (tester) async {
    final repo = _FakeFlashcardRepository();
    await _openSheet(
      tester,
      repo: repo,
      term: 'habit',
      loadKnown: () async => throw Exception('offline'),
    );

    expect(find.text('Thử lại'), findsOneWidget);
  });
}
