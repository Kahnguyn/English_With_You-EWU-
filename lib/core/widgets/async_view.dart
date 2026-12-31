import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../utils/server_error.dart';

/// Shows the 4 states every data screen needs: loading, error (with retry), empty, data.
class AsyncView<T> extends StatelessWidget {
  const AsyncView({
    super.key,
    required this.value,
    required this.builder,
    this.isEmpty,
    this.emptyText = 'Chưa có dữ liệu',
    this.onRetry,
  });

  final AsyncValue<T> value;
  final Widget Function(T data) builder;
  final bool Function(T data)? isEmpty;
  final String emptyText;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return value.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => _Message(
        icon: isServerError(error) ? Icons.cloud_off : Icons.wifi_off,
        text: isServerError(error)
            ? 'Không tải được dữ liệu. Máy chủ đang bị lỗi, thử lại sau.'
            : 'Không tải được dữ liệu. Kiểm tra kết nối mạng rồi thử lại.',
        action: onRetry == null
            ? null
            : FilledButton(onPressed: onRetry, child: const Text('Thử lại')),
      ),
      data: (data) => (isEmpty?.call(data) ?? false)
          ? _Message(icon: Icons.inbox_outlined, text: emptyText)
          : builder(data),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.icon, required this.text, this.action});

  final IconData icon;
  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: Theme.of(context).colorScheme.outline),
            const SizedBox(height: 12),
            Text(text, textAlign: TextAlign.center),
            if (action != null) ...[const SizedBox(height: 16), action!],
          ],
        ),
      ),
    );
  }
}

/// Dùng khi người dùng kéo màn hình xuống để tải lại: chờ [reload] tải xong rồi mới cho vòng xoay biến mất.
///
/// Nếu tải lại bị lỗi (ví dụ mất mạng) thì hàm này bỏ qua lỗi, vì [AsyncView] đã hiện câu báo lỗi
/// và nút "Thử lại" rồi. Không bỏ qua thì Debug Console sẽ in ra "Unhandled Exception".
Future<void> waitForReload(Future<Object?> reload) async {
  try {
    await reload;
  } catch (error) {
    debugPrint('Tải lại bị lỗi: $error');
  }
}
