import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

/// `true` khi máy chủ CÓ trả lời nhưng báo lỗi. `false` khi không liên lạc được (mất mạng, hết thời gian chờ).
///
/// VÌ SAO CẦN HÀM NÀY?
/// Máy chủ hỏng mà app bảo "Kiểm tra mạng" thì người dùng đi sửa wifi mãi cũng không được.
bool isServerError(Object error) {
  // Bảng dữ liệu, hàm SQL: có mã lỗi trả về nghĩa là yêu cầu đã tới nơi.
  if (error is PostgrestException) {
    return true;
  }
  // Đăng nhập, làm mới phiên: thư viện dùng chung một loại lỗi cho cả hai trường hợp,
  // chỉ khi máy chủ có trả lời thì mới có statusCode.
  if (error is AuthException) {
    return error.statusCode != null;
  }
  // Gửi nhiều yêu cầu cùng lúc bằng `(a, b).wait` thì lỗi thật bị gói bên trong.
  // Có một yêu cầu không tới được máy chủ thì vẫn coi là lỗi mạng.
  if (error is ParallelWaitError) {
    final Object? errors = error.errors;
    final List<AsyncError?> all = switch (errors) {
      (final AsyncError? a, final AsyncError? b) => [a, b],
      (final AsyncError? a, final AsyncError? b, final AsyncError? c) => [a, b, c],
      _ => const [],
    };
    final List<AsyncError> failed = all.nonNulls.toList();
    return failed.isNotEmpty && failed.every((AsyncError e) => isServerError(e.error));
  }
  return false;
}
