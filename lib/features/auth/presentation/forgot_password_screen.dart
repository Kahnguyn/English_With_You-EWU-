import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../data/auth_repository.dart';
import 'auth_form.dart';

/// Two steps: send a 6-digit code to the email, then enter the code and a new password.
class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  ConsumerState<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> with AuthFormState {
  final _email = TextEditingController();
  final _code = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _codeSent = false;
  bool _verified = false;

  @override
  void dispose() {
    for (final c in [_email, _code, _password, _confirm]) {
      c.dispose();
    }
    super.dispose();
  }

  void _sendCode() => submit(() async {
        await ref.read(authRepositoryProvider).sendResetCode(_email.text.trim());
        if (mounted) setState(() => _codeSent = true);
      });

  void _reset() => submit(() async {
        final repo = ref.read(authRepositoryProvider);
        // A code works only once: if the password step failed before, don't send the code again.
        if (!_verified) {
          await repo.verifyResetCode(email: _email.text.trim(), code: _code.text.trim());
          _verified = true;
        }
        await repo.changePassword(_password.text);
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Đã đổi mật khẩu.')));
        context.go('/today'); // the code signed the user in
      });

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      title: 'Quên mật khẩu',
      formKey: formKey,
      error: error,
      children: _codeSent
          ? [
              Text('Đã gửi mã 6 số tới ${_email.text.trim()}. Mã có hiệu lực trong 1 giờ.'),
              TextFormField(
                controller: _code,
                decoration: const InputDecoration(labelText: 'Mã xác nhận', border: OutlineInputBorder()),
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.next,
                maxLength: 6,
                validator: validateCode,
              ),
              PasswordField(controller: _password, label: 'Mật khẩu mới', isNew: true),
              PasswordField(
                controller: _confirm,
                label: 'Nhập lại mật khẩu mới',
                validator: validateConfirm(_password),
                isNew: true,
                onSubmitted: _reset,
              ),
              SubmitButton(label: 'Đổi mật khẩu', busy: busy, onPressed: _reset),
              if (!_verified)
                TextButton(
                  onPressed: busy ? null : () => setState(() => _codeSent = false),
                  child: const Text('Không nhận được mã? Gửi lại'),
                ),
            ]
          : [
              const Text('Nhập email đã đăng ký, chúng tôi sẽ gửi mã 6 số để đặt lại mật khẩu.'),
              EmailField(controller: _email, onSubmitted: _sendCode),
              SubmitButton(label: 'Gửi mã', busy: busy, onPressed: _sendCode),
            ],
    );
  }
}
