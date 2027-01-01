import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show PostgrestException;

import '../../../core/tts/speaker.dart';
import '../../../core/utils/server_error.dart';
import '../../auth/presentation/auth_form.dart';
import '../../auth/providers/auth_providers.dart';
import '../../dictionary/data/dictionary_repository.dart';
import '../../dictionary/data/word_audio_player.dart';
import '../../dictionary/domain/dictionary_entry.dart';
import '../../dictionary/providers/dictionary_providers.dart';
import '../data/flashcard_repository.dart';
import '../domain/term.dart';
import '../providers/flashcard_providers.dart';

/// Mở bảng trượt [WordSheet] cho một từ. Trả về `true` nếu người dùng đã thêm thẻ.
///
/// Dùng chung: bài đọc (8.2) gọi khi chạm từ (`defaultSource: 'reading'`);
/// ô tra từ ở tab Từ vựng (8.3) gọi với `defaultSource: 'user'`.
Future<bool> showWordSheet(
  BuildContext context, {
  required String term,
  String? example,
  String? meaningVi,
  String defaultSource = 'reading',
}) async {
  final bool? added = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    builder: (_) => WordSheet(
      term: term,
      example: example,
      meaningVi: meaningVi,
      defaultSource: defaultSource,
    ),
  );
  return added ?? false;
}

/// Bảng trượt của một từ: từ, phiên âm & nghĩa tiếng Anh (Free Dictionary API),
/// nút nghe phát âm (audio thật hoặc TTS), câu ví dụ, ô nghĩa tiếng Việt, nút "Thêm vào flashcard".
/// Từ đã có trong flashcard thì chỉ báo "Đã có trong flashcard", không cho thêm trùng.
class WordSheet extends ConsumerStatefulWidget {
  const WordSheet({
    super.key,
    required this.term,
    this.example,
    this.meaningVi,
    this.defaultSource = 'reading',
  });

  /// Từ như trong bài hoặc người dùng nhập; bảng tự chuẩn hóa bằng [normalizeTerm].
  final String term;

  /// Câu chứa từ trong bài đọc (nếu có), ưu tiên lưu làm câu ví dụ của thẻ.
  final String? example;

  /// Nghĩa tiếng Việt điền sẵn (tùy chọn).
  final String? meaningVi;

  /// Nguồn lưu vào `words.source` khi API không trả về kết quả ('reading' hoặc 'user').
  final String defaultSource;

  @override
  ConsumerState<WordSheet> createState() => _WordSheetState();
}

class _WordSheetState extends ConsumerState<WordSheet> {
  final _formKey = GlobalKey<FormState>();
  late final _meaning = TextEditingController(text: widget.meaningVi);
  var _saving = false;
  var _playingAudio = false;
  String? _error;

  /// `true` khi lúc bấm Thêm mới phát hiện từ đã có (máy chủ báo trùng hoặc vừa thêm ở nơi khác).
  var _foundDuplicate = false;

  late final String _term = normalizeTerm(widget.term) ?? widget.term.trim().toLowerCase();

  @override
  void dispose() {
    _meaning.dispose();
    super.dispose();
  }

  String? _trimOrNull(String? value) {
    if (value == null) {
      return null;
    }
    final String trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  Future<void> _pronounce(String? audioUrl) async {
    if (_playingAudio) {
      return;
    }
    setState(() => _playingAudio = true);
    bool spoken = false;
    try {
      if (audioUrl != null && audioUrl.isNotEmpty) {
        spoken = await ref.read(wordAudioPlayerProvider).playUrl(audioUrl);
      }
      if (!spoken) {
        spoken = await ref.read(speakerProvider).speak(_term);
      }
    } finally {
      if (mounted) {
        setState(() => _playingAudio = false);
      }
    }

    if (!spoken && mounted) {
      final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        const SnackBar(
          content: Text(
            'Máy chưa có giọng đọc tiếng Anh. '
            'Vào Cài đặt → Chuyển văn bản thành giọng nói để tải giọng English (US).',
          ),
        ),
      );
    }
  }

