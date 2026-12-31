import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nhom4_ewu/app.dart';
import 'package:nhom4_ewu/core/router/app_router.dart';
import 'package:nhom4_ewu/core/supabase/supabase_setup.dart';
import 'package:nhom4_ewu/core/utils/no_auto_retry.dart';
import 'package:nhom4_ewu/core/utils/study_day.dart';
import 'package:nhom4_ewu/features/account/data/profile_repository.dart';
import 'package:nhom4_ewu/features/account/presentation/account_screen.dart';
import 'package:nhom4_ewu/features/account/providers/profile_provider.dart';
import 'package:nhom4_ewu/features/admin/data/admin_repository.dart';
import 'package:nhom4_ewu/features/admin/providers/admin_providers.dart';
import 'package:nhom4_ewu/features/auth/data/auth_repository.dart';
import 'package:nhom4_ewu/features/auth/providers/auth_providers.dart';
import 'package:nhom4_ewu/features/dictionary/data/dictionary_repository.dart';
import 'package:nhom4_ewu/features/dictionary/providers/dictionary_providers.dart';
import 'package:nhom4_ewu/features/flashcard/data/flashcard_repository.dart';
import 'package:nhom4_ewu/features/flashcard/presentation/word_sheet.dart';
import 'package:nhom4_ewu/features/flashcard/providers/flashcard_providers.dart';
import 'package:nhom4_ewu/features/grammar/data/grammar_repository.dart';
import 'package:nhom4_ewu/features/grammar/presentation/grammar_screen.dart';
import 'package:nhom4_ewu/features/reading/data/reading_repository.dart';
import 'package:nhom4_ewu/features/reading/presentation/reading_list_screen.dart';
import 'package:nhom4_ewu/features/reading/providers/reading_providers.dart';
import 'package:nhom4_ewu/features/vocabulary/presentation/vocabulary_screen.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

// Test cho 5 lỗi nhẹ: số 5, 8, 9, 10, 11 trong danh sách rà lỗi ngày 31/12/2026.

/// SupabaseClient thật, nhưng mọi yêu cầu do [answer] trả lời. Nhờ vậy lỗi có đúng kiểu như khi chạy app.
SupabaseClient _client(Future<http.Response> Function(http.Request request) answer) => SupabaseClient(
      'http://localhost',
      'test-key',
      httpClient: MockClient(answer),
      postgrestOptions: const PostgrestClientOptions(retryCount: 0),
      authOptions: const AuthClientOptions(autoRefreshToken: false),
    );

Future<http.Response> _serverDown(http.Request request) async =>
    http.Response('{"message":"upstream unavailable"}', 503, request: request);

Future<http.Response> _offline(http.Request request) async => throw const SocketException('mất mạng');

/// Trả lời mọi lần tra từ điển bằng mã [statusCode]; null = mất mạng.
class _DictionaryAdapter implements HttpClientAdapter {
  _DictionaryAdapter(this.statusCode);

  final int? statusCode;

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<List<int>>? requestStream, Future<void>? cancelFuture) async {
    if (statusCode == null) throw const SocketException('mất mạng');
    return ResponseBody.fromString('{}', statusCode!);
  }

  @override
  void close({bool force = false}) {}
}

/// Repository giả: chỉ có "Học bộ này", lưu chậm tới khi [saved] xong.
class _SlowFlashcardRepository implements FlashcardRepository {
  final Completer<int> saved = Completer<int>();
  int startCalls = 0;

