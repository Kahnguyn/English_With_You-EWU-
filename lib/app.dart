import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'core/utils/study_day.dart';
import 'features/account/providers/profile_provider.dart';
import 'features/flashcard/providers/flashcard_providers.dart';
import 'features/progress/providers/dashboard_providers.dart';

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
    return MaterialApp.router(
      title: 'EWU',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      routerConfig: ref.watch(routerProvider),
    );
  }
}