  Future<void> _openCambridge() async {
    final Uri uri = cambridgeDictionaryUri(_term);
    final bool launched = await ref.read(externalLookupLauncherProvider)(uri);
    if (!launched && mounted) {
      final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        const SnackBar(content: Text('Không mở được trình duyệt để tra từ.')),
      );
    }
  }

  Future<void> _add() async {
    // Đang lưu thì bỏ qua lần bấm thứ hai.
    if (_saving || !_formKey.currentState!.validate()) {
      return;
    }
    final String? userId = ref.read(currentUserIdProvider);
    if (userId == null) {
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });

    // Lấy sẵn trước khi chờ mạng, phòng khi người dùng vuốt đóng bảng trong lúc đang lưu.
    final ProviderContainer container = ProviderScope.containerOf(context, listen: false);
    final FlashcardRepository repository = ref.read(flashcardRepositoryProvider);
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final NavigatorState navigator = Navigator.of(context);
    final DictionaryEntry? entry = ref.read(dictionaryLookupProvider(_term)).value?.entry;

    try {
      // Hỏi lại máy chủ ngay trước khi thêm: danh sách trên máy có thể cũ (vừa "Học bộ này" ở tab khác).
      final Set<String> known = await repository.fetchKnownTerms(userId);
      if (known.contains(_term)) {
        container.invalidate(knownTermsProvider);
        _showDuplicate();
        return;
      }
      // Ưu tiên câu lấy từ bài đọc nếu có; ngược lại dùng ví dụ từ từ điển.
      final String? exampleToSave = _trimOrNull(widget.example) ?? entry?.firstExample;
      final String source = entry != null ? freeDictionarySource : widget.defaultSource;
      await repository.addWord(
        userId,
        {
          'term': _term,
          'meaning_vi': _meaning.text.trim(),
          'part_of_speech': _trimOrNull(entry?.firstPartOfSpeech),
          'phonetic': entry?.phonetic,
          'definition_en': entry?.firstDefinition,
          'example_en': exampleToSave,
          'audio_url': entry?.audioUrl,
        },
        source: source,
      );
    } catch (error) {
      if (error is PostgrestException && error.code == '23505') {
        // Chỉ mục duy nhất (owner_id, lower(term)) chặn ở máy chủ.
        container.invalidate(knownTermsProvider);
        _showDuplicate();
        return;
      }
      if (mounted) {
        setState(() {
          _saving = false;
          _error = flashcardErrorMessage(error);
        });
      }
      return;
    }

    // Thêm xong: tải lại Thẻ của tôi, số thẻ cần ôn, từ đã có (để bài đọc tô từ này).
    refreshAfterCardChange(container);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(SnackBar(content: Text('Đã thêm "$_term". Thẻ đã vào danh sách ôn.')));
    if (mounted) {
      navigator.pop(true);
    }
  }

  void _showDuplicate() {
    if (!mounted) {
      return;
    }
    setState(() {
      _saving = false;
      _foundDuplicate = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final AsyncValue<Set<String>> known = ref.watch(knownTermsProvider);
    final AsyncValue<DictionaryLookupResult> lookup = ref.watch(dictionaryLookupProvider(_term));
    final DictionaryEntry? entry = lookup.value?.entry;
    final String? displayExample = _trimOrNull(widget.example) ?? entry?.firstExample;

    final Widget body;
    if (_foundDuplicate || (known.value?.contains(_term) ?? false)) {
      body = const _AlreadyAdded();
    } else if (known.hasError && !known.isLoading) {
      body = Row(
        children: [
          Expanded(
            child: Text(
              isServerError(known.error!)
                  ? 'Không kiểm tra được flashcard của bạn. Máy chủ báo lỗi, thử lại sau.'
                  : 'Không kiểm tra được flashcard của bạn. Kiểm tra mạng rồi thử lại.',
            ),
          ),
          TextButton(onPressed: () => ref.invalidate(knownTermsProvider), child: const Text('Thử lại')),
        ],
      );
    } else if (!known.hasValue) {
      body = const LinearProgressIndicator();
    } else {
      body = Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextFormField(
              controller: _meaning,
              decoration: const InputDecoration(labelText: 'Nghĩa tiếng Việt *', hintText: 'vd: thói quen'),
              maxLength: 200,
              autofocus: widget.meaningVi == null,
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _add(),
              validator: validateRequired,
            ),
            if (_error != null) ...[
              Text(
                _error!,
                style: TextStyle(color: theme.colorScheme.error),
                semanticsLabel: 'Lỗi: $_error',
              ),
              const SizedBox(height: 8),
            ],
            const SizedBox(height: 8),
            SubmitButton(label: 'Thêm vào flashcard', busy: _saving, onPressed: _add),
          ],
        ),
      );
    }

    return Padding(
      // Đẩy nội dung lên trên bàn phím.
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(_term, style: theme.textTheme.headlineSmall),
                      if (entry?.phonetic != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          entry!.phonetic!,
                          style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                        ),
                      ],
                    ],
                  ),
                ),
                IconButton(
                  icon: _playingAudio
                      ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.volume_up),
                  tooltip: 'Phát âm',
                  onPressed: _playingAudio ? null : () => _pronounce(entry?.audioUrl),
                ),
              ],
            ),
            const SizedBox(height: 8),
            _DictionarySection(
              lookup: lookup,
              onRetry: () => ref.invalidate(dictionaryLookupProvider(_term)),
              onOpenExternal: _openCambridge,
            ),
            if (displayExample != null) ...[
              const SizedBox(height: 8),
              Text(displayExample, style: theme.textTheme.bodyMedium?.copyWith(fontStyle: FontStyle.italic)),
            ],
            const SizedBox(height: 16),
            body,
          ],
        ),
      ),
    );
  }
}

