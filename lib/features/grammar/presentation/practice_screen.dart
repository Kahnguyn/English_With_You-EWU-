import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/async_view.dart';
import '../../flashcard/presentation/review_screen.dart' show formatDuration;
import '../../gamification/domain/gamification.dart';
import '../../gamification/presentation/badge_widgets.dart';
import '../data/grammar_repository.dart';
import '../domain/grading.dart';
import '../providers/grammar_providers.dart';

/// Làm lần lượt các câu của một bài: kiểm tra từng câu, sai thì hiện đáp án và giải thích, cuối bài hiện kết quả.
class PracticeScreen extends ConsumerWidget {
  const PracticeScreen({super.key, required this.lessonId});

  final String lessonId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Bài tập'),
        leading: IconButton(icon: const Icon(Icons.close), tooltip: 'Thoát', onPressed: () => context.pop()),
      ),
      body: AsyncView<List<GrammarExercise>>(
        value: ref.watch(lessonExercisesProvider(lessonId)),
        isEmpty: (list) => list.isEmpty,
        emptyText: 'Bài này chưa có câu hỏi.',
        onRetry: () => ref.invalidate(lessonExercisesProvider(lessonId)),
        builder: (list) => _PracticeSession(exercises: list),
      ),
    );
  }
}

class _PracticeSession extends ConsumerStatefulWidget {
  const _PracticeSession({required this.exercises});

  final List<GrammarExercise> exercises;

  @override
  ConsumerState<_PracticeSession> createState() => _PracticeSessionState();
}

class _PracticeSessionState extends ConsumerState<_PracticeSession> {
  // Copied once so a reload of the provider does not reset the position.
  late final List<GrammarExercise> _exercises = List.of(widget.exercises);
  final _sessionWatch = Stopwatch()..start();
  final _questionWatch = Stopwatch()..start();
  final _text = TextEditingController();
  var _placed = <int>[]; // reorder: token indexes in the answer line
  String? _choice; // multiple choice
  var _index = 0;
  var _correct = 0;
  bool? _result; // null = not checked yet
  var _saving = false;

  /// Lần gửi gần nhất của câu này mà app chưa chắc máy chủ đã ghi hay chưa; null khi không có.
  ({String answer, int durationMs})? _unconfirmedAttempt;

  bool get _done => _index >= _exercises.length;
  GrammarExercise get _exercise => _exercises[_index];

  String get _answer => switch (_exercise.type) {
        'reorder' => [for (final i in _placed) _exercise.tokens[i]].join(' '),
        'multiple_choice' => _choice ?? '',
        _ => _text.text,
      };

  /// Không cho sửa câu trả lời khi đã chấm, đang lưu, hoặc lần lưu trước chưa rõ kết quả.
  /// Trường hợp cuối: máy chủ có thể đã ghi câu trả lời đó rồi, sửa nữa thì màn hình và máy chủ lệch nhau.
  bool get _inputLocked => _result != null || _saving || _unconfirmedAttempt != null;

