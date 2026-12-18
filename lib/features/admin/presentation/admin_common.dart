import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../data/admin_repository.dart';
import '../providers/admin_providers.dart';

/// Hỏi lại trước khi xóa. Trả về true khi người dùng bấm "Xóa".
Future<bool> confirmDelete(BuildContext context, {required String title, required String message}) async {
  final bool? agreed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      icon: const Icon(Icons.warning_amber_rounded),
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Hủy')),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: Theme.of(dialogContext).colorScheme.error,
            foregroundColor: Theme.of(dialogContext).colorScheme.onError,
          ),
          onPressed: () => Navigator.pop(dialogContext, true),
          child: const Text('Xóa'),
        ),
      ],
    ),
  );
  // Bấm "Hủy" thì nhận false, bấm ra ngoài hộp thoại thì nhận null. Cả hai đều là không xóa.
  return agreed == true;
}

/// Hỏi lại rồi chạy [delete]; báo kết quả bằng SnackBar và tải lại nội dung ở mọi màn.
Future<void> deleteWithConfirm(
  BuildContext context,
  WidgetRef ref, {
  required String title,
  required String message,
  required String doneText,
  required Future<void> Function(AdminRepository repository) delete,
}) async {
  if (!await confirmDelete(context, title: title, message: message) || !context.mounted) return;

  // Lấy sẵn trước khi chờ mạng, phòng khi người dùng rời màn hình trong lúc đang xóa.
  final messenger = ScaffoldMessenger.of(context);
  final container = ProviderScope.containerOf(context, listen: false);
  final repository = ref.read(adminRepositoryProvider);
  try {
    await delete(repository);
  } catch (error) {
    messenger.showSnackBar(SnackBar(content: Text('Chưa xóa được: ${adminErrorMessage(error)}')));
    return;
  }
  refreshAfterContentChange(container);
  messenger.showSnackBar(SnackBar(content: Text(doneText)));
}

/// Luồng "Lưu" chung của các form quản trị: kiểm tra ô nhập, khóa nút, gửi, báo lỗi hoặc quay lại.
mixin AdminFormState<T extends ConsumerStatefulWidget> on ConsumerState<T> {
  final formKey = GlobalKey<FormState>();
  bool saving = false;
  String? error;

  /// [extraCheck] trả về câu lỗi khi dữ liệu sai mà validator của từng ô không bắt được (vd payload câu hỏi).
  Future<void> runSave({
    required Future<void> Function(AdminRepository repository) save,
    required String doneText,
    String? Function()? extraCheck,
  }) async {
    if (saving || !formKey.currentState!.validate()) return;
    final problem = extraCheck?.call();
    if (problem != null) {
      setState(() => error = problem);
      return;
    }
    setState(() {
      saving = true;
      error = null;
    });

    // Lấy sẵn trước khi chờ mạng, phòng khi người dùng bấm Quay lại trong lúc đang lưu.
    final container = ProviderScope.containerOf(context, listen: false);
    final repository = ref.read(adminRepositoryProvider);
    try {
      await save(repository);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        saving = false;
        error = adminErrorMessage(e);
      });
      return;
    }

    // Lưu xong: luôn tải lại nội dung ở mọi màn, kể cả khi màn hình này đã đóng.
    refreshAfterContentChange(container);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(doneText)));
    Navigator.of(context).pop();
  }
}

/// Dòng báo lỗi màu đỏ dưới form.
class FormErrorText extends StatelessWidget {
  const FormErrorText(this.error, {super.key});

  final String? error;

  @override
  Widget build(BuildContext context) {
    if (error == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Text(
        error!,
        style: TextStyle(color: Theme.of(context).colorScheme.error),
        semanticsLabel: 'Lỗi: $error',
      ),
    );
  }
}
