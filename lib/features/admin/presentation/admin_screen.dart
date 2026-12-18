import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../providers/admin_providers.dart';

/// Lối vào khu quản trị. Router chỉ cho admin vào `/admin/...`; quyền thật nằm ở RLS.
class AdminScreen extends ConsumerWidget {
  const AdminScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final decks = ref.watch(adminDecksProvider).value;
    final lessons = ref.watch(adminLessonsProvider).value;
    final readings = ref.watch(adminReadingsProvider).value;
    return Scaffold(
      appBar: AppBar(title: const Text('Quản trị nội dung')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: ListTile(
              leading: const Icon(Icons.style),
              title: const Text('Bộ từ vựng'),
              subtitle: Text(decks == null ? 'Thêm, sửa, xóa bộ từ và từ vựng chung' : '${decks.length} bộ từ'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.push('/admin/decks'),
            ),
          ),
          Card(
            child: ListTile(
              leading: const Icon(Icons.menu_book),
              title: const Text('Bài ngữ pháp'),
              subtitle: Text(lessons == null ? 'Thêm, sửa, xóa bài và câu hỏi' : '${lessons.length} bài'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.push('/admin/grammar'),
            ),
          ),
          Card(
            child: ListTile(
              leading: const Icon(Icons.chrome_reader_mode),
              title: const Text('Bài đọc'),
              subtitle: Text(readings == null ? 'Thêm, sửa, xóa bài đọc chạm từ' : '${readings.length} bài'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.push('/admin/readings'),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Thay đổi ở đây áp dụng cho mọi người học ngay khi họ mở lại hoặc kéo để tải lại danh sách.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}
