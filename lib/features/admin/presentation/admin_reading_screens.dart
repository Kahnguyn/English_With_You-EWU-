import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/async_view.dart';
import '../../auth/presentation/auth_form.dart';
import '../../reading/domain/reading_text.dart';
import '../data/admin_repository.dart';
import '../domain/admin_forms.dart';
import '../providers/admin_providers.dart';
import 'admin_common.dart';

/// Danh sách bài đọc (Phase 8.2): thêm, sửa, xóa.
class AdminReadingsScreen extends ConsumerWidget {
  const AdminReadingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: const Text('Bài đọc')),
      floatingActionButton: FloatingActionButton.extended(
        // Bài mới mặc định đứng cuối danh sách.
        onPressed: () => context.push(
          '/admin/readings/new',
          extra: (ref.read(adminReadingsProvider).value?.fold<int>(0, (m, r) => r.sortOrder > m ? r.sortOrder : m) ?? 0) + 1,
        ),
        icon: const Icon(Icons.add),
        label: const Text('Thêm bài đọc'),
      ),
      body: AsyncView<List<AdminReading>>(
        value: ref.watch(adminReadingsProvider),
        isEmpty: (list) => list.isEmpty,
        emptyText: 'Chưa có bài đọc nào.\nBấm "Thêm bài đọc" để tạo.',
        onRetry: () => ref.invalidate(adminReadingsProvider),
        builder: (readings) => RefreshIndicator(
          onRefresh: () => waitForReload(ref.refresh(adminReadingsProvider.future)),
          child: ListView.separated(
            padding: const EdgeInsets.only(bottom: 88),
            itemCount: readings.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (context, i) {
              final reading = readings[i];
              final paragraphs = tokenizePassage(reading.content).length;
              return ListTile(
                title: Text(reading.title),
                subtitle: Text(
                  [if (reading.level != null) reading.level!, '$paragraphs đoạn', reading.source].join(' · '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                onTap: () => context.push('/admin/readings/new', extra: reading),
                trailing: IconButton(
                  tooltip: 'Xóa bài đọc',
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => deleteWithConfirm(
                    context,
                    ref,
                    title: 'Xóa bài đọc?',
                    message: 'Bài "${reading.title}" sẽ bị xóa, không khôi phục được. '
                        'Những thẻ người học đã thêm từ bài này vẫn giữ nguyên trong "Thẻ của tôi".',
                    doneText: 'Đã xóa bài "${reading.title}"',
                    delete: (repo) => repo.deleteReading(reading.id),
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

/// Thêm bài đọc, hoặc sửa [reading].
class ReadingFormScreen extends ConsumerStatefulWidget {
  const ReadingFormScreen({super.key, this.reading, this.nextSortOrder = 1});

  final AdminReading? reading;

  /// Thứ tự gợi ý cho bài mới.
  final int nextSortOrder;

  @override
  ConsumerState<ReadingFormScreen> createState() => _ReadingFormScreenState();
}

class _ReadingFormScreenState extends ConsumerState<ReadingFormScreen> with AdminFormState {
  late final _title = TextEditingController(text: widget.reading?.title);
  late final _level = TextEditingController(text: widget.reading?.level);
  late final _source = TextEditingController(text: widget.reading?.source ?? 'EWU tự viết');
  late final _content = TextEditingController(text: widget.reading?.content);
  late final _order = TextEditingController(text: '${widget.reading?.sortOrder ?? widget.nextSortOrder}');

  bool get _isEdit => widget.reading != null;

  @override
  void initState() {
    super.initState();
    _content.addListener(() => setState(() {})); // cập nhật số đoạn, số từ khi gõ
  }

  @override
  void dispose() {
    for (final c in [_title, _level, _source, _content, _order]) {
      c.dispose();
    }
    super.dispose();
  }

  void _save() => runSave(
        doneText: _isEdit ? 'Đã lưu bài đọc' : 'Đã thêm bài "${_title.text.trim()}"',
        save: (repo) => repo.saveReading(widget.reading?.id, {
          'title': _title.text.trim(),
          'level': emptyToNull(_level.text),
          'source': _source.text.trim(),
          'content': _content.text.trim(),
          'sort_order': int.parse(_order.text.trim()),
        }),
      );

  @override
  Widget build(BuildContext context) {
    final paragraphs = tokenizePassage(_content.text);
    final words = paragraphs.fold<int>(0, (n, p) => n + p.tokens.where((t) => t.isWord).length);
    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? 'Sửa bài đọc' : 'Thêm bài đọc')),
      body: Form(
        key: formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _title,
              decoration: const InputDecoration(labelText: 'Tên bài *', hintText: 'vd: A Day at the Beach'),
              maxLength: 100,
              validator: (v) => requiredField(v, 'tên bài'),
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
                    validator: (v) => int.tryParse(v?.trim() ?? '') == null ? 'Nhập một số nguyên' : null,
                  ),
                ),
              ],
            ),
            TextFormField(
              controller: _source,
              decoration: const InputDecoration(labelText: 'Nguồn *', hintText: 'vd: EWU tự viết'),
              maxLength: 200,
              validator: (v) => requiredField(v, 'nguồn'),
            ),
            TextFormField(
              controller: _content,
              decoration: InputDecoration(
                labelText: 'Nội dung *',
                hintText: 'Đoạn 1...\n\nĐoạn 2...',
                helperText: 'Các đoạn cách nhau bằng một dòng trống',
                // Ở vị trí counter để vẫn thấy khi ô đang báo lỗi (dòng lỗi thay chỗ helperText).
                counterText: paragraphs.isEmpty ? null : '${paragraphs.length} đoạn · $words từ',
                alignLabelWithHint: true,
                border: const OutlineInputBorder(),
              ),
              minLines: 8,
              maxLines: 20,
              validator: (v) => requiredField(v, 'nội dung'),
            ),
            FormErrorText(error),
            const SizedBox(height: 16),
            SubmitButton(label: _isEdit ? 'Lưu thay đổi' : 'Thêm bài đọc', busy: saving, onPressed: _save),
          ],
        ),
      ),
    );
  }
}
