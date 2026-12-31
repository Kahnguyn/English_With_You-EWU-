import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/async_view.dart';
import '../data/reading_repository.dart';
import '../domain/reading_text.dart';
import '../providers/reading_providers.dart';

/// Danh sách bài đọc theo trình độ. Vào từ tab Từ vựng.
class ReadingListScreen extends ConsumerWidget {
  const ReadingListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final passages = ref.watch(readingPassagesProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Bài đọc')),
      body: AsyncView<List<ReadingPassage>>(
        value: passages,
        onRetry: () => ref.invalidate(readingPassagesProvider),
        isEmpty: (list) => list.isEmpty,
        emptyText: 'Chưa có bài đọc nào.',
        builder: (list) => RefreshIndicator(
          onRefresh: () => waitForReload(ref.refresh(readingPassagesProvider.future)),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                'Đọc bài, chạm vào từ bạn chưa biết để thêm vào flashcard.',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 12),
              for (final ReadingPassage passage in list) _PassageTile(passage: passage),
            ],
          ),
        ),
      ),
    );
  }
}

class _PassageTile extends StatelessWidget {
  const _PassageTile({required this.passage});

  final ReadingPassage passage;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.push('/vocabulary/readings/${passage.id}'),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Icon(Icons.chrome_reader_mode, color: theme.colorScheme.primary),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(passage.title, style: theme.textTheme.titleMedium),
                    const SizedBox(height: 4),
                    Text('${countWords(passage.content)} từ', style: theme.textTheme.bodySmall),
                  ],
                ),
              ),
              if (passage.level != null) ...[
                const SizedBox(width: 8),
                Chip(label: Text(passage.level!), visualDensity: VisualDensity.compact),
              ],
              const Icon(Icons.chevron_right),
            ],
          ),
        ),
      ),
    );
  }
}
