import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/tts/speaker.dart';
import '../../../core/widgets/async_view.dart';
import '../../account/providers/profile_provider.dart';
import '../../../core/utils/study_day.dart';
import '../../gamification/presentation/badge_widgets.dart';
import '../data/flashcard_repository.dart';
import '../../gamification/domain/gamification.dart';
import '../domain/sm2.dart';
import '../providers/flashcard_providers.dart';

/// "1 ngày", "15 ngày", "2 tháng".
String formatInterval(int days) => days < 30 ? '$days ngày' : '${(days / 30).round()} tháng';

/// "45 giây", "3 phút 05 giây".
String formatDuration(Duration d) =>
    d.inMinutes == 0 ? '${d.inSeconds} giây' : '${d.inMinutes} phút ${(d.inSeconds % 60).toString().padLeft(2, '0')} giây';

/// Reviews today's due cards. [deckId]: null = all decks, [myCardsDeckId] = own cards.
class ReviewScreen extends ConsumerWidget {
  const ReviewScreen({super.key, this.deckId});

  final String? deckId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final queue = ref.watch(reviewQueueProvider(deckId));
    return Scaffold(
      appBar: AppBar(
        title: const Text('Ôn tập'),
        leading: IconButton(icon: const Icon(Icons.close), tooltip: 'Thoát', onPressed: () => context.pop()),
      ),
      body: AsyncView<List<ReviewCard>>(
        value: queue,
        isEmpty: (cards) => cards.isEmpty,
        emptyText: 'Hôm nay hết thẻ cần ôn. Quay lại vào ngày mai nhé!',
        onRetry: () {
          reloadProfileIfFailed(ref);
          ref.invalidate(reviewQueueProvider(deckId));
        },
        // The session copies the list once, so a reload of the provider does not reset its position.
        builder: (cards) => _ReviewSession(cards: cards),
      ),
    );
  }
}

class _ReviewSession extends ConsumerStatefulWidget {
  const _ReviewSession({required this.cards});

  final List<ReviewCard> cards;

  @override
  ConsumerState<_ReviewSession> createState() => _ReviewSessionState();
}

class _ReviewSessionState extends ConsumerState<_ReviewSession> {
  late final List<ReviewCard> _cards = List.of(widget.cards);
  final _sessionWatch = Stopwatch()..start();
  final _cardWatch = Stopwatch()..start();
  final _ratings = <ReviewRating, int>{};
  var _index = 0;
  var _flipped = false;
  var _saving = false;

  /// Lần bấm gần nhất của thẻ này mà app chưa chắc máy chủ đã lưu hay chưa.
  /// Cả hai bằng null khi không có lần nào như vậy.
  DateTime? _unconfirmedDueAt;
  ReviewRating? _unconfirmedRating;

  bool get _done => _index >= _cards.length;

  void _flip() {
    if (!_saving) setState(() => _flipped = !_flipped);
  }

  Map<ReviewRating, CardSchedule> _previews(ReviewCard card) {
    final now = ref.read(clockProvider)();
    final tz = ref.read(profileProvider).value?.timezone ?? defaultTimezone;
    return {for (final r in ReviewRating.values) r: scheduleReview(card.schedule, r, now, timezone: tz)};
  }

