import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../data/auth_repository.dart';
import 'auth_form.dart';

class SignUpScreen extends ConsumerStatefulWidget {
  const SignUpScreen({super.key});

  @override
  ConsumerState<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends ConsumerState<SignUpScreen> with AuthFormState {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();

  @override
  void dispose() {
    for (final c in [_name, _email, _password, _confirm]) {
      c.dispose();
    }
    super.dispose();
  }

  void _signUp() => submit(() async {
        final signedIn = await ref.read(authRepositoryProvider).signUp(
              email: _email.text.trim(),
              password: _password.text,
              displayName: _name.text.trim(),
            );
        // Signed in: the router opens the app. Otherwise the project requires email confirmation.
        if (!signedIn && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Đã tạo tài khoản. Mở email để xác nhận rồi đăng nhập.'),
          ));
          context.go('/login');
        }
      });

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      title: 'Đăng ký',
      formKey: formKey,
      error: error,
      children: [
        TextFormField(
          controller: _name,
          decoration: const InputDecoration(labelText: 'Tên hiển thị', border: OutlineInputBorder()),
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.next,
          autofillHints: const [AutofillHints.name],
          validator: validateRequired,
        ),
        EmailField(controller: _email),
        PasswordField(controller: _password, isNew: true),
        PasswordField(
          controller: _confirm,
          label: 'Nhập lại mật khẩu',
          validator: validateConfirm(_password),
          isNew: true,
          onSubmitted: _signUp,
        ),
        SubmitButton(label: 'Tạo tài khoản', busy: busy, onPressed: _signUp),
      ],
    );
  }
}
