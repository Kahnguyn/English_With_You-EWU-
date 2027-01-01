import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/utils/server_error.dart';
import '../../../core/widgets/async_view.dart';
import '../../auth/data/auth_repository.dart';
import '../../auth/presentation/auth_form.dart';
import '../../auth/providers/auth_providers.dart';
import '../../reminder/presentation/reminder_tile.dart';
import '../data/profile_repository.dart';
import '../providers/profile_provider.dart';

class AccountScreen extends ConsumerWidget {
  const AccountScreen({super.key});

  /// Mở hộp thoại sửa tên rồi lưu tên mới.
  Future<void> _editName(BuildContext context, WidgetRef ref, Profile profile) async {
    final String? newName = await showDialog<String>(
      context: context,
      builder: (BuildContext dialogContext) => _NameDialog(initial: profile.displayName),
    );

    // Bấm "Hủy" (null), không đổi gì, hoặc màn hình đã đóng thì thôi.
    if (newName == null || newName == profile.displayName || !context.mounted) {
      return;
    }

    // Lấy sẵn trước khi chờ mạng.
    final ProviderContainer container = ProviderScope.containerOf(context, listen: false);
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final ProfileRepository repository = ref.read(profileRepositoryProvider);

    try {
      await repository.updateDisplayName(profile.id, newName);
    } catch (error) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            isServerError(error)
                ? 'Không lưu được tên. Máy chủ báo lỗi, thử lại sau.'
                : 'Không lưu được tên. Kiểm tra mạng rồi thử lại.',
          ),
        ),
      );
      return;
    }
    container.invalidate(profileProvider);
  }

  Future<void> _signOut(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Đăng xuất?'),
        content: const Text('Bạn sẽ cần đăng nhập lại để tiếp tục học.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Hủy')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Đăng xuất')),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    try {
      await ref.read(authRepositoryProvider).signOut(); // the router then opens the login screen
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(authErrorMessage(e))));
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final email = ref.watch(sessionProvider)?.user.email ?? '';
    return Scaffold(
      appBar: AppBar(title: const Text('Tài khoản')),
      body: AsyncView<Profile?>(
        value: ref.watch(profileProvider),
        onRetry: () => ref.invalidate(profileProvider),
        isEmpty: (p) => p == null,
        builder: (profile) => ListView(
          children: [
            ListTile(
              leading: const Icon(Icons.badge_outlined),
              title: Text(profile!.displayName.isEmpty ? '(chưa đặt tên)' : profile.displayName),
              subtitle: const Text('Tên hiển thị'),
              trailing: const Icon(Icons.edit_outlined),
              onTap: () => _editName(context, ref, profile),
            ),
            ListTile(
              leading: const Icon(Icons.email_outlined),
              title: Text(email),
              subtitle: const Text('Email'),
            ),
            ListTile(
              leading: const Icon(Icons.verified_user_outlined),
              title: Text(profile.isAdmin ? 'Quản trị viên' : 'Người học'),
              subtitle: const Text('Vai trò'),
            ),
            const ReminderTile(),
            // Only a shortcut: the router and RLS are what block non-admins.
            if (profile.isAdmin)
              ListTile(
                leading: const Icon(Icons.admin_panel_settings_outlined),
                title: const Text('Quản trị nội dung'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.push('/admin'),
              ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.logout),
              title: const Text('Đăng xuất'),
              onTap: () => _signOut(context, ref),
            ),
          ],
        ),
      ),
    );
  }
}

class _NameDialog extends StatefulWidget {
  const _NameDialog({required this.initial});

  final String initial;

  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  late final _controller = TextEditingController(text: widget.initial);
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() {
    final String? error = validateRequired(_controller.text);
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    Navigator.pop(context, _controller.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Tên hiển thị'),
      content: TextField(
        controller: _controller,
        autofocus: true,
        maxLength: 40,
        decoration: InputDecoration(errorText: _error),
        onChanged: (_) {
          if (_error != null) setState(() => _error = null);
        },
        onSubmitted: (_) => _save(),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Hủy')),
        FilledButton(onPressed: _save, child: const Text('Lưu')),
      ],
    );
  }
}