  @override
  void initState() {
    super.initState();
    _text.addListener(() => setState(() {})); // enables "Kiểm tra" while typing
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  /// Bấm "Kiểm tra": chấm câu trả lời, lưu lên máy chủ, rồi hiện đúng hay sai.
  Future<void> _check() async {
    // Nút "Thử lại" trong thông báo lỗi cũng gọi hàm này, và thông báo đó có thể còn hiện
    // sau khi người dùng đã đóng màn hình. Màn hình đóng rồi thì không làm gì nữa.
    if (!mounted) {
      return;
    }

    // Nút "Thử lại" cũng có thể được bấm khi câu này đã chấm xong hoặc đã hết bài.
    // Không dừng ở đây thì một câu bị ghi thêm lần nữa.
    if (_done || _result != null) {
      return;
    }

    final String answer = _answer.trim();
    if (answer.isEmpty || _saving) {
      return;
    }

    final bool isCorrect = isAnswerCorrect(answer, _exercise.accepted);
    setState(() {
      _saving = true;
    });

    // Lấy sẵn trước khi chờ mạng, phòng khi người dùng đóng màn hình trong lúc đang lưu.
    final ProviderContainer container = ProviderScope.containerOf(context, listen: false);
    final GrammarRepository repository = ref.read(grammarRepositoryProvider);
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final String exerciseId = _exercise.id;

    // Đang gửi lại thì bỏ thông báo lỗi của lần trước.
    messenger.hideCurrentSnackBar();

    try {
      // Bước 1: nếu lần gửi trước báo lỗi thì hỏi máy chủ xem lần đó đã ghi chưa.
      // VÌ SAO? Mạng chậm thì có khi máy chủ đã ghi xong mà câu trả lời không về tới app.
      // Cứ gửi lại luôn thì một câu bị tính thành hai, cộng cả XP hai lần.
      final ({String answer, int durationMs})? previousAttempt = _unconfirmedAttempt;
      bool alreadySaved = false;
      if (previousAttempt != null) {
        alreadySaved = await repository.wasAttemptSaved(
          exerciseId: exerciseId,
          answer: previousAttempt.answer,
          durationMs: previousAttempt.durationMs,
        );
      }

      // Bước 2: chưa ghi thì mới gửi. Gửi lại đúng thời gian làm của lần trước,
      // để lần sau có phải hỏi máy chủ thì vẫn nhận ra được.
      if (!alreadySaved) {
        final int durationMs =
            previousAttempt?.durationMs ?? min(_questionWatch.elapsedMilliseconds, maxExerciseDurationMs);
        _unconfirmedAttempt = (answer: answer, durationMs: durationMs);
        await repository.recordAttempt(
          exerciseId: exerciseId,
          answer: answer,
          isCorrect: isCorrect,
          durationMs: durationMs,
        );
      }
    } catch (error) {
      // Giữ câu trả lời để người dùng bấm lại. Ô trả lời vẫn bị khóa (xem _inputLocked).
      if (!mounted) {
        return;
      }
      setState(() {
        _saving = false;
      });
      messenger.showSnackBar(
        SnackBar(
          content: Text('Chưa lưu được: ${grammarErrorMessage(error)}'),
          // Thông báo che mất nút "Kiểm tra" nên phải có nút thử lại ngay trong thông báo.
          action: SnackBarAction(label: 'Thử lại', onPressed: _check),
        ),
      );
      return;
    }

    // Đã lưu xong: luôn tải lại số liệu, kể cả khi màn hình đã đóng.
    refreshAfterExercise(container);
    if (!mounted) {
      return;
    }
    setState(() {
      _result = isCorrect;
      if (isCorrect) {
        _correct = _correct + 1;
      }
      _saving = false;
      _unconfirmedAttempt = null;
    });
  }

  void _next() {
    setState(() {
      _index++;
      _text.clear();
      _placed = [];
      _choice = null;
      _result = null;
    });
    if (_done) {
      _sessionWatch.stop();
    } else {
      _questionWatch.reset();
    }
  }

  void _restart() {
    setState(() {
      _index = 0;
      _correct = 0;
      _text.clear();
      _placed = [];
      _choice = null;
      _result = null;
    });
    _sessionWatch.reset();
    _sessionWatch.start();
    _questionWatch.reset();
  }

  @override
  Widget build(BuildContext context) {
    if (_done) {
      // Hết bài: xét huy hiệu mới (vd hoàn thành 3 bài) và chúc mừng nếu có.
      return BadgeCheck(
        child: _Result(correct: _correct, total: _exercises.length, elapsed: _sessionWatch.elapsed, onRestart: _restart),
      );
    }
    final exercise = _exercise;
    final theme = Theme.of(context);
    final checked = _result != null;
    final last = _index == _exercises.length - 1;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(child: LinearProgressIndicator(value: _index / _exercises.length)),
                const SizedBox(width: 12),
                Text('${_index + 1}/${_exercises.length}', style: theme.textTheme.labelLarge),
              ],
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(_typeLabel(exercise.type), style: theme.textTheme.labelLarge?.copyWith(color: theme.colorScheme.primary)),
                    if (exercise.prompt != _typeLabel(exercise.type)) ...[
                      const SizedBox(height: 8),
                      Text(exercise.prompt, style: theme.textTheme.titleLarge),
                    ],
                    const SizedBox(height: 16),
                    switch (exercise.type) {
                      'reorder' => ReorderInput(
                          key: ValueKey(exercise.id),
                          tokens: exercise.tokens,
                          placed: _placed,
                          enabled: !_inputLocked,
                          onChanged: (placed) => setState(() => _placed = placed),
                        ),
                      'multiple_choice' => Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final option in exercise.options)
                              ChoiceChip(
                                label: Text(option),
                                selected: _choice == option,
                                onSelected: _inputLocked ? null : (_) => setState(() => _choice = option),
                              ),
                          ],
                        ),
                      _ => TextField(
                          controller: _text,
                          enabled: !_inputLocked,
                          autocorrect: false,
                          enableSuggestions: false,
                          textInputAction: TextInputAction.done,
                          onSubmitted: (_) => _check(),
                          decoration: const InputDecoration(
                            labelText: 'Đáp án của bạn',
                            hintText: 'Gõ từ cần điền vào chỗ trống',
                            border: OutlineInputBorder(),
                          ),
                        ),
                    },
                    if (checked) ...[
                      const SizedBox(height: 16),
                      _Feedback(correct: _result!, answer: _answer, exercise: exercise),
                    ],
                  ],
                ),
              ),
            ),
            if (!checked)
              FilledButton(
                onPressed: _answer.trim().isEmpty || _saving ? null : _check,
                child: Text(_saving ? 'Đang lưu…' : 'Kiểm tra'),
              )
            else
              FilledButton(onPressed: _next, child: Text(last ? 'Xem kết quả' : 'Câu tiếp')),
          ],
        ),
      ),
    );
  }
}

