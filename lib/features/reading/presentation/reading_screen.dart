import 'package:flutter/gestures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/async_view.dart';
import '../../flashcard/presentation/word_sheet.dart';
import '../../flashcard/providers/flashcard_providers.dart';
import '../data/reading_repository.dart';
import '../domain/reading_text.dart';
import '../providers/reading_providers.dart';

/// Một bài đọc. Mỗi từ chạm được: mở [WordSheet] để thêm vào flashcard.
/// Từ đã có trong flashcard được tô nền nhạt.
class ReadingScreen extends ConsumerWidget {
  const ReadingScreen({super.key, required this.passageId});

  final String passageId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final passage = ref.watch(readingPassageProvider(passageId));
    // Chưa tải được danh sách từ đã có thì vẫn cho đọc, chỉ là chưa tô từ.
    final Set<String> known = ref.watch(knownTermsProvider).value ?? const {};

    return Scaffold(
      appBar: AppBar(title: Text(passage.value?.title ?? 'Bài đọc')),
      body: AsyncView<ReadingPassage?>(
        value: passage,
        onRetry: () {
          ref.invalidate(readingPassageProvider(passageId));
          ref.invalidate(knownTermsProvider);
        },
        isEmpty: (p) => p == null,
        emptyText: 'Không tìm thấy bài đọc này.',
        builder: (p) => _PassageBody(passage: p!, known: known),
      ),
    );
  }
}

class _PassageBody extends StatelessWidget {
  const _PassageBody({required this.passage, required this.known});

  final ReadingPassage passage;
  final Set<String> known;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final List<ReadingParagraph> paragraphs = tokenizePassage(passage.content);
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            if (passage.level != null) Chip(label: Text(passage.level!), visualDensity: VisualDensity.compact),
            Text('${countWords(passage.content)} từ', style: theme.textTheme.bodySmall),
          ],
        ),
        const SizedBox(height: 8),
        Card(
          color: theme.colorScheme.surfaceContainerHighest,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Icon(Icons.touch_app, color: theme.colorScheme.primary),
                const SizedBox(width: 12),
                Expanded(
                  child: Text.rich(
                    TextSpan(
                      children: [
                        const TextSpan(text: 'Chạm vào một từ để thêm vào flashcard. '),
                        TextSpan(
                          text: 'Từ tô màu',
                          style: TextStyle(backgroundColor: theme.colorScheme.primaryContainer),
                        ),
                        const TextSpan(text: ' là từ đã có.'),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        for (final ReadingParagraph paragraph in paragraphs)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: TappableParagraph(
              paragraph: paragraph,
              known: known,
              onTapWord: (token) => showWordSheet(
                context,
                term: token.text,
                example: sentenceAround(paragraph.text, token.start),
              ),
            ),
          ),
      ],
    );
  }
}

/// Một đoạn văn, mỗi từ là một vùng chạm riêng. Chữ vẫn tự xuống dòng như văn bản thường.
class TappableParagraph extends StatefulWidget {
  const TappableParagraph({super.key, required this.paragraph, required this.known, required this.onTapWord});

  final ReadingParagraph paragraph;

  /// Từ đã có trong flashcard (đã chuẩn hóa).
  final Set<String> known;
  final void Function(ReadingToken token) onTapWord;

  @override
  State<TappableParagraph> createState() => _TappableParagraphState();
}

class _TappableParagraphState extends State<TappableParagraph> {
  /// Mỗi từ một bộ nhận chạm. Tạo một lần cho mỗi đoạn và phải dispose để không rò bộ nhớ.
  final Map<int, TapGestureRecognizer> _recognizers = {};

  @override
  void initState() {
    super.initState();
    _createRecognizers();
  }

  @override
  void didUpdateWidget(TappableParagraph oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.paragraph.text != widget.paragraph.text) {
      _disposeRecognizers();
      _createRecognizers();
    }
  }

  void _createRecognizers() {
    final List<ReadingToken> tokens = widget.paragraph.tokens;
    for (int i = 0; i < tokens.length; i++) {
      if (tokens[i].isWord) {
        final ReadingToken token = tokens[i];
        // Đọc widget.onTapWord lúc chạm (không phải lúc tạo) để luôn dùng hàm mới nhất.
        _recognizers[i] = TapGestureRecognizer()..onTap = () => widget.onTapWord(token);
      }
    }
  }

  void _disposeRecognizers() {
    for (final TapGestureRecognizer recognizer in _recognizers.values) {
      recognizer.dispose();
    }
    _recognizers.clear();
  }

  @override
  void dispose() {
    _disposeRecognizers();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final TextStyle base = (theme.textTheme.bodyLarge ?? const TextStyle()).copyWith(height: 1.6);
    final TextStyle knownStyle = base.copyWith(backgroundColor: theme.colorScheme.primaryContainer);
    final List<ReadingToken> tokens = widget.paragraph.tokens;
    return Text.rich(
      TextSpan(
        style: base,
        children: [
          for (int i = 0; i < tokens.length; i++) _buildTokenSpan(tokens[i], _recognizers[i], knownStyle),
        ],
      ),
    );
  }

  TextSpan _buildTokenSpan(ReadingToken token, TapGestureRecognizer? recognizer, TextStyle knownStyle) {
    if (!token.isWord) {
      return TextSpan(text: token.text);
    }
    final bool isKnown = widget.known.contains(normalizeTerm(token.text));
    return TextSpan(
      text: token.text,
      recognizer: recognizer,
      semanticsLabel: isKnown ? '${token.text} (đã có)' : null,
      style: isKnown ? knownStyle : null,
    );
  }
}
