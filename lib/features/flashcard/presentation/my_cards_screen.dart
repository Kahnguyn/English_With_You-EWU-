import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/tts/speaker.dart';
import '../../../core/widgets/async_view.dart';
import '../data/flashcard_repository.dart';
import '../providers/flashcard_providers.dart';

/// "Thẻ của tôi": the user's own cards, with edit and delete.
class MyCardsScreen extends ConsumerWidget {
  const MyCardsScreen({super.key});

  /// Hỏi lại rồi xóa thẻ [word].
  Future<void> _delete(BuildContext context, WidgetRef ref, Word word) async {
    final bool? userAgreed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text('Xóa thẻ?'),
          content: Text('Thẻ "${word.term}" và lịch sử ôn của nó sẽ bị xóa, không khôi phục được.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Hủy'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Xóa'),
            ),
          ],
        );
      },
    );

    // Bấm "Hủy" thì nhận false, bấm ra ngoài hộp thoại thì nhận null. Cả hai đều là không xóa.
    if (userAgreed != true || !context.mounted) {
      return;
    }

    // Lấy sẵn trước khi chờ mạng. Trước đây app dùng ref SAU khi chờ: nếu người dùng quay lại
    // trong lúc đang xóa thì thẻ đã xóa xong mà app lại báo "Chưa xóa được".
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final ProviderContainer container = ProviderScope.containerOf(context, listen: false);
    final FlashcardRepository repository = ref.read(flashcardRepositoryProvider);

    try {
      await repository.deleteWord(word.id);
    } catch (error) {
      messenger.showSnackBar(
        SnackBar(content: Text('Chưa xóa được: ${flashcardErrorMessage(error)}')),
      );
      return;
    }

    refreshAfterCardChange(container);
    messenger.showSnackBar(SnackBar(content: Text('Đã xóa "${word.term}"')));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final words = ref.watch(myWordsProvider);
    final hasWords = words.value?.isNotEmpty ?? false;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Thẻ của tôi'),
        actions: [
          if (hasWords)
            IconButton(
              icon: const Icon(Icons.school),
              tooltip: 'Ôn thẻ của tôi',
              onPressed: () => context.push('/review?deck=$myCardsDeckId'),
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/vocabulary/my-cards/edit'),
        icon: const Icon(Icons.add),
        label: const Text('Thêm thẻ'),
      ),
      body: AsyncView<List<Word>>(
        value: words,
        isEmpty: (list) => list.isEmpty,
        emptyText: 'Bạn chưa có thẻ nào.\nBấm "Thêm thẻ" để tạo thẻ đầu tiên.',
        onRetry: () => ref.invalidate(myWordsProvider),
        builder: (list) => ListView.separated(
          padding: const EdgeInsets.only(bottom: 88), // room for the button
          itemCount: list.length,
          separatorBuilder: (_, _) => const Divider(height: 1),
          itemBuilder: (context, i) {
            final word = list[i];
            return ListTile(
              title: Text(word.partOfSpeech == null ? word.term : '${word.term}  (${word.partOfSpeech})'),
              subtitle: Text(word.meaningVi ?? '', maxLines: 2, overflow: TextOverflow.ellipsis),
              onTap: () => context.push('/vocabulary/my-cards/edit', extra: word),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SpeakButton(text: word.term),
                  PopupMenuButton<String>(
                    tooltip: 'Tùy chọn',
                    onSelected: (action) => action == 'edit'
                        ? context.push('/vocabulary/my-cards/edit', extra: word)
                        : _delete(context, ref, word),
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'edit', child: Text('Sửa')),
                      PopupMenuItem(value: 'delete', child: Text('Xóa')),
                    ],
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