String _typeLabel(String type) => switch (type) {
      'reorder' => 'Sắp xếp thành câu đúng',
      'multiple_choice' => 'Chọn đáp án đúng',
      _ => 'Điền vào chỗ trống',
    };

/// Đúng: báo đúng. Sai: câu trả lời của người học, đáp án đúng và giải thích tiếng Việt.
class _Feedback extends StatelessWidget {
  const _Feedback({required this.correct, required this.answer, required this.exercise});

  final bool correct;
  final String answer;
  final GrammarExercise exercise;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final fg = correct ? scheme.onPrimaryContainer : scheme.onErrorContainer;
    return Card(
      color: correct ? scheme.primaryContainer : scheme.errorContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: DefaultTextStyle.merge(
          style: TextStyle(color: fg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(correct ? Icons.check_circle : Icons.cancel, color: fg),
                  const SizedBox(width: 8),
                  Text(correct ? 'Chính xác!' : 'Chưa đúng', style: text.titleMedium?.copyWith(color: fg)),
                ],
              ),
              if (!correct) ...[
                const SizedBox(height: 8),
                Text('Bạn trả lời: $answer'),
                const SizedBox(height: 4),
                Text.rich(TextSpan(children: [
                  const TextSpan(text: 'Đáp án đúng: '),
                  TextSpan(text: exercise.accepted.firstOrNull ?? '', style: const TextStyle(fontWeight: FontWeight.bold)),
                ])),
                if (exercise.explanation.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(exercise.explanation),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Sắp xếp câu: chạm hoặc kéo mảnh từ vào dòng trả lời, kéo thả để đổi chỗ, chạm để trả về, "Đặt lại" để làm lại.
/// [placed] là chỉ số mảnh từ trong [tokens] (mảnh trùng chữ vẫn phân biệt được).
class ReorderInput extends StatelessWidget {
  const ReorderInput({
    super.key,
    required this.tokens,
    required this.placed,
    required this.enabled,
    required this.onChanged,
  });

  final List<String> tokens;
  final List<int> placed;
  final bool enabled;
  final ValueChanged<List<int>> onChanged;

  /// Đặt mảnh [token] ngay trước mảnh [before]; null = cuối câu.
  void _place(int token, int? before) {
    if (token == before) return;
    final next = [...placed]..remove(token);
    next.insert(before == null ? next.length : next.indexOf(before), token);
    onChanged(next);
  }

  Widget _chip(BuildContext context, int i, VoidCallback onTap, {bool highlight = false}) {
    final chip = ActionChip(
      label: Text(tokens[i]),
      onPressed: enabled ? onTap : null,
      side: highlight ? BorderSide(color: Theme.of(context).colorScheme.primary, width: 2) : null,
    );
    return Draggable<int>(
      data: i,
      maxSimultaneousDrags: enabled ? 1 : 0,
      feedback: Material(color: Colors.transparent, child: ActionChip(label: Text(tokens[i]), onPressed: () {})),
      childWhenDragging: Opacity(opacity: 0.3, child: chip),
      child: chip,
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final bank = [for (var i = 0; i < tokens.length; i++) if (!placed.contains(i)) i];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DragTarget<int>(
          onAcceptWithDetails: (d) => _place(d.data, null),
          builder: (context, candidates, _) => Container(
            constraints: const BoxConstraints(minHeight: 64),
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              border: Border.all(color: candidates.isEmpty ? scheme.outline : scheme.primary, width: candidates.isEmpty ? 1 : 2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: placed.isEmpty
                ? Center(child: Text('Chạm hoặc kéo các từ vào đây', style: TextStyle(color: scheme.outline)))
                : Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final i in placed)
                        DragTarget<int>(
                          onAcceptWithDetails: (d) => _place(d.data, i),
                          builder: (context, over, _) => _chip(
                            context,
                            i,
                            () => onChanged([...placed]..remove(i)),
                            highlight: over.isNotEmpty && over.first != i,
                          ),
                        ),
                    ],
                  ),
          ),
        ),
        const SizedBox(height: 16),
        DragTarget<int>(
          onAcceptWithDetails: (d) => onChanged([...placed]..remove(d.data)),
          builder: (context, _, _) => ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [for (final i in bank) _chip(context, i, () => _place(i, null))],
            ),
          ),
        ),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            onPressed: enabled && placed.isNotEmpty ? () => onChanged(const []) : null,
            icon: const Icon(Icons.restart_alt),
            label: const Text('Đặt lại'),
          ),
        ),
      ],
    );
  }
}

class _Result extends StatelessWidget {
  const _Result({required this.correct, required this.total, required this.elapsed, required this.onRestart});

  final int correct;
  final int total;
  final Duration elapsed;
  final VoidCallback onRestart;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final good = correct * 2 >= total;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(good ? Icons.celebration : Icons.menu_book, size: 64, color: theme.colorScheme.primary),
            const SizedBox(height: 16),
            Text('Hoàn thành bài!', style: theme.textTheme.headlineSmall),
            const SizedBox(height: 16),
            Text('Đúng $correct/$total câu', style: theme.textTheme.titleLarge),
            Text('Thời gian: ${formatDuration(elapsed)}', style: theme.textTheme.titleMedium),
            Text('+${correct * xpForExercise(isCorrect: true)} XP', style: theme.textTheme.titleMedium?.copyWith(color: theme.colorScheme.primary)),
            const SizedBox(height: 8),
            Text(
              good ? 'Làm tốt lắm!' : 'Đọc lại lý thuyết rồi làm lại nhé.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            Wrap(
              spacing: 12,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                OutlinedButton.icon(onPressed: onRestart, icon: const Icon(Icons.replay), label: const Text('Làm lại')),
                FilledButton(onPressed: () => context.pop(), child: const Text('Xong')),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
