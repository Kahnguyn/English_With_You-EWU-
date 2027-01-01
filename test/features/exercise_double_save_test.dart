import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nhom4_ewu/features/grammar/data/grammar_repository.dart';
import 'package:nhom4_ewu/features/grammar/presentation/practice_screen.dart';
import 'package:nhom4_ewu/features/grammar/providers/grammar_providers.dart';
import 'package:nhom4_ewu/features/progress/domain/streak.dart';
import 'package:nhom4_ewu/features/progress/providers/dashboard_providers.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Máy chủ giả, giữ danh sách những lần làm bài đã ghi.
class FakeGrammarServer implements GrammarRepository {
  final List<({String exerciseId, String answer, int durationMs})> savedAttempts = [];

  /// Lần lưu sắp tới: app có báo lỗi không, và thật ra máy chủ có kịp ghi không.
  bool appSeesError = false;
  bool serverSavesAnyway = false;

  @override
  Future<void> recordAttempt({
    required String exerciseId,
    required String answer,
    required bool isCorrect,
    required int durationMs,
  }) async {
    if (!appSeesError || serverSavesAnyway) {
      savedAttempts.add((exerciseId: exerciseId, answer: answer, durationMs: durationMs));
    }
    if (appSeesError) {
      throw TimeoutException('mạng chậm');
    }
  }

  @override
  Future<bool> wasAttemptSaved({
    required String exerciseId,
    required String answer,
    required int durationMs,
  }) async {
    return savedAttempts.contains((exerciseId: exerciseId, answer: answer, durationMs: durationMs));
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

GrammarExercise fillBlank(String id) {
  return GrammarExercise(
    id: id,
    type: 'fill_blank',
    prompt: 'She ___ (go) to school.',
    payload: const {
      'accepted': ['goes'],
      'explanation': '',
    },
  );
}

Future<void> openPractice(WidgetTester tester, FakeGrammarServer server, List<GrammarExercise> exercises) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        lessonExercisesProvider.overrideWith((ref, lessonId) async => exercises),
        grammarRepositoryProvider.overrideWithValue(server),
        grammarLessonsProvider.overrideWith((ref) async => const []),
        dashboardProvider.overrideWith(
          (ref) async => Dashboard(stats: const [], masteredCount: 0, today: DateTime.utc(2026, 12, 16)),
        ),
      ],
      child: const MaterialApp(home: PracticeScreen(lessonId: 'l1')),
    ),
  );
  await tester.pumpAndSettle();
}

/// Gõ đáp án rồi gửi bằng phím "Xong" của bàn phím.
Future<void> typeAndSubmit(WidgetTester tester, String answer) async {
  await tester.enterText(find.byType(TextField), answer);
  await tester.testTextInput.receiveAction(TextInputAction.done);
  await tester.pumpAndSettle();
}

/// Hàm mà nút "Thử lại" trong thông báo lỗi đang giữ.
VoidCallback retryButtonAction(WidgetTester tester) {
  return tester.widget<SnackBarAction>(find.byType(SnackBarAction)).onPressed;
}

