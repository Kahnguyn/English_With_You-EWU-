import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/async_view.dart';
import '../../auth/presentation/auth_form.dart';
import '../data/admin_repository.dart';
import '../domain/admin_forms.dart';
import '../providers/admin_providers.dart';
import 'admin_common.dart';

/// Danh sách bài ngữ pháp: thêm, sửa, xóa bài; chạm vào bài để quản lý câu hỏi.
class AdminLessonsScreen extends ConsumerWidget {
  const AdminLessonsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: const Text('Bài ngữ pháp')),
      floatingActionButton: FloatingActionButton.extended(
        // Bài mới mặc định đứng cuối danh sách.
        onPressed: () => context.push(
          '/admin/grammar/new',
          extra: (ref.read(adminLessonsProvider).value?.fold<int>(0, (m, l) => l.sortOrder > m ? l.sortOrder : m) ?? 0) + 1,
        ),
        icon: const Icon(Icons.add),
        label: const Text('Thêm bài'),
      ),
      body: AsyncView<List<AdminLesson>>(
        value: ref.watch(adminLessonsProvider),
        isEmpty: (list) => list.isEmpty,
        emptyText: 'Chưa có bài ngữ pháp nào.\nBấm "Thêm bài" để tạo.',
        onRetry: () => ref.invalidate(adminLessonsProvider),
        builder: (lessons) => RefreshIndicator(
          onRefresh: () => waitForReload(ref.refresh(adminLessonsProvider.future)),
          child: ListView.separated(
            padding: const EdgeInsets.only(bottom: 88),
            itemCount: lessons.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (context, i) {
              final lesson = lessons[i];
              return ListTile(
                title: Text(lesson.title),
                subtitle: Text([if (lesson.level != null) lesson.level!, '${lesson.exerciseCount} câu hỏi'].join(' · ')),
                onTap: () => context.push('/admin/grammar/${lesson.id}'),
                trailing: PopupMenuButton<String>(
                  tooltip: 'Tùy chọn',
                  onSelected: (action) => action == 'edit'
                      ? context.push('/admin/grammar/new', extra: lesson)
                      : deleteWithConfirm(
                          context,
                          ref,
                          title: 'Xóa bài?',
                          message: 'Bài "${lesson.title}" và ${lesson.exerciseCount} câu hỏi sẽ bị xóa. '
                              'Kết quả làm bài của MỌI người học với bài này cũng bị xóa theo, không khôi phục được.',
                          doneText: 'Đã xóa bài "${lesson.title}"',
                          delete: (repo) => repo.deleteLesson(lesson.id),
                        ),
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 'edit', child: Text('Sửa bài')),
                    PopupMenuItem(value: 'delete', child: Text('Xóa bài')),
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

/// Thêm bài ngữ pháp, hoặc sửa [lesson].
class LessonFormScreen extends ConsumerStatefulWidget {
  const LessonFormScreen({super.key, this.lesson, this.nextSortOrder = 1});

  final AdminLesson? lesson;

  /// Thứ tự gợi ý cho bài mới.
  final int nextSortOrder;

  @override
  ConsumerState<LessonFormScreen> createState() => _LessonFormScreenState();
}

class _LessonFormScreenState extends ConsumerState<LessonFormScreen> with AdminFormState {
  late final _title = TextEditingController(text: widget.lesson?.title);
  late final _level = TextEditingController(text: widget.lesson?.level);
  late final _summary = TextEditingController(text: widget.lesson?.summary);
  late final _content = TextEditingController(text: widget.lesson?.content);
  late final _order = TextEditingController(text: '${widget.lesson?.sortOrder ?? widget.nextSortOrder}');

  bool get _isEdit => widget.lesson != null;

  @override
  void dispose() {
    for (final c in [_title, _level, _summary, _content, _order]) {
      c.dispose();
    }
    super.dispose();
  }

  void _save() => runSave(
        doneText: _isEdit ? 'Đã lưu bài' : 'Đã thêm bài "${_title.text.trim()}"',
        save: (repo) => repo.saveLesson(widget.lesson?.id, {
          'title': _title.text.trim(),
          'level': emptyToNull(_level.text),
          'summary': emptyToNull(_summary.text),
          'content': _content.text.trim(),
          'sort_order': int.parse(_order.text.trim()),
        }),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? 'Sửa bài' : 'Thêm bài')),
      body: Form(
        key: formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _title,
              decoration: const InputDecoration(labelText: 'Tên bài *', hintText: 'vd: Present Continuous – Hiện tại tiếp diễn'),
              maxLength: 100,
              validator: (v) => requiredField(v, 'tên bài'),
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _level,
                    decoration: const InputDecoration(labelText: 'Trình độ', hintText: 'vd: A1'),
                    maxLength: 10,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _order,
                    decoration: const InputDecoration(labelText: 'Thứ tự *'),
                    keyboardType: TextInputType.number,
                    validator: (v) => int.tryParse(v?.trim() ?? '') == null ? 'Nhập một số nguyên' : null,
                  ),
                ),
              ],
            ),
            TextFormField(
              controller: _summary,
              decoration: const InputDecoration(labelText: 'Tóm tắt'),
              maxLength: 200,
            ),
            TextFormField(
              controller: _content,
              decoration: const InputDecoration(
                labelText: 'Lý thuyết *',
                hintText: '## Tiêu đề\n- Gạch đầu dòng\n*chữ nghiêng*',
                alignLabelWithHint: true,
                border: OutlineInputBorder(),
              ),
              minLines: 8,
              maxLines: 20,
              validator: (v) => requiredField(v, 'lý thuyết'),
            ),
            FormErrorText(error),
            const SizedBox(height: 16),
            SubmitButton(label: _isEdit ? 'Lưu thay đổi' : 'Thêm bài', busy: saving, onPressed: _save),
          ],
        ),
      ),
    );
  }
}