  /// Người dùng vừa bấm Khó / Vừa / Dễ: lưu lên máy chủ rồi chuyển sang thẻ kế tiếp.
  Future<void> _rate(ReviewCard card, CardSchedule next, ReviewRating rating) async {
    // Lần bấm thứ hai có thể tới trước khi nút kịp bị làm mờ, nên phải tự kiểm tra cờ.
    if (_saving) return;
    // Khóa 3 nút trong lúc lưu để không bấm được hai lần.
    setState(() {
      _saving = true;
    });

    // Lấy sẵn những thứ cần dùng TRƯỚC khi chờ mạng. Trong lúc chờ, người dùng có thể đóng màn hình này.
    final ProviderContainer container = ProviderScope.containerOf(context, listen: false);
    final FlashcardRepository repository = ref.read(flashcardRepositoryProvider);
    final Speaker speaker = ref.read(speakerProvider);

    // Thời gian từ lúc thẻ hiện ra tới lúc bấm nút. Cắt ở mức tối đa để thẻ bỏ treo không thành giờ học.
    final int durationMs = min(_cardWatch.elapsedMilliseconds, maxReviewDurationMs);

    // Đánh giá thật sự được lưu. Bình thường chính là nút vừa bấm.
    ReviewRating savedRating = rating;

    try {
      // Bước 1: nếu lần bấm trước báo lỗi thì hỏi lại máy chủ xem lần đó đã lưu chưa.
      // VÌ SAO? Mạng chậm thì có khi máy chủ đã lưu xong mà câu trả lời không về tới app.
      // Cứ gửi lại luôn thì một lượt ôn bị tính thành hai.
      bool previousTrySaved = false;
      final DateTime? previousDueAt = _unconfirmedDueAt;
      final ReviewRating? previousRating = _unconfirmedRating;
      if (previousDueAt != null && previousRating != null) {
        previousTrySaved = await repository.wasReviewSaved(cardId: card.id, dueAt: previousDueAt);
        if (previousTrySaved) {
          savedRating = previousRating;
        }
      }

      // Bước 2: chưa lưu thì mới gửi đi. Ghi nhớ lại trước khi gửi, phòng khi lần này cũng lỗi.
      if (!previousTrySaved) {
        _unconfirmedDueAt = next.dueAt;
        _unconfirmedRating = rating;
        await repository.recordReview(
          cardId: card.id,
          rating: rating,
          next: next,
          durationMs: durationMs,
        );
      }
    } catch (error) {
      // Chưa chắc đã lưu được: giữ nguyên thẻ này để người dùng bấm lại.
      // Màn hình đã đóng thì không được gọi setState nữa.
      if (!mounted) {
        return;
      }
      setState(() {
        _saving = false;
      });
      final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        SnackBar(content: Text('Chưa lưu được: ${flashcardErrorMessage(error)}')),
      );
      return;
    }

    // Tới đây là đã lưu xong. Việc tải lại số liệu luôn phải làm, kể cả khi màn hình đã đóng.
    refreshAfterReview(container);
    speaker.stop();

    if (!mounted) {
      return;
    }

    // Chuyển sang thẻ kế tiếp.
    setState(() {
      _ratings[savedRating] = (_ratings[savedRating] ?? 0) + 1;
      _unconfirmedDueAt = null;
      _unconfirmedRating = null;
      _index = _index + 1;
      _flipped = false;
      _saving = false;
    });

