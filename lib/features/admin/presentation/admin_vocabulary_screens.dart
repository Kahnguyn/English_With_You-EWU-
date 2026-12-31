import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/async_view.dart';
import '../../auth/presentation/auth_form.dart';
import '../../flashcard/presentation/card_form_screen.dart' show partsOfSpeech;
import '../data/admin_repository.dart';
import '../domain/admin_forms.dart';
import '../providers/admin_providers.dart';
import 'admin_common.dart';

/// Danh sách bộ từ chung: thêm, sửa, xóa bộ; chạm vào bộ để quản lý từ.
class AdminDecksScreen extends ConsumerWidget {
  const AdminDecksScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: const Text('Bộ từ vựng')),
      floatingActionButton: FloatingActionButton.extended(
        // Bộ mới mặc định đứng cuối danh sách.
        onPressed: () => context.push(
          '/admin/decks/new',
          extra: (ref.read(adminDecksProvider).value?.fold<int>(0, (m, d) => d.sortOrder > m ? d.sortOrder : m) ?? 0) + 1,
        ),
        icon: const Icon(Icons.add),
        label: const Text('Thêm bộ từ'),
      ),
      body: AsyncView<List<AdminDeck>>(
        value: ref.watch(adminDecksProvider),
        isEmpty: (list) => list.isEmpty,
        emptyText: 'Chưa có bộ từ nào.\nBấm "Thêm bộ từ" để tạo.',
        onRetry: () => ref.invalidate(adminDecksProvider),
        builder: (decks) => RefreshIndicator(
          onRefresh: () => waitForReload(ref.refresh(adminDecksProvider.future)),
          child: ListView.separated(
            padding: const EdgeInsets.only(bottom: 88),
            itemCount: decks.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (context, i) {
              final deck = decks[i];
              return ListTile(
                title: Text(deck.title),
                subtitle: Text([if (deck.level != null) deck.level!, '${deck.wordCount} từ'].join(' · ')),
                onTap: () => context.push('/admin/decks/${deck.id}'),
                trailing: PopupMenuButton<String>(
                  tooltip: 'Tùy chọn',
                  onSelected: (action) => action == 'edit'
                      ? context.push('/admin/decks/new', extra: deck)
                      : deleteWithConfirm(
                          context,
                          ref,
                          title: 'Xóa bộ từ?',
                          message: 'Bộ "${deck.title}" và ${deck.wordCount} từ trong bộ sẽ bị xóa. '
                              'Tiến độ ôn của MỌI người học với các từ này cũng bị xóa theo, không khôi phục được.',
                          doneText: 'Đã xóa bộ "${deck.title}"',
                          delete: (repo) => repo.deleteDeck(deck.id),
                        ),
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 'edit', child: Text('Sửa bộ từ')),
                    PopupMenuItem(value: 'delete', child: Text('Xóa bộ từ')),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Thêm bộ từ chung, hoặc sửa [deck].
class DeckFormScreen extends ConsumerStatefulWidget {
  const DeckFormScreen({super.key, this.deck, this.nextSortOrder = 1});

  final AdminDeck? deck;

  /// Thứ tự gợi ý cho bộ mới.
  final int nextSortOrder;

  @override
  ConsumerState<DeckFormScreen> createState() => _DeckFormScreenState();
}

class _DeckFormScreenState extends ConsumerState<DeckFormScreen> with AdminFormState {
  late final _title = TextEditingController(text: widget.deck?.title);
  late final _description = TextEditingController(text: widget.deck?.description);
  late final _level = TextEditingController(text: widget.deck?.level);
  late final _order = TextEditingController(text: '${widget.deck?.sortOrder ?? widget.nextSortOrder}');

  bool get _isEdit => widget.deck != null;

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _level.dispose();
    _order.dispose();
    super.dispose();
  }

  void _save() => runSave(
        doneText: _isEdit ? 'Đã lưu bộ từ' : 'Đã thêm bộ "${_title.text.trim()}"',
        save: (repo) => repo.saveDeck(widget.deck?.id, {
          'title': _title.text.trim(),
          'description': emptyToNull(_description.text),
          'level': emptyToNull(_level.text),
          'sort_order': int.parse(_order.text.trim()),
        }),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? 'Sửa bộ từ' : 'Thêm bộ từ')),
      body: Form(
        key: formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _title,
              decoration: const InputDecoration(labelText: 'Tên bộ từ *', hintText: 'vd: Food & Drink'),
              maxLength: 80,
              validator: (v) => requiredField(v, 'tên bộ từ'),
            ),
            TextFormField(
              controller: _description,
              decoration: const InputDecoration(labelText: 'Mô tả', hintText: 'vd: Từ vựng ăn uống'),
              maxLength: 200,
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _level,
                    decoration: const InputDecoration(labelText: 'Trình độ', hintText: 'vd: A2'),
                    maxLength: 10,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _order,
                    decoration: const InputDecoration(labelText: 'Thứ tự *'),
                    keyboardType: TextInputType.number,
                    validator: _validateOrder,
                  ),
                ),
              ],
            ),
            FormErrorText(error),
            const SizedBox(height: 16),
            SubmitButton(label: _isEdit ? 'Lưu thay đổi' : 'Thêm bộ từ', busy: saving, onPressed: _save),
          ],
        ),
      ),
    );
  }
}