class _DictionarySection extends StatelessWidget {
  const _DictionarySection({
    required this.lookup,
    required this.onRetry,
    required this.onOpenExternal,
  });

  final AsyncValue<DictionaryLookupResult> lookup;
  final VoidCallback onRetry;
  final VoidCallback onOpenExternal;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return lookup.when(
      loading: () => Row(
        children: [
          const SizedBox.square(dimension: 16, child: CircularProgressIndicator(strokeWidth: 2)),
          const SizedBox(width: 8),
          Expanded(child: Text('Đang tra từ điển...', style: theme.textTheme.bodySmall)),
        ],
      ),
      error: (_, _) => _LookupFallback(
        message: 'Không tra được từ điển. Kiểm tra mạng rồi thử lại.',
        onRetry: onRetry,
        onOpenExternal: onOpenExternal,
      ),
      data: (DictionaryLookupResult result) {
        switch (result.status) {
          case DictionaryLookupStatus.found:
            final DictionaryEntry entry = result.entry!;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final DictionaryMeaning m in entry.meanings)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text.rich(
                      TextSpan(
                        style: theme.textTheme.bodyMedium,
                        children: [
                          if (m.partOfSpeech.isNotEmpty)
                            TextSpan(
                              text: '(${m.partOfSpeech}) ',
                              style: TextStyle(
                                fontStyle: FontStyle.italic,
                                color: theme.colorScheme.primary,
                              ),
                            ),
                          TextSpan(text: m.definition),
                        ],
                      ),
                    ),
                  ),
              ],
            );
          case DictionaryLookupStatus.notFound:
            return _LookupFallback(
              message: 'Không tìm thấy trong từ điển.',
              onOpenExternal: onOpenExternal,
            );
          case DictionaryLookupStatus.error:
            return _LookupFallback(
              message: 'Không tra được từ điển. Kiểm tra mạng rồi thử lại.',
              onRetry: onRetry,
              onOpenExternal: onOpenExternal,
            );
          case DictionaryLookupStatus.serverError:
            return _LookupFallback(
              message: 'Từ điển đang bị lỗi. Thử lại sau.',
              onRetry: onRetry,
              onOpenExternal: onOpenExternal,
            );
        }
      },
    );
  }
}

class _LookupFallback extends StatelessWidget {
  const _LookupFallback({
    required this.message,
    required this.onOpenExternal,
    this.onRetry,
  });

  final String message;
  final VoidCallback onOpenExternal;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(message, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
        const SizedBox(height: 4),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            if (onRetry != null) TextButton(onPressed: onRetry, child: const Text('Thử lại')),
            TextButton.icon(
              onPressed: onOpenExternal,
              icon: const Icon(Icons.open_in_new, size: 18),
              label: const Text('Tra trên Cambridge'),
            ),
          ],
        ),
      ],
    );
  }
}

class _AlreadyAdded extends StatelessWidget {
  const _AlreadyAdded();

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Icon(Icons.check_circle, color: theme.colorScheme.primary),
            const SizedBox(width: 8),
            Expanded(child: Text('Đã có trong flashcard', style: theme.textTheme.titleMedium)),
          ],
        ),
        const SizedBox(height: 16),
        OutlinedButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Đóng')),
      ],
    );
  }
}
