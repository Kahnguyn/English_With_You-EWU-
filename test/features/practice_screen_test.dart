import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nhom4_ewu/features/grammar/data/grammar_repository.dart';
import 'package:nhom4_ewu/features/grammar/presentation/practice_screen.dart';
import 'package:nhom4_ewu/features/grammar/providers/grammar_providers.dart';
import 'package:nhom4_ewu/features/progress/domain/streak.dart';
import 'package:nhom4_ewu/features/progress/providers/dashboard_providers.dart';

/// Records attempts instead of calling Supabase; throws when [fail] is set.
class _FakeRepo implements GrammarRepository {
  final saved = <({String exerciseId, String answer, bool isCorrect})>[];
  var fail = false;

  @override
  Future<void> recordAttempt({
    required String exerciseId,
    required String answer,
    required bool isCorrect,
    required int durationMs,
  }) async {
    if (fail) throw Exception('offline');
    saved.add((exerciseId: exerciseId, answer: answer, isCorrect: isCorrect));
  }

  /// Khi [fail], máy chủ giả này không ghi gì, nên hỏi lại thì luôn là "chưa ghi".
  @override
  Future<bool> wasAttemptSaved({
    required String exerciseId,
    required String answer,
    required int durationMs,
  }) async =>
      false;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

GrammarExercise _ex(String id, String type, String prompt, Map<String, dynamic> payload) =>
    GrammarExercise(id: id, type: type, prompt: prompt, payload: payload);

final _fill = _ex('e1', 'fill_blank', 'She ___ (go) to school.', {
  'accepted': ['goes'],
  'explanation': 'Ngôi thứ ba số ít thêm -es.',
});
final _reorder = _ex('e2', 'reorder', 'Sắp xếp thành câu đúng', {
  'tokens': ['coffee', 'I', 'drink'],
  'accepted': ['I drink coffee'],
  'explanation': 'S + V + O.',
});
final _choice = _ex('e3', 'multiple_choice', '___ your brother play football?', {
  'options': ['Do', 'Does', 'Is'],
  'accepted': ['Does'],
  'explanation': 'Ngôi thứ ba số ít dùng Does.',
});

Future<_FakeRepo> _pump(WidgetTester tester, List<GrammarExercise> exercises) async {
  final repo = _FakeRepo();
  await tester.pumpWidget(ProviderScope(
    overrides: [
      lessonExercisesProvider.overrideWith((ref, id) async => exercises),
      grammarRepositoryProvider.overrideWithValue(repo),
      grammarLessonsProvider.overrideWith((ref) async => const []),
      dashboardProvider.overrideWith((ref) async => Dashboard(stats: const [], masteredCount: 0, today: DateTime.utc(2026, 12, 16))),
    ],
    child: const MaterialApp(home: PracticeScreen(lessonId: 'l1')),
  ));
  await tester.pumpAndSettle();
  return repo;
}

/// 360 x 640 dp, the small phone the app must fit.
void _smallScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 1920);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

void main() {
  testWidgets('wrong answer shows the correct one and the explanation, then the result', (tester) async {
    _smallScreen(tester);
    final repo = await _pump(tester, [_fill, _reorder, _choice]);

    // 1. Fill in the blank, wrong on purpose.
    expect(find.text('1/3'), findsOneWidget);
    expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Kiểm tra')).onPressed, isNull);
    await tester.enterText(find.byType(TextField), 'go');
    await tester.pump();
    await tester.tap(find.text('Kiểm tra'));
    await tester.pumpAndSettle();
    expect(find.text('Chưa đúng'), findsOneWidget);
    expect(find.text('Bạn trả lời: go'), findsOneWidget);
    expect(find.textContaining('goes', findRichText: true), findsOneWidget);
    expect(find.text('Ngôi thứ ba số ít thêm -es.'), findsOneWidget);
    expect(repo.saved.single, (exerciseId: 'e1', answer: 'go', isCorrect: false));

    // 2. Reorder by tapping, reset, then tapping again in the right order.
    await tester.tap(find.text('Câu tiếp'));
    await tester.pumpAndSettle();
    expect(find.text('Chạm hoặc kéo các từ vào đây'), findsOneWidget);
    await tester.tap(find.text('drink'));
    await tester.pump();
    await tester.tap(find.text('Đặt lại'));
    await tester.pump();
    for (final word in ['I', 'drink', 'coffee']) {
      await tester.tap(find.text(word));
      await tester.pump();
    }
    await tester.tap(find.text('Kiểm tra'));
    await tester.pumpAndSettle();
    expect(find.text('Chính xác!'), findsOneWidget);
    expect(find.text('S + V + O.'), findsNothing); // explanation only when wrong

    // 3. Multiple choice, right.
    await tester.tap(find.text('Câu tiếp'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Does'));
    await tester.pump();
    await tester.tap(find.text('Kiểm tra'));
    await tester.pumpAndSettle();
    expect(find.text('Chính xác!'), findsOneWidget);

    await tester.tap(find.text('Xem kết quả'));
    await tester.pumpAndSettle();
    expect(find.text('Đúng 2/3 câu'), findsOneWidget);
    expect(find.textContaining('Thời gian:'), findsOneWidget);
    expect(repo.saved.map((s) => s.isCorrect), [false, true, true]);
    expect(repo.saved[1].answer, 'I drink coffee');

    await tester.tap(find.text('Làm lại'));
    await tester.pumpAndSettle();
    expect(find.text('1/3'), findsOneWidget);
  });

  testWidgets('drag a word into the answer line and before another word', (tester) async {
    await _pump(tester, [_reorder]);

    await tester.tap(find.text('coffee')); // answer: coffee
    await tester.pump();
    await tester.drag(find.text('drink'), tester.getCenter(find.text('coffee')) - tester.getCenter(find.text('drink')));
    await tester.pumpAndSettle(); // answer: drink coffee
    await tester.drag(find.text('I'), tester.getCenter(find.text('drink')) - tester.getCenter(find.text('I')));
    await tester.pumpAndSettle(); // answer: I drink coffee

    await tester.tap(find.text('Kiểm tra'));
    await tester.pumpAndSettle();
    expect(find.text('Chính xác!'), findsOneWidget);
  });

  testWidgets('a failed save keeps the answer so the user can retry', (tester) async {
    final repo = await _pump(tester, [_fill]);
    repo.fail = true;

    await tester.enterText(find.byType(TextField), 'goes');
    await tester.pump();
    await tester.tap(find.text('Kiểm tra'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Chưa lưu được'), findsOneWidget);
    expect(find.text('Chính xác!'), findsNothing);

    repo.fail = false;
    await tester.tap(find.text('Thử lại'));
    await tester.pumpAndSettle();
    expect(find.text('Chính xác!'), findsOneWidget);
    expect(repo.saved, hasLength(1));
  });

  testWidgets('a long reorder sentence wraps on a 360 dp screen', (tester) async {
    _smallScreen(tester);
    final long = _ex('e9', 'reorder', 'Sắp xếp thành câu đúng', {
      'tokens': ['expensive', 'This', 'than', 'phone', 'more', 'is', 'that', 'one', 'considerably', 'nowadays'],
      'accepted': ['x'],
    });
    await _pump(tester, [long]);
    for (final w in ['This', 'phone', 'is', 'considerably', 'more', 'expensive', 'than', 'that', 'one', 'nowadays']) {
      await tester.tap(find.text(w));
      await tester.pump();
    }
    expect(tester.takeException(), isNull); // no RenderFlex overflow
    expect(find.text('Kiểm tra'), findsOneWidget);
  });
}
