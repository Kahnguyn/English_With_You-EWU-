import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'timeout_http_client.dart';

/// Hai giá trị này được đọc từ file env.json khi chạy lệnh có `--dart-define-from-file=env.json`.
/// Không viết thẳng địa chỉ hay khóa vào code.
const String supabaseUrl = String.fromEnvironment('SUPABASE_URL');
const String supabasePublishableKey = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');

/// `true` khi đã có đủ cả hai giá trị ở trên.
bool get isSupabaseConfigured {
  return supabaseUrl.isNotEmpty && supabasePublishableKey.isNotEmpty;
}

/// Kết nối app với Supabase. Chỉ gọi một lần, trong main().
Future<void> initSupabase() async {
  await Supabase.initialize(
    url: supabaseUrl,
    publishableKey: supabasePublishableKey,

    // Mọi yêu cầu mạng đi qua lớp này để không bao giờ chờ mãi (xem timeout_http_client.dart).
    httpClient: TimeoutHttpClient(),

    // Đọc dữ liệu bị lỗi thì thư viện tự thử lại đúng 1 lần (mặc định là 3 lần, tốn khoảng 7 giây).
    // Thử 1 lần là đủ để vượt qua lúc mạng chập chờn mà người dùng vẫn sớm thấy thông báo lỗi.
    postgrestOptions: const PostgrestClientOptions(retryCount: 1),
  );

  // Không có chữ "await" ở đây là cố ý: app mở lên luôn, không phải đợi kiểm tra mạng xong.
  _logConnection();
}

/// Gọi thử máy chủ một lần và in kết quả ra Debug Console để biết đã kết nối được chưa.
Future<void> _logConnection() async {
  try {
    final HttpClientRequest request = await HttpClient().getUrl(Uri.parse('$supabaseUrl/auth/v1/health'));
    request.headers.set('apikey', supabasePublishableKey);
    final HttpClientResponse response = await request.close();

    if (response.statusCode == 200) {
      debugPrint('Supabase: kết nối thành công');
    } else {
      debugPrint('Supabase: lỗi kết nối (HTTP ${response.statusCode})');
    }
  } catch (error) {
    debugPrint('Supabase: không kết nối được ($error)');
  }
}

/// Các repository lấy SupabaseClient từ đây, không gọi thẳng `Supabase.instance`.
/// Nhờ vậy khi viết test có thể thay bằng đồ giả.
final Provider<SupabaseClient> supabaseClientProvider = Provider<SupabaseClient>((ref) {
  return Supabase.instance.client;
});