String? _validateOrder(String? v) => int.tryParse(v?.trim() ?? '') == null ? 'Nhập một số nguyên' : null;

/// Từ của một bộ chung: tìm kiếm, thêm, sửa, xóa.
class AdminWordsScreen extends ConsumerStatefulWidget {
  const AdminWordsScreen({super.key, required this.deckId});

  final String deckId;

  @override
  ConsumerState<AdminWordsScreen> createState() => _AdminWordsScreenState();
}

class _AdminWordsScreenState extends ConsumerState<AdminWordsScreen> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final deckTitle = ref
        .watch(adminDecksProvider)
        .value
        ?.where((d) => d.id == widget.deckId)
        .firstOrNull
        ?.title;
    final words = ref.watch(adminWordsProvider(widget.deckId));
    return Scaffold(
      appBar: AppBar(title: Text(deckTitle ?? 'Từ vựng')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/admin/decks/${widget.deckId}/edit'),
        icon: const Icon(Icons.add),
        label: const Text('Thêm từ'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: TextField(
              controller: _search,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                hintText: 'Tìm theo từ hoặc nghĩa',
                border: const OutlineInputBorder(),
                isDense: true,
                suffixIcon: _search.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Xóa tìm kiếm',
                        icon: const Icon(Icons.clear),
                        onPressed: () => setState(_search.clear),
                      ),
              ),
            ),
          ),
          Expanded(
            child: AsyncView<List<AdminWord>>(
              value: words,
              isEmpty: (list) => list.isEmpty,
              emptyText: 'Bộ này chưa có từ nào.\nBấm "Thêm từ" để tạo.',
              onRetry: () => ref.invalidate(adminWordsProvider(widget.deckId)),
              builder: (list) {
                final shown = [
                  for (final w in list)
                    if (matchesSearch(_search.text, [w.term, w.meaningVi])) w,
                ];
                if (shown.isEmpty) {
                  return Center(child: Text('Không có từ nào khớp "${_search.text.trim()}"'));
                }
                return RefreshIndicator(
                  onRefresh: () => waitForReload(ref.refresh(adminWordsProvider(widget.deckId).future)),
                  child: ListView.separated(
                    padding: const EdgeInsets.only(bottom: 88),
                    itemCount: shown.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (context, i) {
                      final word = shown[i];
                      return ListTile(
                        title: Text(word.partOfSpeech == null ? word.term : '${word.term}  (${word.partOfSpeech})'),
                        subtitle: Text(word.meaningVi ?? '', maxLines: 2, overflow: TextOverflow.ellipsis),
                        onTap: () => context.push('/admin/decks/${widget.deckId}/edit', extra: word),
                        trailing: IconButton(
                          tooltip: 'Xóa từ',
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () => deleteWithConfirm(
                            context,
                            ref,
                            title: 'Xóa từ?',
                            message: 'Từ "${word.term}" sẽ bị xóa khỏi bộ. Thẻ ôn và lịch sử ôn của MỌI người học '
                                'với từ này cũng bị xóa theo, không khôi phục được.',
                            doneText: 'Đã xóa "${word.term}"',
                            delete: (repo) => repo.deleteWord(word.id),
                          ),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// Thêm từ vào bộ [deckId], hoặc sửa [word].
class WordFormScreen extends ConsumerStatefulWidget {
  const WordFormScreen({super.key, required this.deckId, this.word});

  final String deckId;
  final AdminWord? word;

  @override
  ConsumerState<WordFormScreen> createState() => _WordFormScreenState();
}

class _WordFormScreenState extends ConsumerState<WordFormScreen> with AdminFormState {
  late final _term = TextEditingController(text: widget.word?.term);
  late final _meaning = TextEditingController(text: widget.word?.meaningVi);
  late final _phonetic = TextEditingController(text: widget.word?.phonetic);
  late final _definition = TextEditingController(text: widget.word?.definitionEn);
  late final _example = TextEditingController(text: widget.word?.exampleEn);
  late String? _partOfSpeech =
      partsOfSpeech.containsKey(widget.word?.partOfSpeech) ? widget.word?.partOfSpeech : null;

  bool get _isEdit => widget.word != null;

  @override
  void dispose() {
    for (final c in [_term, _meaning, _phonetic, _definition, _example]) {
      c.dispose();
    }
    super.dispose();
  }

  void _save() => runSave(
        doneText: _isEdit ? 'Đã lưu "${_term.text.trim()}"' : 'Đã thêm "${_term.text.trim()}". Người học thấy ngay.',
        save: (repo) => repo.saveWord(widget.word?.id, widget.deckId, {
          'term': _term.text.trim(),
          'meaning_vi': _meaning.text.trim(),
          'part_of_speech': _partOfSpeech,
          'phonetic': emptyToNull(_phonetic.text),
          'definition_en': emptyToNull(_definition.text),
          'example_en': emptyToNull(_example.text),
        }),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? 'Sửa từ' : 'Thêm từ')),
      body: Form(
        key: formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _term,
              decoration: const InputDecoration(labelText: 'Từ tiếng Anh *', hintText: 'vd: deadline'),
              maxLength: 60,
              validator: (v) => requiredField(v, 'từ tiếng Anh'),
            ),
            TextFormField(
              controller: _meaning,
              decoration: const InputDecoration(labelText: 'Nghĩa tiếng Việt *', hintText: 'vd: hạn chót'),
              maxLength: 200,
              validator: (v) => requiredField(v, 'nghĩa tiếng Việt'),
            ),
            DropdownButtonFormField<String?>(
              initialValue: _partOfSpeech,
              decoration: const InputDecoration(labelText: 'Loại từ'),
              isExpanded: true,
              items: [
                const DropdownMenuItem(value: null, child: Text('Không chọn')),
                for (final e in partsOfSpeech.entries) DropdownMenuItem(value: e.key, child: Text(e.value)),
              ],
              onChanged: (v) => setState(() => _partOfSpeech = v),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _phonetic,
              decoration: const InputDecoration(labelText: 'Phiên âm', hintText: 'vd: /ˈdedlaɪn/'),
              maxLength: 60,
            ),
            TextFormField(
              controller: _definition,
              decoration: const InputDecoration(labelText: 'Định nghĩa tiếng Anh'),
              maxLength: 300,
              maxLines: 3,
              minLines: 1,
            ),
            TextFormField(
              controller: _example,
              decoration: const InputDecoration(labelText: 'Câu ví dụ (tiếng Anh)'),
              maxLength: 300,
              maxLines: 3,
              minLines: 1,
            ),
            FormErrorText(error),
            const SizedBox(height: 16),
            SubmitButton(label: _isEdit ? 'Lưu thay đổi' : 'Thêm từ', busy: saving, onPressed: _save),
          ],
        ),
      ),
    );
  }
}
