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

  Future<void> _delete(BuildContext context, WidgetRef ref, Word word) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Xóa thẻ?'),
        content: Text('Thẻ "${word.term}" và lịch sử ôn của nó sẽ bị xóa, không khôi phục được.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Hủy')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Xóa')),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(flashcardRepositoryProvider).deleteWord(word.id);
      refreshAfterCardChange(ref);
      messenger.showSnackBar(SnackBar(content: Text('Đã xóa "${word.term}"')));
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('Chưa xóa được: ${flashcardErrorMessage(e)}')));
    }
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
