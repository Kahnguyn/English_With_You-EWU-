import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/async_view.dart';
import '../data/grammar_repository.dart';
import '../providers/grammar_providers.dart';
import 'grammar_screen.dart';

/// Lý thuyết ngắn của một bài và nút làm bài tập.
class LessonScreen extends ConsumerWidget {
  const LessonScreen({super.key, required this.lessonId});

  final String lessonId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lessons = ref.watch(grammarLessonsProvider);
    final lesson = lessons.value?.where((l) => l.id == lessonId).firstOrNull;
    return Scaffold(
      appBar: AppBar(title: Text(lesson?.title ?? 'Bài ngữ pháp')),
      body: AsyncView<List<GrammarLesson>>(
        value: lessons,
        isEmpty: (_) => lesson == null,
        emptyText: 'Không tìm thấy bài này.',
        onRetry: () => ref.invalidate(grammarLessonsProvider),
        builder: (_) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (lesson!.summary != null)
              Text(lesson.summary!, style: Theme.of(context).textTheme.titleMedium),
            LessonContent(lesson.content),
            const SizedBox(height: 24),
            Text(progressText(lesson), textAlign: TextAlign.center),
            const SizedBox(height: 8),
            FilledButton.icon(
              onPressed: lesson.exerciseCount == 0 ? null : () => context.push('/practice/${lesson.id}'),
              icon: const Icon(Icons.edit_note),
              label: Text(lesson.doneCount == 0 ? 'Làm bài tập' : 'Làm lại bài tập'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Hiển thị lý thuyết dạng markdown đơn giản: "## tiêu đề", "- gạch đầu dòng", "*nghiêng*".
// shortcut: chỉ hiểu 3 cú pháp trên, đủ cho nội dung seed; cần bảng/ảnh/link thì thêm gói flutter_markdown_plus.
class LessonContent extends StatelessWidget {
  const LessonContent(this.markdown, {super.key});

  final String markdown;

  /// "a *b* c" → a, b (nghiêng), c.
  static List<TextSpan> _inline(String text) {
    final parts = text.split('*');
    return [
      for (var i = 0; i < parts.length; i++)
        TextSpan(text: parts[i], style: i.isOdd ? const TextStyle(fontStyle: FontStyle.italic) : null),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final line in markdown.split('\n'))
          if (line.startsWith('## '))
            Padding(
              padding: const EdgeInsets.only(top: 16, bottom: 4),
              child: Text(line.substring(3), style: theme.textTheme.titleMedium?.copyWith(color: theme.colorScheme.primary)),
            )
          else if (line.startsWith('- '))
            Padding(
              padding: const EdgeInsets.only(left: 8, bottom: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('•  '),
                  Expanded(child: Text.rich(TextSpan(children: _inline(line.substring(2))))),
                ],
              ),
            )
          else if (line.trim().isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text.rich(TextSpan(children: _inline(line))),
            ),
      ],
    );
  }
}
