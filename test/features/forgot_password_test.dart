import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nhom4_ewu/features/auth/data/auth_repository.dart';
import 'package:nhom4_ewu/features/auth/presentation/forgot_password_screen.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class FakeAuth implements AuthRepository {
  int verified = 0;
  int changed = 0;
  bool failPasswordOnce = false;

  @override
  Future<void> sendResetCode(String email) async {}

  @override
  Future<void> verifyResetCode({required String email, required String code}) async => verified++;

  @override
  Future<void> changePassword(String newPassword) async {
    if (failPasswordOnce) {
      failPasswordOnce = false;
      throw const AuthException('same', code: 'same_password');
    }
    changed++;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<void> openCodeStep(WidgetTester tester, FakeAuth auth) async {
  final router = GoRouter(initialLocation: '/forgot', routes: [
    GoRoute(path: '/forgot', builder: (_, _) => const ForgotPasswordScreen()),
    GoRoute(path: '/today', builder: (_, _) => const Scaffold(body: Text('Màn hôm nay'))),
  ]);
  await tester.pumpWidget(ProviderScope(
    overrides: [authRepositoryProvider.overrideWithValue(auth)],
    child: MaterialApp.router(routerConfig: router),
  ));
  await tester.enterText(find.byType(TextFormField), 'an@example.com');
  await tester.tap(find.text('Gửi mã'));
  await tester.pumpAndSettle();
}

Future<void> submit(WidgetTester tester, {required String confirm}) async {
  await tester.enterText(find.byType(TextFormField).at(0), '123456');
  await tester.enterText(find.byType(TextFormField).at(1), 'matkhau123');
  await tester.enterText(find.byType(TextFormField).at(2), confirm);
  await tester.tap(find.text('Đổi mật khẩu'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('hai mật khẩu khác nhau thì không gửi gì', (tester) async {
    final auth = FakeAuth();
    await openCodeStep(tester, auth);
    await submit(tester, confirm: 'khac12345');
    expect(auth.verified, 0);
    expect(auth.changed, 0);
  });

  testWidgets('đổi mật khẩu lỗi rồi thử lại: không gửi mã lần hai', (tester) async {
    final auth = FakeAuth()..failPasswordOnce = true;
    await openCodeStep(tester, auth);
    await submit(tester, confirm: 'matkhau123');
    expect(find.text('Mật khẩu mới phải khác mật khẩu cũ.'), findsOneWidget);
    await submit(tester, confirm: 'matkhau123');
    expect(auth.verified, 1);
    expect(auth.changed, 1);
    expect(find.text('Màn hôm nay'), findsOneWidget);
  });
}
