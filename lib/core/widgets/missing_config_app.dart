import 'package:material_ui/material_ui.dart';

/// App thay thế, chỉ hiện khi chạy app mà QUÊN truyền file env.json.
///
/// Trước đây trường hợp này làm app hiện màn hình đỏ (bản debug) hoặc màn hình xám trống (bản release),
/// người mới tải code về không biết sai ở đâu. Giờ app nói rõ phải làm gì.
class MissingConfigApp extends StatelessWidget {
  const MissingConfigApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: EdgeInsets.all(24),
              child: Text(
                'App chưa có cấu hình Supabase.\n\n'
                '1. Chép file env.example.json thành env.json.\n'
                '2. Điền SUPABASE_URL và SUPABASE_PUBLISHABLE_KEY.\n'
                '3. Chạy lại bằng lệnh:\n'
                'flutter run --dart-define-from-file=env.json',
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
