import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'core/supabase/supabase_setup.dart';
import 'core/utils/no_auto_retry.dart';
import 'core/utils/study_day.dart';
import 'core/widgets/missing_config_app.dart';

/// Nơi app bắt đầu chạy.
Future<void> main() async {
  // Bước 1: bắt buộc gọi dòng này trước khi dùng các gói cần nói chuyện với Android.
  WidgetsFlutterBinding.ensureInitialized();

  // Bước 2: nạp danh sách múi giờ để tính "ngày học" theo giờ Việt Nam.
  initTimezones();

  // Bước 3: quên truyền env.json thì hiện màn hình hướng dẫn rồi dừng, không chạy tiếp.
  if (!isSupabaseConfigured) {
    debugPrint('Supabase: chưa cấu hình. Chạy với --dart-define-from-file=env.json');
    runApp(const MissingConfigApp());
    return;
  }

  // Bước 4: kết nối Supabase. Nếu lần trước đã đăng nhập thì phiên đăng nhập cũng được đọc lại ở đây.
  await initSupabase();

  // Bước 5: chạy app. ProviderScope là nơi Riverpod cất dữ liệu của mọi provider.
  runApp(
    const ProviderScope(
      retry: noAutoRetry, // xem giải thích trong file no_auto_retry.dart
      child: EwuApp(),
    ),
  );
}
