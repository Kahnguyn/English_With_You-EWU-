import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../auth/presentation/auth_form.dart';
import '../../auth/providers/auth_providers.dart';
import '../data/flashcard_repository.dart';
import '../providers/flashcard_providers.dart';

/// Stored value (same as the seed) → label.
const partsOfSpeech = {
  'noun': 'Danh từ (noun)',
  'verb': 'Động từ (verb)',
  'adjective': 'Tính từ (adjective)',
  'adverb': 'Trạng từ (adverb)',
  'phrasal verb': 'Cụm động từ (phrasal verb)',
  'idiom': 'Thành ngữ (idiom)',
};

/// Create a card in "Thẻ của tôi", or edit [word].
class CardFormScreen extends ConsumerStatefulWidget {
  const CardFormScreen({super.key, this.word});

  final Word? word;

  @override
  ConsumerState<CardFormScreen> createState() => _CardFormScreenState();
}

class _CardFormScreenState extends ConsumerState<CardFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _term = TextEditingController(text: widget.word?.term);
  late final _meaning = TextEditingController(text: widget.word?.meaningVi);
  late final _example = TextEditingController(text: widget.word?.exampleEn);
  late String? _partOfSpeech = partsOfSpeech.containsKey(widget.word?.partOfSpeech) ? widget.word?.partOfSpeech : null;
  var _saving = false;
  String? _error;

  bool get _isEdit => widget.word != null;

  @override
  void dispose() {
    _term.dispose();
    _meaning.dispose();
    _example.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final userId = ref.read(currentUserIdProvider);
    if (userId == null) return;
    final example = _example.text.trim();
    final fields = {
      'term': _term.text.trim(),
      'meaning_vi': _meaning.text.trim(),
      'part_of_speech': _partOfSpeech,
      'example_en': example.isEmpty ? null : example,
    };
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final repo = ref.read(flashcardRepositoryProvider);
      if (_isEdit) {
        await repo.updateWord(widget.word!.id, fields);
      } else {
        await repo.addWord(userId, fields);
      }
      refreshAfterCardChange(ref);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(_isEdit ? 'Đã lưu thay đổi' : 'Đã thêm "${fields['term']}". Thẻ có trong lượt ôn hôm nay.'),
      ));
      context.pop();
    } catch (e) {
      setState(() {
        _saving = false;
        _error = flashcardErrorMessage(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? 'Sửa thẻ' : 'Thêm thẻ')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _term,
              decoration: const InputDecoration(labelText: 'Từ tiếng Anh *', hintText: 'vd: deadline'),
              maxLength: 60,
              textInputAction: TextInputAction.next,
              validator: validateRequired,
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _meaning,
              decoration: const InputDecoration(labelText: 'Nghĩa tiếng Việt *', hintText: 'vd: hạn chót'),
              maxLength: 200,
              textInputAction: TextInputAction.next,
              validator: validateRequired,
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<String?>(
              initialValue: _partOfSpeech,
              decoration: const InputDecoration(labelText: 'Loại từ'),
              items: [
                const DropdownMenuItem(value: null, child: Text('Không chọn')),
                for (final e in partsOfSpeech.entries) DropdownMenuItem(value: e.key, child: Text(e.value)),
              ],
              onChanged: (v) => setState(() => _partOfSpeech = v),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _example,
              decoration: const InputDecoration(
                labelText: 'Câu ví dụ (tiếng Anh)',
                hintText: 'vd: The deadline is Friday.',
              ),
              maxLength: 300,
              maxLines: 3,
              minLines: 1,
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
                semanticsLabel: 'Lỗi: $_error',
              ),
            ],
            const SizedBox(height: 16),
            SubmitButton(label: _isEdit ? 'Lưu thay đổi' : 'Thêm thẻ', busy: _saving, onPressed: _save),
          ],
        ),
      ),
    );
  }
}
