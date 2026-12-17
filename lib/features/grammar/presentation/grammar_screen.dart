import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/async_view.dart';
import '../data/grammar_repository.dart';
import '../providers/grammar_providers.dart';

/// Tab "Ngữ pháp": danh sách bài kèm trình độ và tiến độ.
class GrammarScreen extends ConsumerWidget {
  const GrammarScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: const Text('Ngữ pháp')),
      body: AsyncView<List<GrammarLesson>>(
        value: ref.watch(grammarLessonsProvider),
        isEmpty: (lessons) => lessons.isEmpty,
        emptyText: 'Chưa có bài ngữ pháp nào.',
        onRetry: () => ref.invalidate(grammarLessonsProvider),
        builder: (lessons) => RefreshIndicator(
          onRefresh: () => waitForReload(ref.refresh(grammarLessonsProvider.future)),
          child: ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: lessons.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (_, i) => LessonTile(lesson: lessons[i]),
          ),
        ),
      ),
    );
  }
}

/// Một bài trong danh sách; dùng lại ở thẻ "Bài ngữ pháp hôm nay".
class LessonTile extends StatelessWidget {
  const LessonTile({super.key, required this.lesson});

  final GrammarLesson lesson;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => context.go('/grammar/${lesson.id}'),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  if (lesson.level != null) ...[
                    Chip(label: Text(lesson.level!), visualDensity: VisualDensity.compact),
                    const SizedBox(width: 8),
                  ],
                  Expanded(child: Text(lesson.title, style: theme.textTheme.titleMedium)),
                  Icon(
                    lesson.completed ? Icons.check_circle : Icons.chevron_right,
                    color: lesson.completed ? theme.colorScheme.primary : null,
                  ),
                ],
              ),
              if (lesson.summary != null) Text(lesson.summary!, style: theme.textTheme.bodyMedium),
              const SizedBox(height: 8),
              LinearProgressIndicator(
                value: lesson.exerciseCount == 0 ? 0 : lesson.doneCount / lesson.exerciseCount,
              ),
              const SizedBox(height: 4),
              Text(progressText(lesson), style: theme.textTheme.bodySmall),
            ],
          ),
        ),
      ),
    );
  }
}

/// "Chưa làm · 8 câu", "Đã làm 3/8 câu · đúng 2".
String progressText(GrammarLesson l) => l.doneCount == 0
    ? 'Chưa làm · ${l.exerciseCount} câu'
    : 'Đã làm ${l.doneCount}/${l.exerciseCount} câu · đúng ${l.correctCount}';