/// Câu hỏi của một bài: thêm, sửa, xóa.
class AdminExercisesScreen extends ConsumerWidget {
  const AdminExercisesScreen({super.key, required this.lessonId});

  final String lessonId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final title = ref.watch(adminLessonsProvider).value?.where((l) => l.id == lessonId).firstOrNull?.title;
    final exercises = ref.watch(adminExercisesProvider(lessonId));
    return Scaffold(
      appBar: AppBar(title: Text(title ?? 'Câu hỏi')),
      floatingActionButton: FloatingActionButton.extended(
        // Câu mới mặc định đứng cuối bài.
        onPressed: () => context.push(
          '/admin/grammar/$lessonId/edit',
          extra: (exercises.value?.fold<int>(0, (m, e) => e.sortOrder > m ? e.sortOrder : m) ?? 0) + 1,
        ),
        icon: const Icon(Icons.add),
        label: const Text('Thêm câu hỏi'),
      ),
      body: AsyncView<List<AdminExercise>>(
        value: exercises,
        isEmpty: (list) => list.isEmpty,
        emptyText: 'Bài này chưa có câu hỏi.\nBấm "Thêm câu hỏi" để tạo.',
        onRetry: () => ref.invalidate(adminExercisesProvider(lessonId)),
        builder: (list) => RefreshIndicator(
          onRefresh: () => waitForReload(ref.refresh(adminExercisesProvider(lessonId).future)),
          child: ListView.separated(
            padding: const EdgeInsets.only(bottom: 88),
            itemCount: list.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (context, i) {
              final exercise = list[i];
              final answers = ExerciseDraft.fromPayload(exercise.type, exercise.prompt, exercise.payload).accepted;
              return ListTile(
                leading: CircleAvatar(child: Text('${exercise.sortOrder}')),
                title: Text(exercise.prompt, maxLines: 2, overflow: TextOverflow.ellipsis),
                subtitle: Text(
                  '${exerciseTypeLabels[exercise.type] ?? exercise.type} · Đáp án: ${answers.isEmpty ? '–' : answers.first}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                onTap: () => context.push('/admin/grammar/$lessonId/edit', extra: exercise),
                trailing: IconButton(
                  tooltip: 'Xóa câu hỏi',
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => deleteWithConfirm(
                    context,
                    ref,
                    title: 'Xóa câu hỏi?',
                    message: 'Câu "${exercise.prompt}" sẽ bị xóa. Kết quả làm câu này của MỌI người học '
                        'cũng bị xóa theo, không khôi phục được.',
                    doneText: 'Đã xóa câu hỏi',
                    delete: (repo) => repo.deleteExercise(exercise.id),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Thêm câu hỏi vào bài [lessonId], hoặc sửa [exercise]. Ô nhập đổi theo dạng bài và sinh đúng `payload`.
class ExerciseFormScreen extends ConsumerStatefulWidget {
  const ExerciseFormScreen({super.key, required this.lessonId, this.exercise, this.nextSortOrder = 1});

  final String lessonId;
  final AdminExercise? exercise;

  /// Thứ tự gợi ý cho câu mới.
  final int nextSortOrder;

  @override
  ConsumerState<ExerciseFormScreen> createState() => _ExerciseFormScreenState();
}

class _ExerciseFormScreenState extends ConsumerState<ExerciseFormScreen> with AdminFormState {
  late final ExerciseDraft _initial = widget.exercise == null
      ? const ExerciseDraft(type: 'fill_blank', prompt: '')
      : ExerciseDraft.fromPayload(widget.exercise!.type, widget.exercise!.prompt, widget.exercise!.payload);

  late String _type = _initial.type;
  late final _prompt = TextEditingController(text: _initial.prompt);
  late final _answers = TextEditingController(text: _initial.accepted.join('\n'));
  late final _options = TextEditingController(text: _initial.options.join('\n'));
  late final _explanation = TextEditingController(text: _initial.explanation);
  late final _order = TextEditingController(text: '${widget.exercise?.sortOrder ?? widget.nextSortOrder}');
  late String? _correctOption = _initial.type == 'multiple_choice' && _initial.accepted.isNotEmpty ? _initial.accepted.first : null;
  late List<String> _tokens = _initial.tokens;

  bool get _isEdit => widget.exercise != null;

  @override
  void dispose() {
    for (final c in [_prompt, _answers, _options, _explanation, _order]) {
      c.dispose();
    }
    super.dispose();
  }

  ExerciseDraft get _draft => ExerciseDraft(
        type: _type,
        prompt: _prompt.text.trim(),
        accepted: _type == 'multiple_choice' ? [?_correctOption] : splitLines(_answers.text),
        options: _type == 'multiple_choice' ? splitLines(_options.text) : const [],
        tokens: _type == 'reorder' ? _tokens : const [],
        explanation: _explanation.text,
      );

  /// Câu sắp xếp: mảnh từ lấy từ câu đúng đầu tiên. Đổi câu thì trộn lại; bấm "Trộn lại" để đổi thứ tự.
  void _rescramble() {
    final answers = splitLines(_answers.text);
    setState(() => _tokens = answers.isEmpty ? const [] : scrambleSentence(answers.first));
  }

  void _onAnswersChanged(String _) {
    if (_type != 'reorder') return;
    final answers = splitLines(_answers.text);
    final first = answers.isEmpty ? <String>[] : answers.first.split(RegExp(r'\s+'));
    final same = first.length == _tokens.length && ([...first]..sort()).join(' ') == ([..._tokens]..sort()).join(' ');
    if (!same) _rescramble();
  }

  void _setType(String? type) {
    if (type == null) return;
    setState(() {
      _type = type;
      if (type == 'reorder' && _prompt.text.trim().isEmpty) _prompt.text = 'Sắp xếp thành câu đúng';
    });
    if (type == 'reorder') _onAnswersChanged('');
  }

  void _save() {
    final draft = _draft;
    runSave(
      extraCheck: draft.validate,
      doneText: _isEdit ? 'Đã lưu câu hỏi' : 'Đã thêm câu hỏi',
      save: (repo) => repo.saveExercise(widget.exercise?.id, widget.lessonId, {
        'type': draft.type,
        'prompt': draft.prompt,
        'payload': draft.toPayload(),
        'sort_order': int.parse(_order.text.trim()),
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final options = splitLines(_options.text).toSet().toList();
    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? 'Sửa câu hỏi' : 'Thêm câu hỏi')),
      body: Form(
        key: formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 2,
                  child: DropdownButtonFormField<String>(
                    initialValue: _type,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Dạng câu hỏi'),
                    items: [
                      for (final e in exerciseTypeLabels.entries) DropdownMenuItem(value: e.key, child: Text(e.value)),
                    ],
                    onChanged: _setType,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _order,
                    decoration: const InputDecoration(labelText: 'Thứ tự *'),
                    keyboardType: TextInputType.number,
                    validator: (v) => int.tryParse(v?.trim() ?? '') == null ? 'Nhập số' : null,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _prompt,
              decoration: InputDecoration(
                labelText: 'Đề bài *',
                hintText: switch (_type) {
                  'fill_blank' => 'vd: She ___ (go) to school by bike.',
                  'multiple_choice' => 'vd: ___ your brother play football?',
                  _ => 'vd: Sắp xếp thành câu đúng',
                },
                helperText: _type == 'fill_blank' ? 'Dùng ___ (3 dấu gạch dưới) cho chỗ trống' : null,
              ),
              maxLength: 300,
              maxLines: 3,
              minLines: 1,
              validator: (v) => requiredField(v, 'đề bài'),
            ),
            if (_type == 'multiple_choice') ...[
              TextFormField(
                controller: _options,
                onChanged: (_) => setState(() {
                  if (!splitLines(_options.text).contains(_correctOption)) _correctOption = null;
                }),
                decoration: const InputDecoration(
                  labelText: 'Phương án * (mỗi dòng một phương án)',
                  hintText: 'Do\nDoes\nIs',
                  alignLabelWithHint: true,
                ),
                minLines: 3,
                maxLines: 6,
              ),
              const SizedBox(height: 16),
              Text('Đáp án đúng *', style: theme.textTheme.labelLarge),
              if (options.isEmpty)
                Text('Nhập phương án ở trên trước.', style: theme.textTheme.bodySmall)
              else
                Wrap(
                  spacing: 8,
                  children: [
                    for (final o in options)
                      ChoiceChip(
                        label: Text(o),
                        selected: _correctOption == o,
                        onSelected: (_) => setState(() => _correctOption = o),
                      ),
                  ],
                ),
            ] else ...[
              TextFormField(
                controller: _answers,
                onChanged: _onAnswersChanged,
                decoration: InputDecoration(
                  labelText: _type == 'reorder'
                      ? 'Câu đúng * (mỗi dòng một cách sắp xếp đúng)'
                      : 'Đáp án chấp nhận * (mỗi dòng một đáp án)',
                  hintText: _type == 'reorder' ? 'I drink coffee every morning' : "don't like\ndo not like",
                  helperText: 'Dòng đầu tiên là đáp án hiện cho người học khi trả lời sai',
                  alignLabelWithHint: true,
                ),
                minLines: 2,
                maxLines: 6,
              ),
              if (_type == 'reorder') ...[
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(child: Text('Mảnh từ người học thấy', style: theme.textTheme.labelLarge)),
                    TextButton.icon(onPressed: _rescramble, icon: const Icon(Icons.shuffle), label: const Text('Trộn lại')),
                  ],
                ),
                if (_tokens.isEmpty)
                  Text('Nhập câu đúng ở trên, app tự tách và trộn từ.', style: theme.textTheme.bodySmall)
                else
                  Wrap(spacing: 6, runSpacing: 6, children: [for (final t in _tokens) Chip(label: Text(t))]),
              ],
            ],
            const SizedBox(height: 16),
            TextFormField(
              controller: _explanation,
              decoration: const InputDecoration(
                labelText: 'Giải thích (hiện khi trả lời sai)',
                alignLabelWithHint: true,
              ),
              maxLength: 500,
              minLines: 2,
              maxLines: 5,
            ),
            FormErrorText(error),
            const SizedBox(height: 16),
            SubmitButton(label: _isEdit ? 'Lưu thay đổi' : 'Thêm câu hỏi', busy: saving, onPressed: _save),
          ],
        ),
      ),
    );
  }
}
