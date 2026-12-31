import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../auth/presentation/auth_form.dart';
import '../../auth/providers/auth_providers.dart';
import '../data/flashcard_repository.dart';
import '../domain/term.dart';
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

  /// Đang sửa thẻ mà không đụng tới ô "Từ tiếng Anh": giữ nguyên cách viết cũ, không cần kiểm tra trùng.
  bool get _termUnchanged => _isEdit && _term.text.trim() == widget.word!.term;

  /// Kiểm tra ô "Từ tiếng Anh": không để trống, và phải có chữ cái (không nhận "123" hay "...").
  String? _validateTerm(String? value) {
    final String? emptyError = validateRequired(value);
    if (emptyError != null) {
      return emptyError;
    }
    if (!_termUnchanged && normalizeTerm(value!) == null) {
      return 'Nhập một từ tiếng Anh';
    }
    return null;
  }

  @override
  void dispose() {
    _term.dispose();
    _meaning.dispose();
    _example.dispose();
    super.dispose();
  }

  /// Bấm nút "Thêm thẻ" hoặc "Lưu thay đổi".
  Future<void> _save() async {
    // Lần bấm thứ hai có thể tới trước khi nút kịp bị làm mờ.
    if (_saving) {
      return;
    }

    // Bước 1: kiểm tra các ô nhập. Có ô sai thì ô đó tự hiện lỗi màu đỏ và mình dừng ở đây.
    if (!_formKey.currentState!.validate()) {
      return;
    }
    final String? userId = ref.read(currentUserIdProvider);
    if (userId == null) {
      return;
    }

    // Bước 2: gom dữ liệu trong các ô. Câu ví dụ để trống thì lưu null.
    // Từ được chuẩn hóa bằng normalizeTerm(), cùng một quy tắc với bài đọc và tra từ.
    // Nhờ vậy "Habit.", "habit" và " HABIT " được coi là một từ.
    final String typedTerm = _term.text.trim();
    final String term = _termUnchanged ? typedTerm : normalizeTerm(typedTerm)!;
    final String meaning = _meaning.text.trim();
    final String exampleText = _example.text.trim();
    String? example;
    if (exampleText.isNotEmpty) {
      example = exampleText;
    }
    final Map<String, String?> fields = {
      'term': term,
      'meaning_vi': meaning,
      'part_of_speech': _partOfSpeech,
      'example_en': example,
    };

    // Bước 3: hiện vòng xoay trên nút và xóa lỗi cũ.
    setState(() {
      _saving = true;
      _error = null;
    });

    // Lấy sẵn trước khi chờ mạng, phòng khi người dùng bấm Quay lại trong lúc đang lưu.
    final ProviderContainer container = ProviderScope.containerOf(context, listen: false);
    final FlashcardRepository repository = ref.read(flashcardRepositoryProvider);

    // Bước 4: kiểm tra trùng rồi gửi lên máy chủ.
    try {
      // Chỉ sửa cách viết của chính từ này ("Habit." thành "habit") thì không phải là trùng.
      final bool isSameWord = _isEdit && normalizeTerm(widget.word!.term) == term;
      if (!_termUnchanged && !isSameWord) {
        final Set<String> knownTerms = await repository.fetchKnownTerms(userId);
        if (knownTerms.contains(term)) {
          // Tải lại danh sách: có thể thẻ đã được lưu ở lần bấm trước mà app không nhận được trả lời.
          refreshAfterCardChange(container);
          if (mounted) {
            setState(() {
              _saving = false;
              _error = duplicateCardMessage;
            });
          }
          return;
        }
      }

      if (_isEdit) {
        await repository.updateWord(widget.word!.id, fields);
      } else {
        await repository.addWord(userId, fields);
      }
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _saving = false;
        _error = flashcardErrorMessage(error);
      });
      return;
    }

    // Bước 5: lưu xong thì tải lại danh sách thẻ và số liệu, kể cả khi màn hình đã đóng.
    refreshAfterCardChange(container);
    if (!mounted) {
      return;
    }

    // Bước 6: báo cho người dùng rồi quay về danh sách.
    String message = 'Đã thêm "$term". Thẻ đã vào danh sách ôn.';
    if (_isEdit) {
      message = 'Đã lưu thay đổi';
    }
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
    context.pop();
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
              validator: _validateTerm,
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
              // Cho ô này giãn đúng bằng chiều ngang màn hình. Thiếu dòng này thì tên loại từ dài
              // ("Cụm động từ (phrasal verb)") bị tràn ra ngoài trên điện thoại nhỏ hoặc khi phóng to chữ.
              isExpanded: true,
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
