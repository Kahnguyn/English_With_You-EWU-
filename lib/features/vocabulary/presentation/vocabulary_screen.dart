import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/async_view.dart';
import '../../account/providers/profile_provider.dart';
import '../../flashcard/data/flashcard_repository.dart';
import '../../flashcard/providers/flashcard_providers.dart';

/// Tab "Từ vựng": shared decks and "Thẻ của tôi", each with word and due counts.
class VocabularyScreen extends ConsumerWidget {
  const VocabularyScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final decks = ref.watch(decksProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Từ vựng')),
      body: AsyncView<List<DeckSummary>>(
        value: decks,
        onRetry: () {
          reloadProfileIfFailed(ref);
          ref.invalidate(decksProvider);
        },
        builder: (list) {
          final due = totalDue(list);
          return RefreshIndicator(
            onRefresh: () {
              reloadProfileIfFailed(ref);
              return waitForReload(ref.refresh(decksProvider.future));
            },
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                FilledButton.icon(
                  onPressed: due == 0 ? null : () => context.push('/review'),
                  icon: const Icon(Icons.school),
                  label: Text(due == 0 ? 'Hôm nay hết thẻ cần ôn' : 'Ôn tất cả thẻ đến hạn ($due)'),
                ),
                const SizedBox(height: 16),
                for (final deck in list) _DeckTile(deck: deck),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _DeckTile extends ConsumerStatefulWidget {
  const _DeckTile({required this.deck});

  final DeckSummary deck;

  @override
  ConsumerState<_DeckTile> createState() => _DeckTileState();
}

class _DeckTileState extends ConsumerState<_DeckTile> {
  var _starting = false;

  /// Bấm "Học bộ này": tạo thẻ cho mọi từ trong bộ rồi mở màn hình ôn.
  Future<void> _start() async {
    setState(() {
      _starting = true;
    });

    // Lấy sẵn trước khi chờ mạng (xem giải thích ở hàm refreshAfterReview).
    final ProviderContainer container = ProviderScope.containerOf(context, listen: false);
    final FlashcardRepository repository = ref.read(flashcardRepositoryProvider);

    try {
      await repository.startDeck(widget.deck.id);
      container.invalidate(decksProvider);
      if (mounted) {
        context.push('/review?deck=${widget.deck.id}');
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(flashcardErrorMessage(error))),
        );
      }
    } finally {
      // "finally" luôn chạy, dù thành công hay lỗi: tắt vòng xoay trên nút.
      if (mounted) {
        setState(() {
          _starting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final deck = widget.deck;
    final theme = Theme.of(context);

    final Widget action;
    if (deck.isMine && deck.wordCount == 0) {
      action = FilledButton.tonal(
        onPressed: () => context.push('/vocabulary/my-cards/edit'),
        child: const Text('Tạo thẻ'),
      );
    } else if (!deck.isMine && deck.hasUnstartedWords) {
      action = FilledButton.tonal(
        onPressed: _starting ? null : _start,
        child: _starting
            ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
            : const Text('Học bộ này'),
      );
    } else {
      action = FilledButton.tonal(
        onPressed: deck.dueToday == 0 ? null : () => context.push('/review?deck=${deck.id}'),
        child: Text(deck.dueToday == 0 ? 'Đã ôn xong' : 'Ôn ngay'),
      );
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: deck.isMine ? () => context.push('/vocabulary/my-cards') : null,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(deck.isMine ? Icons.edit_note : Icons.style, color: theme.colorScheme.primary),
                  const SizedBox(width: 8),
                  Expanded(child: Text(deck.title, style: theme.textTheme.titleMedium)),
                  if (deck.level != null) Chip(label: Text(deck.level!), visualDensity: VisualDensity.compact),
                  if (deck.isMine) const Icon(Icons.chevron_right),
                ],
              ),
              if (deck.description != null) ...[
                const SizedBox(height: 4),
                Text(deck.description!, style: theme.textTheme.bodyMedium),
              ],
              const SizedBox(height: 12),
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 12,
                runSpacing: 8,
                children: [
                  Text(
                    '${deck.wordCount} từ · ${deck.dueToday} thẻ đến hạn',
                    style: theme.textTheme.bodySmall,
                  ),
                  action,
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
