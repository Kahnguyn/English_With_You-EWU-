import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/async_view.dart';
import '../../account/providers/profile_provider.dart';
import '../../flashcard/data/flashcard_repository.dart';
import '../../flashcard/providers/flashcard_providers.dart';
import '../../grammar/data/grammar_repository.dart';
import '../../grammar/presentation/grammar_screen.dart';
import '../../grammar/providers/grammar_providers.dart';
import '../../progress/domain/streak.dart';
import '../../progress/providers/dashboard_providers.dart';

/// Tab "Hôm nay": lời chào, streak, số thẻ cần ôn, nút "Bắt đầu học", bài ngữ pháp gợi ý.
class TodayScreen extends ConsumerWidget {
  const TodayScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dashboard = ref.watch(dashboardProvider);
    final name = ref.watch(profileProvider).value?.displayName ?? '';

    // Tải lại mọi số liệu của tab này.
    void reload() {
      reloadProfileIfFailed(ref);
      ref.invalidate(dashboardProvider);
      ref.invalidate(decksProvider);
      ref.invalidate(grammarLessonsProvider);
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Hôm nay')),
      body: AsyncView<Dashboard>(
        value: dashboard,
        onRetry: reload,
        builder: (d) => RefreshIndicator(
          onRefresh: () async {
            reload();
            // Chờ cả ba phần tải xong thì vòng xoay mới biến mất.
            await waitForReload(ref.read(dashboardProvider.future));
            await waitForReload(ref.read(decksProvider.future));
            await waitForReload(ref.read(grammarLessonsProvider.future));
          },
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                name.isEmpty ? 'Xin chào!' : 'Xin chào, $name!',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 16),
              _StreakCard(dashboard: d),
              const SizedBox(height: 12),
              const _ReviewCard(),
              const SizedBox(height: 12),
              const _GrammarCard(),
            ],
          ),
        ),
      ),
    );
  }
}

class _StreakCard extends StatelessWidget {
  const _StreakCard({required this.dashboard});

  final Dashboard dashboard;

  @override
  Widget build(BuildContext context) {
    final streak = dashboard.streak.current;
    final theme = Theme.of(context);
    final hint = dashboard.studiedToday
        ? 'Hôm nay bạn đã học rồi. Giữ vững nhé!'
        : streak > 0
            ? 'Học hôm nay để giữ chuỗi ngày học.'
            : 'Học hôm nay để bắt đầu chuỗi ngày học.';
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(
              Icons.local_fire_department,
              size: 48,
              // Cam khi hôm nay đã học, xám khi chưa: nhìn là biết cần học để giữ chuỗi.
              color: dashboard.studiedToday ? Colors.deepOrange : theme.colorScheme.outline,
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('$streak ngày liên tiếp', style: theme.textTheme.titleLarge),
                  Text(hint),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Số thẻ cần ôn lấy từ decksProvider, giống hệt nút "Ôn tất cả" ở tab Từ vựng.
class _ReviewCard extends ConsumerWidget {
  const _ReviewCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final decks = ref.watch(decksProvider);
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: decks.when(
          loading: () => const LinearProgressIndicator(),
          error: (_, _) => Row(
            children: [
              const Expanded(child: Text('Không tải được số thẻ cần ôn.')),
              TextButton(
                onPressed: () {
                  reloadProfileIfFailed(ref);
                  ref.invalidate(decksProvider);
                },
                child: const Text('Thử lại'),
              ),
            ],
          ),
          data: (list) {
            final due = totalDue(list);
            final started = list.any((deck) => deck.started);
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  due > 0
                      ? '$due thẻ cần ôn hôm nay'
                      : started
                          ? 'Hôm nay hết thẻ cần ôn'
                          : 'Bạn chưa học bộ từ nào',
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: 12),
                if (due > 0)
                  FilledButton.icon(
                    onPressed: () => context.push('/review'),
                    icon: const Icon(Icons.play_arrow),
                    label: const Text('Bắt đầu học'),
                  )
                else
                  // Không có thẻ đến hạn: dẫn sang tab Từ vựng để chọn bộ mới.
                  FilledButton.tonalIcon(
                    onPressed: () => context.go('/vocabulary'),
                    icon: const Icon(Icons.style),
                    label: Text(started ? 'Học thêm bộ từ' : 'Chọn bộ từ để bắt đầu'),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Bài ngữ pháp hôm nay = nextLesson(): bài đầu tiên chưa làm xong.
class _GrammarCard extends ConsumerWidget {
  const _GrammarCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    return ref.watch(grammarLessonsProvider).when(
          loading: () => const Card(child: Padding(padding: EdgeInsets.all(16), child: LinearProgressIndicator())),
          error: (_, _) => Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  const Expanded(child: Text('Không tải được bài ngữ pháp.')),
                  TextButton(onPressed: () => ref.invalidate(grammarLessonsProvider), child: const Text('Thử lại')),
                ],
              ),
            ),
          ),
          data: (lessons) {
            final next = nextLesson(lessons);
            if (next != null) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(left: 4, bottom: 4),
                    child: Text('Bài ngữ pháp hôm nay', style: theme.textTheme.titleMedium),
                  ),
                  LessonTile(lesson: next),
                ],
              );
            }
            return Card(
              child: ListTile(
                leading: const Icon(Icons.menu_book),
                title: Text(lessons.isEmpty ? 'Chưa có bài ngữ pháp' : 'Bạn đã làm hết các bài ngữ pháp'),
                subtitle: lessons.isEmpty ? null : const Text('Vào tab Ngữ pháp để làm lại bài bất kỳ.'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.go('/grammar'),
              ),
            );
          },
        );
  }
}
