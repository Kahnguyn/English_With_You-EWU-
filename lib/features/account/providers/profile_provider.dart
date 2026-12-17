import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/providers/auth_providers.dart';
import '../data/profile_repository.dart';

/// Hồ sơ của người đang đăng nhập; `null` khi chưa đăng nhập. Đổi tài khoản thì tự tải lại.
final FutureProvider<Profile?> profileProvider = FutureProvider<Profile?>((ref) {
  final String? userId = ref.watch(currentUserIdProvider);
  if (userId == null) {
    return null;
  }
  return ref.watch(profileRepositoryProvider).fetch(userId);
});

/// Gọi hàm này trong nút "Thử lại" và khi kéo xuống để tải lại, ở các màn hình cần hồ sơ.
///
/// VÌ SAO CẦN?
/// Số thẻ cần ôn và streak phải biết múi giờ, mà múi giờ nằm trong hồ sơ.
/// Nếu mở app lúc mất mạng thì chính HỒ SƠ bị lỗi. Khi có mạng lại, bấm "Thử lại" mà chỉ tải lại
/// số thẻ thì vẫn lỗi, vì app vẫn đang giữ kết quả lỗi của hồ sơ.
/// Hàm này tải lại hồ sơ, nhưng chỉ khi hồ sơ đang bị lỗi.
void reloadProfileIfFailed(WidgetRef ref) {
  final AsyncValue<Profile?> profile = ref.read(profileProvider);
  if (profile.hasError) {
    ref.invalidate(profileProvider);
  }
}
