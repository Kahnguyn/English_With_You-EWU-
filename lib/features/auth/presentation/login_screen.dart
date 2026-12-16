import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../data/auth_repository.dart';
import 'auth_form.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> with AuthFormState {
  final _email = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  // On success the router sees the new session and opens the app; nothing to do here.
  void _signIn() => submit(() => ref
      .read(authRepositoryProvider)
      .signIn(email: _email.text.trim(), password: _password.text));

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      title: 'Đăng nhập',
      formKey: formKey,
      error: error,
      children: [
        Text('English with you', style: Theme.of(context).textTheme.headlineSmall, textAlign: TextAlign.center),
        EmailField(controller: _email),
        // Only non-empty: older accounts may have shorter passwords, and the server checks the rest.
        PasswordField(controller: _password, validator: validateRequired, onSubmitted: _signIn),
        SubmitButton(label: 'Đăng nhập', busy: busy, onPressed: _signIn),
        TextButton(onPressed: () => context.push('/forgot-password'), child: const Text('Quên mật khẩu?')),
        TextButton(onPressed: () => context.push('/signup'), child: const Text('Chưa có tài khoản? Đăng ký')),
      ],
    );
  }
}
