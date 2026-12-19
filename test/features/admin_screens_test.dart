import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nhom4_ewu/features/admin/data/admin_repository.dart';
import 'package:nhom4_ewu/features/admin/presentation/admin_grammar_screens.dart';
import 'package:nhom4_ewu/features/admin/presentation/admin_reading_screens.dart';
import 'package:nhom4_ewu/features/admin/presentation/admin_vocabulary_screens.dart';
import 'package:nhom4_ewu/features/admin/providers/admin_providers.dart';
import 'package:nhom4_ewu/features/auth/presentation/auth_form.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Ghi lại các lệnh ghi; [failWith] giả lập máy chủ từ chối.
class _FakeAdminRepo implements AdminRepository {
  final deleted = <String>[];
  final saved = <Map<String, Object?>>[];
  Object? failWith;

  @override
  Future<void> deleteWord(String id) async {
    if (failWith != null) throw failWith!;
    deleted.add(id);
  }

  @override
  Future<void> saveWord(String? id, String deckId, Map<String, Object?> fields) async {
    if (failWith != null) throw failWith!;
    saved.add({...fields, 'id': id, 'deck_id': deckId});
  }

  @override
  Future<void> saveExercise(String? id, String lessonId, Map<String, Object?> fields) async {
    if (failWith != null) throw failWith!;
    saved.add({...fields, 'id': id, 'lesson_id': lessonId});
  }

  @override
  Future<void> saveReading(String? id, Map<String, Object?> fields) async {
    if (failWith != null) throw failWith!;
    saved.add({...fields, 'id': id});
  }