  @override
  Future<int> startDeck(String deckId) {
    startCalls++;
    return saved.future;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeProfileRepository implements ProfileRepository {
  final List<String> savedNames = [];
  Object? failWith;

  @override
  Future<void> updateDisplayName(String userId, String displayName) async {
    if (failWith != null) throw failWith!;
    savedNames.add(displayName);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _AdminSession extends SessionNotifier {
  @override
  Session? build() => Session(
        accessToken: 'test',
        tokenType: 'bearer',
        user: const User(id: 'a1', appMetadata: {}, userMetadata: {}, aud: 'authenticated', createdAt: ''),
      );
}

const Profile _profile = Profile(id: 'u1', displayName: 'An', role: 'learner');

void main() {
  setUpAll(initTimezones);

  group('Lỗi 5: máy chủ lỗi thì không được báo mất mạng', () {
    Future<void> pumpScreen(WidgetTester tester, Widget screen, SupabaseClient client, {bool profileFails = false}) async {
      await tester.pumpWidget(ProviderScope(
        retry: noAutoRetry, // giống hệt main.dart
        overrides: [
          supabaseClientProvider.overrideWithValue(client),
          currentUserIdProvider.overrideWithValue('u1'),
          if (!profileFails) profileProvider.overrideWith((ref) => _profile),
        ],
        child: MaterialApp(home: screen),
      ));
      await tester.pumpAndSettle();
    }

    final Map<String, Widget> screens = {
      'Bài đọc (một yêu cầu)': const ReadingListScreen(),
      'Ngữ pháp (hai yêu cầu cùng lúc)': const GrammarScreen(),
      'Từ vựng': const VocabularyScreen(),
    };
    for (final MapEntry<String, Widget> screen in screens.entries) {
      testWidgets('${screen.key}: máy chủ trả về 503', (tester) async {
        await pumpScreen(tester, screen.value, _client(_serverDown));
        expect(find.textContaining('Máy chủ'), findsOneWidget);
        expect(find.textContaining('mạng'), findsNothing);
        expect(find.byIcon(Icons.wifi_off), findsNothing);
        expect(find.text('Thử lại'), findsOneWidget);
      });

      testWidgets('${screen.key}: mất mạng thật thì vẫn báo mất mạng', (tester) async {
        await pumpScreen(tester, screen.value, _client(_offline));
        expect(find.textContaining('Kiểm tra kết nối mạng'), findsOneWidget);
        expect(find.byIcon(Icons.wifi_off), findsOneWidget);
      });
    }

    testWidgets('Từ vựng: chính hồ sơ người dùng tải bị 503', (tester) async {
      await pumpScreen(tester, const VocabularyScreen(), _client(_serverDown), profileFails: true);
      expect(find.textContaining('Máy chủ'), findsOneWidget);
      expect(find.textContaining('mạng'), findsNothing);
    });

    test('đăng nhập, lưu dữ liệu: phân biệt máy chủ lỗi và mất mạng', () {
      final AuthRetryableFetchException serverError = AuthRetryableFetchException(message: 'bad gateway', statusCode: '502');
      final AuthRetryableFetchException networkError = AuthRetryableFetchException(message: 'SocketException');
      for (final String Function(Object) message in [
        authErrorMessage,
        flashcardErrorMessage,
        grammarErrorMessage,
        adminErrorMessage,
      ]) {
        expect(message(serverError), 'Máy chủ báo lỗi, thử lại sau.');
        expect(message(networkError), contains('Kiểm tra mạng'));
      }
    });

    for (final (int? status, String expected) in [
      (500, 'Từ điển đang bị lỗi. Thử lại sau.'),
      (null, 'Không tra được từ điển. Kiểm tra mạng rồi thử lại.'),
    ]) {
      testWidgets('Tra từ điển: mã ${status ?? 'mất mạng'}', (tester) async {
        final Dio dio = Dio()..httpClientAdapter = _DictionaryAdapter(status);
        // Dio chạy bất đồng bộ thật nên gọi ngoài đồng hồ giả của test.
        final DictionaryLookupResult result = (await tester.runAsync(() => DictionaryRepository(dio).lookup('habit')))!;
        await tester.pumpWidget(ProviderScope(
          overrides: [
            dictionaryLookupProvider.overrideWith((ref, term) async => result),
            knownTermsProvider.overrideWith((ref) async => <String>{}),
          ],
          child: const MaterialApp(home: Scaffold(body: WordSheet(term: 'habit'))),
        ));
        await tester.pumpAndSettle();
        expect(find.text(expected), findsOneWidget);
        expect(find.text('Thử lại'), findsOneWidget);
      });
    }

    testWidgets('Bảng tra từ: không kiểm tra được flashcard vì máy chủ lỗi', (tester) async {
      await tester.pumpWidget(ProviderScope(
        retry: noAutoRetry,
        overrides: [
          dictionaryLookupProvider.overrideWith((ref, term) async => const DictionaryLookupResult.notFound()),
          knownTermsProvider.overrideWith((ref) async => throw const PostgrestException(message: 'x', code: '500')),
        ],
        child: const MaterialApp(home: Scaffold(body: WordSheet(term: 'habit'))),
      ));
      await tester.pumpAndSettle();
      expect(find.textContaining('Máy chủ báo lỗi'), findsOneWidget);
      expect(find.textContaining('Kiểm tra mạng'), findsNothing);
    });
  });

  group('Lỗi 8: bộ từ, bài ngữ pháp mới phải đứng cuối danh sách', () {
    Future<void> openAdmin(WidgetTester tester, String path, {required bool empty}) async {
      await tester.pumpWidget(ProviderScope(
        overrides: [
          sessionProvider.overrideWith(_AdminSession.new),
          profileProvider.overrideWith((ref) => const Profile(id: 'a1', displayName: 'Admin', role: 'admin')),
          // Số lớn nhất không nằm cuối, để chắc chắn app lấy số lớn nhất chứ không lấy dòng cuối.
          adminDecksProvider.overrideWith((ref) async => empty
              ? const <AdminDeck>[]
              : const [AdminDeck(id: 'd2', title: 'Work', sortOrder: 7), AdminDeck(id: 'd1', title: 'Daily', sortOrder: 2)]),
          adminLessonsProvider.overrideWith((ref) async => empty
              ? const <AdminLesson>[]
              : const [
                  AdminLesson(id: 'l2', title: 'Past', content: 'x', sortOrder: 5),
                  AdminLesson(id: 'l1', title: 'Present', content: 'x', sortOrder: 1),
                ]),
        ],
        child: const EwuApp(),
      ));
      ProviderScope.containerOf(tester.element(find.byType(EwuApp))).read(routerProvider).go(path);
      await tester.pumpAndSettle();
    }

    String order(WidgetTester tester) =>
        tester.widget<TextFormField>(find.widgetWithText(TextFormField, 'Thứ tự *')).controller!.text;

    for (final (String path, String button, String next, String itemToEdit, String editLabel, String current) in [
      ('/admin/decks', 'Thêm bộ từ', '8', 'Work', 'Sửa bộ từ', '7'),
      ('/admin/grammar', 'Thêm bài', '6', 'Past', 'Sửa bài', '5'),
    ]) {
      testWidgets('$button: gợi ý số lớn nhất + 1', (tester) async {
        await openAdmin(tester, path, empty: false);
        await tester.tap(find.widgetWithText(FloatingActionButton, button));
        await tester.pumpAndSettle();
        expect(order(tester), next);
      });

      testWidgets('$button: danh sách trống thì là 1', (tester) async {
        await openAdmin(tester, path, empty: true);
        await tester.tap(find.widgetWithText(FloatingActionButton, button));
        await tester.pumpAndSettle();
        expect(order(tester), '1');
      });

      testWidgets('$editLabel: giữ nguyên thứ tự cũ', (tester) async {
        await openAdmin(tester, path, empty: false);
        await tester.tap(find.descendant(
          of: find.widgetWithText(ListTile, itemToEdit),
          matching: find.byTooltip('Tùy chọn'),
        ));
        await tester.pumpAndSettle();
        await tester.tap(find.text(editLabel));
        await tester.pumpAndSettle();
        expect(order(tester), current);
      });
    }
  });

  testWidgets('Lỗi 9: bấm đúp "Học bộ này" chỉ gửi một lần và mở một màn ôn', (tester) async {
    final _SlowFlashcardRepository repository = _SlowFlashcardRepository();
    final GoRouter router = GoRouter(routes: [
      GoRoute(path: '/', builder: (_, _) => const VocabularyScreen()),
      GoRoute(path: '/review', builder: (_, _) => const Scaffold(body: Text('màn ôn'))),
    ]);
    addTearDown(router.dispose);
    await tester.pumpWidget(ProviderScope(
      overrides: [
        flashcardRepositoryProvider.overrideWithValue(repository),
        decksProvider.overrideWith((ref) async => const [
              DeckSummary(id: 'd1', title: 'Daily Life', wordCount: 20, cardCount: 0, dueCount: 0),
            ]),
      ],
      child: MaterialApp.router(routerConfig: router),
    ));
    await tester.pumpAndSettle();

    // Hai lần bấm liền nhau, không có pump ở giữa: nút chưa kịp vẽ lại để bị làm mờ.
    await tester.tap(find.text('Học bộ này'));
    await tester.tap(find.text('Học bộ này'));
    await tester.pump();
    repository.saved.complete(20);
    await tester.pumpAndSettle();

    expect(repository.startCalls, 1);
    expect(find.text('màn ôn'), findsOneWidget);
    router.pop();
    await tester.pumpAndSettle();
    expect(find.text('màn ôn'), findsNothing, reason: 'bấm Quay lại một lần là phải về tab Từ vựng');
    expect(find.text('Học bộ này'), findsOneWidget);
  });

  testWidgets('Lỗi 10: kéo tải lại bài đọc khi mất mạng thì hiện lỗi, không văng ngoại lệ', (tester) async {
    bool offline = false;
    await tester.pumpWidget(ProviderScope(
      retry: noAutoRetry,
      overrides: [
        readingPassagesProvider.overrideWith((ref) async {
          if (offline) throw const SocketException('mất mạng');
          return const [ReadingPassage(id: 'p1', title: 'My Morning Routine', content: 'One two.', source: 'EWU')];
        }),
      ],
      child: const MaterialApp(home: ReadingListScreen()),
    ));
    await tester.pumpAndSettle();

    offline = true;
    await tester.fling(find.text('My Morning Routine'), const Offset(0, 400), 1000);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.textContaining('Kiểm tra kết nối mạng'), findsOneWidget);

    offline = false;
    await tester.tap(find.text('Thử lại'));
    await tester.pumpAndSettle();
    expect(find.text('My Morning Routine'), findsOneWidget);
  });

  group('Lỗi 11: đổi tên', () {
    Future<void> openNameDialog(WidgetTester tester, _FakeProfileRepository repository) async {
      await tester.pumpWidget(ProviderScope(
        overrides: [
          currentUserIdProvider.overrideWithValue(null), // ô nhắc học ở dưới không cần tải gì
          sessionProvider.overrideWith(_AdminSession.new),
          profileRepositoryProvider.overrideWithValue(repository),
          profileProvider.overrideWith((ref) => _profile),
        ],
        child: const MaterialApp(home: AccountScreen()),
      ));
      await tester.pumpAndSettle();
      await tester.tap(find.text('An'));
      await tester.pumpAndSettle();
    }

    testWidgets('để trống thì báo lỗi, gõ lại thì hết báo và lưu được', (tester) async {
      final _FakeProfileRepository repository = _FakeProfileRepository();
      await openNameDialog(tester, repository);

      await tester.enterText(find.byType(TextField), '   ');
      await tester.tap(find.text('Lưu'));
      await tester.pumpAndSettle();
      expect(find.text('Không được để trống'), findsOneWidget);
      expect(repository.savedNames, isEmpty);

      await tester.enterText(find.byType(TextField), 'Bình');
      await tester.pumpAndSettle();
      expect(find.text('Không được để trống'), findsNothing);
      await tester.tap(find.text('Lưu'));
      await tester.pumpAndSettle();
      expect(repository.savedNames, ['Bình']);
      expect(find.byType(AlertDialog), findsNothing);
    });

    testWidgets('(lỗi 5) máy chủ từ chối thì không báo mất mạng', (tester) async {
      final _FakeProfileRepository repository = _FakeProfileRepository()
        ..failWith = const PostgrestException(message: 'x', code: '500');
      await openNameDialog(tester, repository);
      await tester.enterText(find.byType(TextField), 'Bình');
      await tester.tap(find.text('Lưu'));
      await tester.pumpAndSettle();
      expect(find.text('Không lưu được tên. Máy chủ báo lỗi, thử lại sau.'), findsOneWidget);
    });
  });
}
