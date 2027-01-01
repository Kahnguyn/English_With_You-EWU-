// Chạy với Supabase TRÊN MÁY: đọc mã trong hộp thư giả (Mailpit, cổng 54324).
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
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

Future<String> readCode(WidgetTester tester, String email) async {
  const mail = 'http://127.0.0.1:54324/api/v1';
  for (var i = 0; i < 50; i++) {
    final list = jsonDecode((await http.get(Uri.parse('$mail/search?query=to:$email'))).body) as Map<String, dynamic>;
    for (final m in list['messages'] as List) {
      final full = (await http.get(Uri.parse('$mail/message/${m['ID']}'))).body;
      final text = jsonDecode(full)['Text'] as String;
      final code = RegExp(r'(?<!\d)\d{6}(?!\d)').firstMatch(text);
      if (code != null) return code.group(0)!;
    }
    await tester.pump(const Duration(milliseconds: 300));
  }
  fail('không thấy email có mã 6 số');
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('quên mật khẩu: nhận mã 6 số và đăng nhập bằng mật khẩu mới', (tester) async {
    expect(supabaseUrl, startsWith('http://127.0.0.1'), reason: 'chỉ được chạy với Supabase trên máy');
    final email = 'reset-${DateTime.now().millisecondsSinceEpoch}@test.invalid';
    await app.main();
    await waitFor(tester, find.text('Quên mật khẩu?'));
    final auth = Supabase.instance.client.auth;
    await auth.signUp(email: email, password: 'mat-khau-cu-123');
    await auth.signOut();

    await waitFor(tester, find.text('Quên mật khẩu?'));
    await tester.tap(find.text('Quên mật khẩu?'));
    await waitFor(tester, find.text('Gửi mã'));
    await tester.enterText(find.byType(TextFormField), email);
    await tester.tap(find.text('Gửi mã'));
    await waitFor(tester, find.text('Đổi mật khẩu'));

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), await readCode(tester, email));
    await tester.enterText(fields.at(1), 'mat-khau-moi-456');
    await tester.enterText(fields.at(2), 'mat-khau-moi-456');
    await tester.ensureVisible(find.text('Đổi mật khẩu'));
    await tester.tap(find.text('Đổi mật khẩu'));
    await waitFor(tester, find.byType(NavigationBar));

    await auth.signOut();
    await auth.signInWithPassword(email: email, password: 'mat-khau-moi-456');
    expect(auth.currentSession, isNotNull);
    await auth.signOut();
  });
}