void main() {
  testWidgets('lưu lại thành công thì thông báo "Thử lại" biến mất', (tester) async {
    final FakeGrammarServer server = FakeGrammarServer()..appSeesError = true;
    await openPractice(tester, server, [fillBlank('e1')]);
    await typeAndSubmit(tester, 'goes');
    expect(find.text('Thử lại'), findsOneWidget);

    // Có mạng lại, người dùng bấm nút "Kiểm tra" chứ không bấm "Thử lại".
    server.appSeesError = false;
    tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Kiểm tra')).onPressed!();
    await tester.pumpAndSettle();

    expect(find.text('Chính xác!'), findsOneWidget);
    expect(find.text('Thử lại'), findsNothing);
  });

  testWidgets('câu đã chấm xong mà "Thử lại" vẫn được bấm thì không ghi thêm lần nữa', (tester) async {
    final FakeGrammarServer server = FakeGrammarServer()..appSeesError = true;
    await openPractice(tester, server, [fillBlank('e1')]);
    await typeAndSubmit(tester, 'goes');
    final VoidCallback retry = retryButtonAction(tester);

    server.appSeesError = false;
    retry();
    await tester.pumpAndSettle();
    retry(); // bấm thêm lần nữa khi đã có kết quả
    await tester.pumpAndSettle();

    expect(server.savedAttempts, hasLength(1));
  });

  testWidgets('bấm "Thử lại" cũ khi đã tới màn kết quả thì không lỗi', (tester) async {
    final FakeGrammarServer server = FakeGrammarServer()..appSeesError = true;
    await openPractice(tester, server, [fillBlank('e1')]);
    await typeAndSubmit(tester, 'goes');
    final VoidCallback retry = retryButtonAction(tester);
    server.appSeesError = false;
    retry();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Xem kết quả'));
    await tester.pumpAndSettle();

    retry();
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Đúng 1/1 câu'), findsOneWidget);
    expect(server.savedAttempts, hasLength(1));
  });

  testWidgets('mạng chậm: máy chủ đã ghi mà app báo lỗi, thử lại không ghi thành 2 lần', (tester) async {
    final FakeGrammarServer server = FakeGrammarServer()
      ..appSeesError = true
      ..serverSavesAnyway = true;
    await openPractice(tester, server, [fillBlank('e1')]);
    await typeAndSubmit(tester, 'goes');

    server.appSeesError = false;
    await tester.tap(find.text('Thử lại'));
    await tester.pumpAndSettle();

    expect(find.text('Chính xác!'), findsOneWidget);
    expect(server.savedAttempts, hasLength(1));
  });

  testWidgets('mạng chậm: máy chủ chưa ghi thì thử lại vẫn ghi đủ 1 lần', (tester) async {
    final FakeGrammarServer server = FakeGrammarServer()..appSeesError = true;
    await openPractice(tester, server, [fillBlank('e1')]);
    await typeAndSubmit(tester, 'goes');

    server.appSeesError = false;
    await tester.tap(find.text('Thử lại'));
    await tester.pumpAndSettle();

    expect(find.text('Chính xác!'), findsOneWidget);
    expect(server.savedAttempts, hasLength(1));
  });

  testWidgets('lưu lỗi thì khóa ô trả lời, vì câu đó có thể đã được máy chủ ghi', (tester) async {
    final FakeGrammarServer server = FakeGrammarServer()..appSeesError = true;
    await openPractice(tester, server, [fillBlank('e1'), fillBlank('e2')]);
    await typeAndSubmit(tester, 'goes');
    expect(tester.widget<TextField>(find.byType(TextField)).enabled, isFalse);

    // Lưu được rồi sang câu sau thì ô trả lời mở lại bình thường.
    server.appSeesError = false;
    await tester.tap(find.text('Thử lại'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Câu tiếp'));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(find.byType(TextField)).enabled, isTrue);
    await typeAndSubmit(tester, 'goes');
    expect(server.savedAttempts.map((attempt) => attempt.exerciseId), ['e1', 'e2']);
  });

  test('wasAttemptSaved so với lần làm bài MỚI NHẤT của câu đó trên máy chủ', () async {
    late Uri requestedUrl;
    List<Map<String, Object?>> rows = [];
    final MockClient fakeHttp = MockClient((http.Request request) async {
      requestedUrl = request.url;
      return http.Response(
        jsonEncode(rows),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
        request: request,
      );
    });
    final SupabaseClient client = SupabaseClient('http://may-chu-gia', 'khoa-gia', httpClient: fakeHttp);
    final GrammarRepository repository = GrammarRepository(client);

    // Chưa có lần nào.
    expect(await repository.wasAttemptSaved(exerciseId: 'e1', answer: 'goes', durationMs: 4321), isFalse);
    expect(requestedUrl.queryParameters['exercise_id'], 'eq.e1');
    expect(requestedUrl.queryParameters['order'], startsWith('id.desc'));
    expect(requestedUrl.queryParameters['limit'], '1');

    // Đúng lần vừa gửi.
    rows = [
      {'answer': 'goes', 'duration_ms': 4321},
    ];
    expect(await repository.wasAttemptSaved(exerciseId: 'e1', answer: 'goes', durationMs: 4321), isTrue);
    // Lần làm bài cũ: cùng đáp án nhưng khác thời gian, hoặc khác đáp án.
    expect(await repository.wasAttemptSaved(exerciseId: 'e1', answer: 'goes', durationMs: 4322), isFalse);
    expect(await repository.wasAttemptSaved(exerciseId: 'e1', answer: 'went', durationMs: 4321), isFalse);

    // Máy chủ chỉ giữ 500 ký tự đầu của đáp án.
    final String longAnswer = 'a' * 600;
    rows = [
      {'answer': 'a' * 500, 'duration_ms': 4321},
    ];
    expect(await repository.wasAttemptSaved(exerciseId: 'e1', answer: longAnswer, durationMs: 4321), isTrue);
    await client.dispose();
  });
}