    if (_done) {
      _sessionWatch.stop();
    } else {
      _cardWatch.reset();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_done) {
      // Hết lượt ôn: xét huy hiệu mới và chúc mừng nếu có.
      return BadgeCheck(
        child: _Summary(count: _cards.length, elapsed: _sessionWatch.elapsed, ratings: _ratings),
      );
    }
    final card = _cards[_index];
    final previews = _previews(card);
    final theme = Theme.of(context);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(child: LinearProgressIndicator(value: _index / _cards.length)),
                const SizedBox(width: 12),
                Text('${_index + 1}/${_cards.length}', style: theme.textTheme.labelLarge),
              ],
            ),
            const SizedBox(height: 16),
            Expanded(
              child: GestureDetector(
                onTap: _flip,
                onHorizontalDragEnd: (d) {
                  if ((d.primaryVelocity ?? 0).abs() > 200) _flip();
                },
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  transitionBuilder: (child, anim) => FadeTransition(
                    opacity: anim,
                    child: ScaleTransition(scale: Tween(begin: 0.95, end: 1.0).animate(anim), child: child),
                  ),
                  child: _CardFace(
                    key: ValueKey('${card.id}-$_flipped'),
                    card: card,
                    flipped: _flipped,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            if (!_flipped)
              FilledButton.icon(
                onPressed: _flip,
                icon: const Icon(Icons.flip),
                label: const Text('Lật thẻ xem nghĩa'),
              )
            else
              Row(
                children: [
                  for (final rating in ReviewRating.values) ...[
                    if (rating != ReviewRating.values.first) const SizedBox(width: 8),
                    Expanded(
                      child: _RatingButton(
                        rating: rating,
                        interval: previews[rating]!.intervalDays,
                        onPressed: _saving ? null : () => _rate(card, previews[rating]!, rating),
                      ),
                    ),
                  ],
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _CardFace extends StatelessWidget {
  const _CardFace({super.key, required this.card, required this.flipped});

  final ReviewCard card;
  final bool flipped;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final word = card.word;
    return Card(
      child: SizedBox.expand(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              if (card.isNew)
                Align(
                  alignment: Alignment.centerLeft,
                  child: Chip(label: const Text('Thẻ mới'), visualDensity: VisualDensity.compact),
                ),
              const SizedBox(height: 24),
              Text(word.term, style: theme.textTheme.headlineMedium, textAlign: TextAlign.center),
              if (word.phonetic != null)
                Text(word.phonetic!, style: theme.textTheme.titleMedium?.copyWith(color: theme.colorScheme.outline)),
              if (word.partOfSpeech != null)
                Text(word.partOfSpeech!, style: theme.textTheme.bodyMedium?.copyWith(fontStyle: FontStyle.italic)),
              SpeakButton(text: word.term, tooltip: 'Phát âm từ'),
              if (!flipped) ...[
                const SizedBox(height: 32),
                Text('Chạm hoặc vuốt để lật thẻ', style: theme.textTheme.bodySmall),
              ] else ...[
                const Divider(height: 32),
                Text(word.meaningVi ?? '', style: theme.textTheme.titleLarge, textAlign: TextAlign.center),
                if (word.exampleEn != null && word.exampleEn!.isNotEmpty) ...[
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          word.exampleEn!,
                          style: theme.textTheme.bodyLarge?.copyWith(fontStyle: FontStyle.italic),
                        ),
                      ),
                      SpeakButton(text: word.exampleEn!, tooltip: 'Đọc câu ví dụ'),
                    ],
                  ),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _RatingButton extends StatelessWidget {
  const _RatingButton({required this.rating, required this.interval, required this.onPressed});

  final ReviewRating rating;
  final int interval;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final (bg, fg) = switch (rating) {
      ReviewRating.hard => (scheme.errorContainer, scheme.onErrorContainer),
      ReviewRating.medium => (scheme.secondaryContainer, scheme.onSecondaryContainer),
      ReviewRating.easy => (scheme.primaryContainer, scheme.onPrimaryContainer),
    };
    return Semantics(
      label: '${rating.label} · ôn lại sau ${formatInterval(interval)}',
      excludeSemantics: true,
      button: true,
      child: FilledButton(
        style: FilledButton.styleFrom(
          backgroundColor: bg,
          foregroundColor: fg,
          padding: const EdgeInsets.symmetric(vertical: 12),
        ),
        onPressed: onPressed,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(rating.label, style: const TextStyle(fontWeight: FontWeight.bold)),
            Text(formatInterval(interval), style: const TextStyle(fontSize: 12)),
          ],
        ),
      ),
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({required this.count, required this.elapsed, required this.ratings});

  final int count;
  final Duration elapsed;
  final Map<ReviewRating, int> ratings;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.celebration, size: 64, color: theme.colorScheme.primary),
            const SizedBox(height: 16),
            Text('Hoàn thành lượt ôn!', style: theme.textTheme.headlineSmall),
            const SizedBox(height: 16),
            Text('Đã ôn $count thẻ', style: theme.textTheme.titleMedium),
            Text('Thời gian: ${formatDuration(elapsed)}', style: theme.textTheme.titleMedium),
            Text('+${count * xpForReview()} XP', style: theme.textTheme.titleMedium?.copyWith(color: theme.colorScheme.primary)),
            const SizedBox(height: 12),
            Text(
              [for (final r in ReviewRating.values) '${r.label}: ${ratings[r] ?? 0}'].join('   '),
              style: theme.textTheme.bodyLarge,
            ),
            const SizedBox(height: 24),
            FilledButton(onPressed: () => context.pop(), child: const Text('Xong')),
          ],
        ),
      ),
    );
  }
}
