import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nhom4_ewu/features/auth/data/auth_repository.dart';
import 'package:nhom4_ewu/features/auth/presentation/auth_form.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  test('email validator', () {
    expect(validateEmail('an@example.com'), isNull);
    expect(validateEmail('  an@example.com '), isNull);
    for (final bad in [null, '', 'an', 'an@', 'an@example', 'a n@example.com']) {
      expect(validateEmail(bad), isNotNull, reason: bad);
    }
  });

  test('password, code and confirm validators', () {
    expect(validatePassword('1234567'), isNotNull);
    expect(validatePassword('12345678'), isNull);
    expect(validateCode('123456'), isNull);
    expect(validateCode('12345'), isNotNull);
    expect(validateCode('12345a'), isNotNull);

    final password = TextEditingController(text: 'secret1');
    expect(validateConfirm(password)('secret1'), isNull);
    expect(validateConfirm(password)('secret2'), isNotNull);
  });

  testWidgets('password can be shown, form error sits under the button and is announced', (tester) async {
    final password = TextEditingController();
    await tester.pumpWidget(MaterialApp(
      home: AuthScaffold(
        title: 'Đăng nhập',
        formKey: GlobalKey<FormState>(),
        error: 'Email hoặc mật khẩu không đúng.',
        children: [
          PasswordField(controller: password, onSubmitted: () {}),
          SubmitButton(label: 'Đăng nhập', busy: false, onPressed: () {}),
          TextButton(onPressed: () {}, child: const Text('Quên mật khẩu?')),
        ],
      ),
    ));

    EditableText field() => tester.widget<EditableText>(find.byType(EditableText));
    expect(field().obscureText, isTrue);
    expect(field().autofillHints, [AutofillHints.password]);
    expect(field().textInputAction, TextInputAction.done);
    await tester.tap(find.byTooltip('Hiện mật khẩu'));
    await tester.pump();
    expect(field().obscureText, isFalse);

    final error = find.text('Email hoặc mật khẩu không đúng.');
    final errorTop = tester.getRect(error).top;
    expect(errorTop, greaterThan(tester.getRect(find.byType(SubmitButton)).bottom));
    expect(errorTop, lessThan(tester.getRect(find.text('Quên mật khẩu?')).top));
    expect(tester.getSemantics(error).flagsCollection.isLiveRegion, isTrue);
  });

  test('auth errors become Vietnamese messages', () {
    expect(authErrorMessage(const AuthException('x', code: 'invalid_credentials')), 'Email hoặc mật khẩu không đúng.');
    expect(authErrorMessage(const AuthException('x', code: 'user_already_exists')), 'Email này đã được đăng ký.');
    expect(authErrorMessage(const SocketException('offline')), contains('kết nối mạng'));
    expect(authErrorMessage(Exception('?')), 'Đã có lỗi xảy ra. Vui lòng thử lại.');
  });
}
