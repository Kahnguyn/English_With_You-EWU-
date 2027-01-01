// Chạy với Supabase TRÊN MÁY (bài này tạo tài khoản và ghi dữ liệu), không dùng env.json của cloud.
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nhom4_ewu/core/supabase/supabase_setup.dart';
import 'package:nhom4_ewu/main.dart' as app;
import 'package:supabase_flutter/supabase_flutter.dart';

Future<void> waitFor(WidgetTester tester, Finder finder) async {
  for (var i = 0; i < 100 && finder.evaluate().isEmpty; i++) {
    await tester.pump(const Duration(milliseconds: 200));
  }
  expect(finder, findsWidgets);
  await tester.pump(const Duration(milliseconds: 600));
}

Future<void> tap(WidgetTester tester, Finder finder) async {
  await waitFor(tester, finder);
  await tester.ensureVisible(finder.first);
  await tester.pump(const Duration(milliseconds: 300));
  await tester.tap(finder.first);
  await tester.pump(const Duration(milliseconds: 600));
}

Finder tabLabel(String text) => find.descendant(of: find.byType(NavigationBar), matching: find.text(text));

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('đăng ký, ôn thẻ, làm bài ngữ pháp, đăng xuất, đăng nhập lại', (tester) async {
    expect(supabaseUrl, startsWith('http://127.0.0.1'), reason: 'chỉ được chạy với Supabase trên máy');
    final email = 'flow-${DateTime.now().millisecondsSinceEpoch}@test.invalid';
    const password = 'matkhau-thu-123';
    await app.main();

    // Đăng ký
    await tap(tester, find.text('Chưa có tài khoản? Đăng ký'));
    await waitFor(tester, find.text('Tạo tài khoản'));
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Người Thử');
    await tester.enterText(fields.at(1), email);
    await tester.enterText(fields.at(2), password);
    await tester.enterText(fields.at(3), password);
    await tap(tester, find.text('Tạo tài khoản'));
    await waitFor(tester, find.byType(NavigationBar));
    final db = Supabase.instance.client;

    // Học một bộ từ và chấm thẻ đầu tiên
    await tap(tester, tabLabel('Từ vựng'));
    await tap(tester, find.text('Học bộ này'));
    await tap(tester, find.text('Lật thẻ xem nghĩa'));
    await tap(tester, find.textContaining('Dễ'));
    await waitFor(tester, find.textContaining('2/'));
    final reviews = await db.from('review_logs').select('id');
    expect(reviews, hasLength(1), reason: 'một lần chấm thì ghi đúng một dòng');
    await tap(tester, find.byTooltip('Thoát'));

    // Làm một câu ngữ pháp
    await tap(tester, tabLabel('Ngữ pháp'));
    await tap(tester, find.byType(Card));
    await tap(tester, find.text('Làm bài tập'));
    await waitFor(tester, find.text('Kiểm tra'));
    if (find.byType(ChoiceChip).evaluate().isNotEmpty) {
      await tap(tester, find.byType(ChoiceChip));
    } else if (find.byType(TextField).evaluate().isNotEmpty) {
      await tester.enterText(find.byType(TextField), 'thử');
      await tester.pump();
    } else {
      await tap(tester, find.byType(ActionChip));
    }
    await tap(tester, find.text('Kiểm tra'));
    await waitFor(tester, find.text('Câu tiếp'));
    final attempts = await db.from('exercise_attempts').select('id');
    expect(attempts, hasLength(1), reason: 'một lần kiểm tra thì ghi đúng một dòng');
    await tap(tester, find.byTooltip('Thoát'));

    // Đăng xuất rồi đăng nhập lại
    await tap(tester, tabLabel('Tài khoản'));
    await tap(tester, find.widgetWithText(ListTile, 'Đăng xuất'));
    await tap(tester, find.widgetWithText(FilledButton, 'Đăng xuất'));
    await waitFor(tester, find.text('Quên mật khẩu?'));
    await tester.enterText(find.byType(TextFormField).at(0), email);
    await tester.enterText(find.byType(TextFormField).at(1), password);
    await tap(tester, find.widgetWithText(FilledButton, 'Đăng nhập'));
    await waitFor(tester, find.byType(NavigationBar));
    await db.auth.signOut();
  });
}
