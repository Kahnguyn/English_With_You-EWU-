import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nhom4_ewu/features/grammar/data/grammar_repository.dart';
import 'package:nhom4_ewu/features/grammar/presentation/grammar_screen.dart';
import 'package:nhom4_ewu/features/grammar/presentation/lesson_screen.dart';
import 'package:nhom4_ewu/features/grammar/providers/grammar_providers.dart';

const _lessons = [
  GrammarLesson(
    id: 'l1',
    title: 'Present Simple – Hiện tại đơn',
    level: 'A1',
    summary: 'Thói quen và sự thật hiển nhiên',
    content: '## Cách dùng\n- Thói quen: *I drink coffee.*\n\nNgôi thứ ba thêm -s.',
    exerciseCount: 8,
    doneCount: 8,
    correctCount: 6,
  ),
  GrammarLesson(id: 'l2', title: 'Past Simple – Quá khứ đơn', level: 'A2', content: 'x', exerciseCount: 8),
];

Future<void> _pump(WidgetTester tester, Widget screen, Future<List<GrammarLesson>> Function() load) async {
  await tester.pumpWidget(ProviderScope(
    overrides: [grammarLessonsProvider.overrideWith((ref) => load())],
    child: MaterialApp(home: screen),
  ));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('list shows level and progress of each lesson', (tester) async {
    await _pump(tester, const GrammarScreen(), () async => _lessons);
    expect(find.text('A1'), findsOneWidget);
    expect(find.text('Đã làm 8/8 câu · đúng 6'), findsOneWidget);
    expect(find.text('Chưa làm · 8 câu'), findsOneWidget);
    expect(find.byIcon(Icons.check_circle), findsOneWidget);
  });

  testWidgets('empty list', (tester) async {
    await _pump(tester, const GrammarScreen(), () async => const []);
    expect(find.text('Chưa có bài ngữ pháp nào.'), findsOneWidget);
  });

  testWidgets('network error offers a retry', (tester) async {
    await _pump(tester, const GrammarScreen(), () async => throw Exception('offline'));
    expect(find.text('Thử lại'), findsOneWidget);
  });

  testWidgets('lesson shows the theory and the practice button', (tester) async {
    await _pump(tester, const LessonScreen(lessonId: 'l1'), () async => _lessons);
    expect(find.text('Present Simple – Hiện tại đơn'), findsOneWidget);
    expect(find.text('Cách dùng'), findsOneWidget);
    expect(find.textContaining('I drink coffee.', findRichText: true), findsOneWidget);
    expect(find.text('Làm lại bài tập'), findsOneWidget);
  });

  testWidgets('unknown lesson id', (tester) async {
    await _pump(tester, const LessonScreen(lessonId: 'nope'), () async => _lessons);
    expect(find.text('Không tìm thấy bài này.'), findsOneWidget);
  });
}
