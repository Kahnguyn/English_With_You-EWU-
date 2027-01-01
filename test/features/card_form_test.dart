import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nhom4_ewu/features/auth/providers/auth_providers.dart';
import 'package:nhom4_ewu/features/flashcard/data/flashcard_repository.dart';
import 'package:nhom4_ewu/features/flashcard/presentation/card_form_screen.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Máy chủ giả: biết người dùng đã có những từ nào và ghi lại những gì app gửi lên.
class FakeCardServer implements FlashcardRepository {
  Set<String> knownTerms = {};
  final List<String?> addedTerms = [];
  final List<String?> updatedTerms = [];

  /// Khác null thì việc thêm thẻ phải chờ, giống mạng chậm.
  Completer<void>? slowAnswer;

  @override
  Future<Set<String>> fetchKnownTerms(String userId) async => knownTerms;

  @override
  Future<void> addWord(String userId, Map<String, String?> fields, {String source = 'user'}) async {
    addedTerms.add(fields['term']);
    await slowAnswer?.future;
  }

  @override
  Future<void> updateWord(String wordId, Map<String, String?> fields) async {
    updatedTerms.add(fields['term']);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<void> openForm(WidgetTester tester, FakeCardServer server, {Word? word}) async {
  final GoRouter router = GoRouter(
    initialLocation: '/list/form',
    routes: [
      GoRoute(
        path: '/list',
        builder: (_, _) => const Scaffold(body: Text('danh sách thẻ')),
        routes: [GoRoute(path: 'form', builder: (_, _) => CardFormScreen(word: word))],
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        currentUserIdProvider.overrideWithValue('u1'),
        flashcardRepositoryProvider.overrideWithValue(server),
      ],
      child: MaterialApp.router(routerConfig: router),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> fillForm(WidgetTester tester, {required String term, String meaning = 'nghĩa'}) async {
  await tester.enterText(find.byType(TextFormField).at(0), term);
  await tester.enterText(find.byType(TextFormField).at(1), meaning);
  await tester.pump();
}

Future<void> submitForm(WidgetTester tester) async {
  await tester.tap(find.byType(FilledButton));
  await tester.pumpAndSettle();
}

void main() {
  const String duplicateMessage = 'Bạn đã có thẻ cho từ này rồi.';

  testWidgets('thêm thẻ: lưu từ đã chuẩn hóa, giống bài đọc và tra từ', (tester) async {
    final FakeCardServer server = FakeCardServer();
    await openForm(tester, server);
    await fillForm(tester, term: '  Don’t   worry! ');
    await submitForm(tester);

    expect(server.addedTerms, ["don't worry"]);
    expect(find.text('danh sách thẻ'), findsOneWidget);
  });

  testWidgets('thêm thẻ: từ đã có (viết khác dấu câu, hoa thường) thì báo trùng và không lưu', (tester) async {
    final FakeCardServer server = FakeCardServer()..knownTerms = {'habit'};
    await openForm(tester, server);
    await fillForm(tester, term: 'Habit.');
    await submitForm(tester);

    expect(find.text(duplicateMessage), findsOneWidget);
    expect(server.addedTerms, isEmpty);

    // Đổi sang từ khác thì vẫn thêm được, nút không bị kẹt.
    await fillForm(tester, term: 'routine');
    await submitForm(tester);
    expect(server.addedTerms, ['routine']);
  });

  testWidgets('thêm thẻ: nhập toàn số hoặc dấu câu thì báo lỗi ngay dưới ô', (tester) async {
    final FakeCardServer server = FakeCardServer();
    await openForm(tester, server);
    await fillForm(tester, term: '...');
    await submitForm(tester);

    expect(find.text('Nhập một từ tiếng Anh'), findsOneWidget);
    expect(server.addedTerms, isEmpty);
  });

  testWidgets('thêm thẻ: bấm đúp nút thì chỉ gửi một lần', (tester) async {
    final FakeCardServer server = FakeCardServer()..slowAnswer = Completer<void>();
    await openForm(tester, server);
    await fillForm(tester, term: 'habit');
    final VoidCallback press = tester.widget<FilledButton>(find.byType(FilledButton)).onPressed!;
    press();
    press();
    await tester.pump();
    server.slowAnswer!.complete();
    await tester.pumpAndSettle();

    expect(server.addedTerms, ['habit']);
  });

  testWidgets('sửa thẻ: chỉ sửa nghĩa thì giữ nguyên từ cũ và không bị báo trùng với chính nó', (tester) async {
    final FakeCardServer server = FakeCardServer()..knownTerms = {'english'};
    await openForm(tester, server, word: const Word(id: 'w1', term: 'English', meaningVi: 'cũ'));
    await fillForm(tester, term: 'English', meaning: 'tiếng Anh');
    await submitForm(tester);

    expect(server.updatedTerms, ['English']);
  });

  testWidgets('sửa thẻ: chỉ sửa cách viết của chính từ đó thì lưu được', (tester) async {
    final FakeCardServer server = FakeCardServer()..knownTerms = {'habit'};
    await openForm(tester, server, word: const Word(id: 'w1', term: 'Habit.', meaningVi: 'cũ'));
    await fillForm(tester, term: 'habit');
    await submitForm(tester);

    expect(server.updatedTerms, ['habit']);
  });

  testWidgets('sửa thẻ: đổi thành từ đã có ở thẻ khác thì báo trùng', (tester) async {
    final FakeCardServer server = FakeCardServer()..knownTerms = {'habit', 'routine'};
    await openForm(tester, server, word: const Word(id: 'w1', term: 'habit', meaningVi: 'cũ'));
    await fillForm(tester, term: 'Routine!');
    await submitForm(tester);

    expect(find.text(duplicateMessage), findsOneWidget);
    expect(server.updatedTerms, isEmpty);
  });

  test('fetchKnownTerms chuẩn hóa cả những thẻ cũ đã lưu chưa chuẩn', () async {
    final MockClient fakeHttp = MockClient((http.Request request) async {
      return http.Response.bytes(
        utf8.encode(jsonEncode([
          {'words': {'term': 'Habit.'}},
          {'words': {'term': 'don’t'}},
          {'words': {'term': '2026'}},
        ])),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
        request: request,
      );
    });
    final SupabaseClient client = SupabaseClient('http://may-chu-gia', 'khoa-gia', httpClient: fakeHttp);

    expect(await FlashcardRepository(client).fetchKnownTerms('u1'), {'habit', "don't", '2026'});
    await client.dispose();
  });
}