  @override
  Future<void> deleteReading(String id) async {
    if (failWith != null) throw failWith!;
    deleted.add(id);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

const _words = [
  AdminWord(id: 'w1', deckId: 'd1', term: 'breakfast', meaningVi: 'bữa sáng', partOfSpeech: 'noun'),
  AdminWord(id: 'w2', deckId: 'd1', term: 'commute', meaningVi: 'đi lại hằng ngày', partOfSpeech: 'verb'),
  AdminWord(id: 'w3', deckId: 'd1', term: 'laundry', meaningVi: 'việc giặt giũ'),
];

/// Màn [screen] nằm trên một trang khác để form `pop()` được sau khi lưu. Màn hình 360 px.
Future<void> _pump(WidgetTester tester, Widget screen, _FakeAdminRepo repo) async {
  tester.view.physicalSize = const Size(360, 740);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(ProviderScope(
    overrides: [
      adminRepositoryProvider.overrideWithValue(repo),
      adminDecksProvider.overrideWith((ref) async => const [AdminDeck(id: 'd1', title: 'Daily Life', wordCount: 3)]),
      adminWordsProvider.overrideWith((ref, deckId) async => _words),
      adminReadingsProvider.overrideWith((ref) async => const [
            AdminReading(id: 'r1', title: 'My Morning Routine', level: 'A1', content: 'One two.\n\nThree.', source: 'EWU tự viết', sortOrder: 1),
          ]),
    ],
    child: MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: TextButton(
              onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen)),
              child: const Text('mở'),
            ),
          ),
        ),
      ),
    ),
  ));
  await tester.tap(find.text('mở'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Danh sách từ: tìm theo từ hoặc nghĩa, không khớp thì báo', (tester) async {
    await _pump(tester, const AdminWordsScreen(deckId: 'd1'), _FakeAdminRepo());
    expect(find.text('Daily Life'), findsOneWidget);
    expect(find.byType(ListTile), findsNWidgets(3));

    await tester.enterText(find.byType(TextField), 'giặt');
    await tester.pump();
    expect(find.byType(ListTile), findsOneWidget);
    expect(find.text('laundry'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'zzz');
    await tester.pump();
    expect(find.text('Không có từ nào khớp "zzz"'), findsOneWidget);
  });

  testWidgets('Xóa từ: hộp thoại nói rõ mất tiến độ người học; Hủy thì không xóa, Xóa thì xóa', (tester) async {
    final repo = _FakeAdminRepo();
    await _pump(tester, const AdminWordsScreen(deckId: 'd1'), repo);

    await tester.tap(find.byTooltip('Xóa từ').first);
    await tester.pumpAndSettle();
    expect(find.textContaining('lịch sử ôn của MỌI người học'), findsOneWidget);
    await tester.tap(find.text('Hủy'));
    await tester.pumpAndSettle();
    expect(repo.deleted, isEmpty);

    await tester.tap(find.byTooltip('Xóa từ').first);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Xóa'));
    await tester.pumpAndSettle();
    expect(repo.deleted, ['w1']);
    expect(find.text('Đã xóa "breakfast"'), findsOneWidget);
  });

  testWidgets('Xóa từ bị RLS từ chối thì báo không có quyền', (tester) async {
    final repo = _FakeAdminRepo()..failWith = const PostgrestException(message: 'denied', code: '42501');
    await _pump(tester, const AdminWordsScreen(deckId: 'd1'), repo);
    await tester.tap(find.byTooltip('Xóa từ').first);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Xóa'));
    await tester.pumpAndSettle();
    expect(find.text('Chưa xóa được: Tài khoản này không có quyền sửa nội dung.'), findsOneWidget);
  });

  testWidgets('Thêm từ: bỏ trống ô bắt buộc thì báo lỗi; đủ thì lưu đúng cột', (tester) async {
    final repo = _FakeAdminRepo();
    await _pump(tester, const WordFormScreen(deckId: 'd1'), repo);

    await tester.tap(find.byType(SubmitButton));
    await tester.pumpAndSettle();
    expect(find.text('Nhập từ tiếng Anh'), findsOneWidget);
    expect(find.text('Nhập nghĩa tiếng Việt'), findsOneWidget);
    expect(repo.saved, isEmpty);

    await tester.enterText(find.widgetWithText(TextFormField, 'Từ tiếng Anh *'), '  deadline ');
    await tester.enterText(find.widgetWithText(TextFormField, 'Nghĩa tiếng Việt *'), 'hạn chót');
    await tester.ensureVisible(find.byType(SubmitButton));
    await tester.tap(find.byType(SubmitButton));
    await tester.pumpAndSettle();
    expect(repo.saved.single, {
      'term': 'deadline',
      'meaning_vi': 'hạn chót',
      'part_of_speech': null,
      'phonetic': null,
      'definition_en': null,
      'example_en': null,
      'id': null,
      'deck_id': 'd1',
    });
    // Lưu xong thì đóng form.
    expect(find.text('mở'), findsOneWidget);
  });

  testWidgets('Câu trắc nghiệm: nhập phương án, chọn đáp án đúng, payload đúng dạng', (tester) async {
    final repo = _FakeAdminRepo();
    await _pump(tester, const ExerciseFormScreen(lessonId: 'l1', nextSortOrder: 9), repo);

    await tester.tap(find.text('Điền từ'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Trắc nghiệm').last);
    await tester.pumpAndSettle();

    await tester.enterText(find.widgetWithText(TextFormField, 'Đề bài *'), '___ your brother play football?');
    await tester.enterText(find.widgetWithText(TextFormField, 'Phương án * (mỗi dòng một phương án)'), 'Do\nDoes\nIs');
    await tester.pump();

    // Chưa chọn đáp án đúng thì không lưu.
    await tester.ensureVisible(find.byType(SubmitButton));
    await tester.tap(find.byType(SubmitButton));
    await tester.pumpAndSettle();
    expect(find.text('Cần ít nhất một đáp án đúng'), findsOneWidget);
    expect(repo.saved, isEmpty);

    await tester.ensureVisible(find.widgetWithText(ChoiceChip, 'Does'));
    await tester.tap(find.widgetWithText(ChoiceChip, 'Does'));
    await tester.pump();
    await tester.ensureVisible(find.byType(SubmitButton));
    await tester.tap(find.byType(SubmitButton));
    await tester.pumpAndSettle();
    expect(repo.saved.single, {
      'type': 'multiple_choice',
      'prompt': '___ your brother play football?',
      'payload': {
        'options': ['Do', 'Does', 'Is'],
        'accepted': ['Does'],
        'explanation': '',
      },
      'sort_order': 9,
      'id': null,
      'lesson_id': 'l1',
    });
  });

  testWidgets('Câu điền từ thiếu chỗ trống ___ thì báo lỗi, không lưu', (tester) async {
    final repo = _FakeAdminRepo();
    await _pump(tester, const ExerciseFormScreen(lessonId: 'l1'), repo);
    await tester.enterText(find.widgetWithText(TextFormField, 'Đề bài *'), 'She goes to school.');
    await tester.enterText(find.widgetWithText(TextFormField, 'Đáp án chấp nhận * (mỗi dòng một đáp án)'), 'goes');
    await tester.ensureVisible(find.byType(SubmitButton));
    await tester.tap(find.byType(SubmitButton));
    await tester.pumpAndSettle();
    expect(find.text('Đề bài điền từ phải có chỗ trống ___'), findsOneWidget);
    expect(repo.saved, isEmpty);
  });

  testWidgets('Câu sắp xếp: tự tách và trộn mảnh từ từ câu đúng', (tester) async {
    final repo = _FakeAdminRepo();
    await _pump(tester, const ExerciseFormScreen(lessonId: 'l1'), repo);
    await tester.tap(find.text('Điền từ'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sắp xếp câu').last);
    await tester.pumpAndSettle();
    expect(find.text('Sắp xếp thành câu đúng'), findsOneWidget); // đề bài tự điền

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Câu đúng * (mỗi dòng một cách sắp xếp đúng)'),
      'I drink coffee every morning',
    );
    await tester.pump();
    expect(find.byType(Chip), findsNWidgets(5));

    await tester.ensureVisible(find.byType(SubmitButton));
    await tester.tap(find.byType(SubmitButton));
    await tester.pumpAndSettle();
    final payload = repo.saved.single['payload'] as Map<String, dynamic>;
    expect(payload['accepted'], ['I drink coffee every morning']);
    expect(([...payload['tokens'] as List<String>]..sort()), ['I', 'coffee', 'drink', 'every', 'morning']);
    expect((payload['tokens'] as List<String>).join(' '), isNot('I drink coffee every morning'));
  });

  testWidgets('Bài đọc: danh sách hiện số đoạn; xóa nói rõ thẻ người học vẫn giữ', (tester) async {
    final repo = _FakeAdminRepo();
    await _pump(tester, const AdminReadingsScreen(), repo);
    expect(find.text('My Morning Routine'), findsOneWidget);
    expect(find.text('A1 · 2 đoạn · EWU tự viết'), findsOneWidget);

    await tester.tap(find.byTooltip('Xóa bài đọc'));
    await tester.pumpAndSettle();
    expect(find.textContaining('vẫn giữ nguyên trong "Thẻ của tôi"'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Xóa'));
    await tester.pumpAndSettle();
    expect(repo.deleted, ['r1']);
  });

  testWidgets('Thêm bài đọc: bỏ trống báo lỗi; đủ thì lưu đúng cột, đếm đoạn và từ', (tester) async {
    final repo = _FakeAdminRepo();
    await _pump(tester, const ReadingFormScreen(nextSortOrder: 5), repo);

    await tester.tap(find.byType(SubmitButton));
    await tester.pumpAndSettle();
    expect(find.text('Nhập tên bài'), findsOneWidget);
    expect(find.text('Nhập nội dung'), findsOneWidget);
    expect(repo.saved, isEmpty);

    await tester.enterText(find.widgetWithText(TextFormField, 'Tên bài *'), ' At the Beach ');
    await tester.enterText(find.widgetWithText(TextFormField, 'Nội dung *'), 'I swim in the sea.\n\nIt is fun.');
    await tester.pump();
    expect(find.text('2 đoạn · 8 từ'), findsOneWidget);

    await tester.ensureVisible(find.byType(SubmitButton));
    await tester.tap(find.byType(SubmitButton));
    await tester.pumpAndSettle();
    expect(repo.saved.single, {
      'title': 'At the Beach',
      'level': null,
      'source': 'EWU tự viết',
      'content': 'I swim in the sea.\n\nIt is fun.',
      'sort_order': 5,
      'id': null,
    });
  });
}
