import 'package:material_ui/material_ui.dart';

import '../data/auth_repository.dart';

/// Same as `minimum_password_length` in supabase/config.jsonc (set it on the dashboard too).
const minPasswordLength = 8;

final _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
final _codePattern = RegExp(r'^\d{6}$');

String? validateEmail(String? v) => _emailPattern.hasMatch(v?.trim() ?? '') ? null : 'Email không hợp lệ';

String? validatePassword(String? v) =>
    (v ?? '').length >= minPasswordLength ? null : 'Mật khẩu cần ít nhất $minPasswordLength ký tự';

String? validateRequired(String? v) => (v ?? '').trim().isEmpty ? 'Không được để trống' : null;

String? validateCode(String? v) => _codePattern.hasMatch(v?.trim() ?? '') ? null : 'Mã gồm 6 chữ số';

/// Validator for the "nhập lại mật khẩu" field; reads the first field when it runs.
FormFieldValidator<String> validateConfirm(TextEditingController password) =>
    (v) => v == password.text ? null : 'Mật khẩu nhập lại không khớp';

/// Form state shared by the auth screens: validates, shows a spinner, and turns errors into Vietnamese.
mixin AuthFormState<T extends StatefulWidget> on State<T> {
  final formKey = GlobalKey<FormState>();
  bool busy = false;
  String? error;

  Future<void> submit(Future<void> Function() action) async {
    if (busy || !formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus(); // close the keyboard so the error below the button stays visible
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await action();
    } catch (e) {
      if (mounted) setState(() => error = authErrorMessage(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }
}

/// Centered, scrollable, width-limited layout so the forms look right on small and large screens.
class AuthScaffold extends StatelessWidget {
  const AuthScaffold({
    super.key,
    required this.title,
    required this.formKey,
    required this.children,
    this.error,
  });

  final String title;
  final GlobalKey<FormState> formKey;
  final List<Widget> children;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Form(
                key: formKey,
                // Lets the password manager fill and offer to save the email + password together.
                child: AutofillGroup(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final child in children) ...[
                        child,
                        const SizedBox(height: 16),
                        // Right under the button the user just pressed, and read out by screen readers.
                        if (child is SubmitButton && error != null) ...[
                          Semantics(
                            liveRegion: true,
                            child: Text(error!, style: TextStyle(color: theme.colorScheme.error), textAlign: TextAlign.center),
                          ),
                          const SizedBox(height: 16),
                        ],
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Main button of a form; shows a spinner and ignores taps while [busy].
class SubmitButton extends StatelessWidget {
  const SubmitButton({super.key, required this.label, required this.busy, required this.onPressed});

  final String label;
  final bool busy;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      onPressed: busy ? null : onPressed,
      child: busy
          ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2))
          : Text(label),
    );
  }
}

/// Keyboard key of a form field: "next" moves on, "done" submits the form when this is the last field.
TextInputAction _inputAction(VoidCallback? onSubmitted) =>
    onSubmitted == null ? TextInputAction.next : TextInputAction.done;

class EmailField extends StatelessWidget {
  const EmailField({super.key, required this.controller, this.onSubmitted});

  final TextEditingController controller;

  /// Set on the last field of a form: the keyboard's "done" key then submits.
  final VoidCallback? onSubmitted;

  @override
  Widget build(BuildContext context) => TextFormField(
        controller: controller,
        decoration: const InputDecoration(labelText: 'Email', border: OutlineInputBorder()),
        keyboardType: TextInputType.emailAddress,
        autofillHints: const [AutofillHints.email],
        textInputAction: _inputAction(onSubmitted),
        onFieldSubmitted: onSubmitted == null ? null : (_) => onSubmitted!(),
        validator: validateEmail,
      );
}

class PasswordField extends StatefulWidget {
  const PasswordField({
    super.key,
    required this.controller,
    this.label = 'Mật khẩu',
    this.validator = validatePassword,
    this.isNew = false,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final String label;
  final FormFieldValidator<String> validator;

  /// True when the user is choosing a password (sign up, reset), so the password manager offers to save it.
  final bool isNew;

  /// Set on the last field of a form: the keyboard's "done" key then submits.
  final VoidCallback? onSubmitted;

  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  bool _hidden = true;

  @override
  Widget build(BuildContext context) => TextFormField(
        controller: widget.controller,
        decoration: InputDecoration(
          labelText: widget.label,
          border: const OutlineInputBorder(),
          suffixIcon: IconButton(
            icon: Icon(_hidden ? Icons.visibility_outlined : Icons.visibility_off_outlined),
            tooltip: _hidden ? 'Hiện mật khẩu' : 'Ẩn mật khẩu',
            onPressed: () => setState(() => _hidden = !_hidden),
          ),
        ),
        obscureText: _hidden,
        autofillHints: [widget.isNew ? AutofillHints.newPassword : AutofillHints.password],
        textInputAction: _inputAction(widget.onSubmitted),
        onFieldSubmitted: widget.onSubmitted == null ? null : (_) => widget.onSubmitted!(),
        validator: widget.validator,
      );
}
