import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'core/utils/study_day.dart';
import 'features/account/providers/profile_provider.dart';
import 'features/flashcard/providers/flashcard_providers.dart';
import 'features/progress/providers/dashboard_providers.dart';
import 'features/reminder/data/reminder_notifications.dart';
import 'features/reminder/providers/reminder_providers.dart';

/// Widget gốc của app.
class EwuApp extends ConsumerStatefulWidget {
  const EwuApp({super.key});

  @override
  ConsumerState<EwuApp> createState() => _EwuAppState();
}

class _EwuAppState extends ConsumerState<EwuApp> {
  /// Đối tượng báo cho mình biết khi nào app bị ẩn đi và khi nào được mở lại.
  late final AppLifecycleListener _lifecycleListener;

  /// Thời điểm app bị ẩn gần nhất. `null` nghĩa là từ lúc mở tới giờ chưa bị ẩn lần nào.
  DateTime? _hiddenAt;

  @override
  void initState() {
    super.initState();
    _lifecycleListener = AppLifecycleListener(
      onHide: _rememberHiddenTime,
      onResume: _refreshIfNewStudyDay,
    );
    _startNotifications();
  }

  /// Chuẩn bị phần thông báo. Lỗi ở đây chỉ làm mất nhắc học, không được làm hỏng cả app.
  Future<void> _startNotifications() async {
    try {
      await ref.read(reminderNotificationsProvider).start(onTap: _openReview);
    } catch (error) {
      debugPrint('Nhắc học: không khởi động được thông báo ($error)');
    }
  }

  /// Người dùng chạm vào thông báo nhắc học: mở thẳng màn hình ôn.
  /// Chưa đăng nhập thì router tự chuyển về màn hình Đăng nhập.
  void _openReview() {
    if (!mounted) {
      return;
    }
    final GoRouter router = ref.read(routerProvider);
    // Đang ôn dở thì thôi, không mở chồng thêm một màn hình ôn nữa.
    final bool isReviewing = router.state.uri.path == '/review';
    if (!isReviewing) {
      router.push('/review');
    }
  }

  @override
  void dispose() {
    _lifecycleListener.dispose();
    super.dispose();
  }

  /// Người dùng thoát ra màn hình chính hoặc tắt màn hình: ghi lại giờ lúc đó.
  void _rememberHiddenTime() {
    _hiddenAt = ref.read(clockProvider)();
  }

  /// Người dùng mở lại app.
  ///
  /// Android thường giữ app chạy ngầm qua đêm. Nếu không làm gì thì sáng hôm sau mở lại,
  /// tab "Hôm nay" vẫn hiện số thẻ và streak của HÔM QUA. Vì vậy nếu đã sang ngày học mới
  /// thì xóa số liệu cũ để app tự tải lại.
  void _refreshIfNewStudyDay() {
    final DateTime? hiddenAt = _hiddenAt;
    if (hiddenAt == null) {
      return;
    }

    // Lấy múi giờ trong hồ sơ; chưa tải được hồ sơ thì dùng giờ Việt Nam.
    final String timezone = ref.read(profileProvider).value?.timezone ?? defaultTimezone;

    final DateTime dayWhenHidden = studyDay(hiddenAt, timezone);
    final DateTime dayNow = studyDay(ref.read(clockProvider)(), timezone);

    if (dayWhenHidden != dayNow) {
      ref.invalidate(decksProvider);
      ref.invalidate(dashboardProvider);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Giữ cho việc đặt lịch nhắc học luôn chạy ngầm (xem giải thích ở reminderScheduleProvider).
    ref.listen(reminderScheduleProvider, (previous, next) {});

    return MaterialApp.router(
      title: 'EWU',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      routerConfig: ref.watch(routerProvider),
    );
  }
}
