import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/study_day.dart';
import '../../account/data/profile_repository.dart';
import '../../account/providers/profile_provider.dart';
import '../../auth/providers/auth_providers.dart';
import '../../flashcard/data/flashcard_repository.dart';
import '../../flashcard/providers/flashcard_providers.dart';
import '../data/reminder_notifications.dart';
import '../data/reminder_repository.dart';
import '../domain/reminder_plan.dart';

/// Kết quả sau khi người dùng bật, tắt hoặc đổi giờ nhắc học.
enum ReminderSaveResult {
  /// Đã lưu ở cả hai nơi.
  saved,

  /// Đã lưu trên máy này nhưng chưa gửi được lên tài khoản (mất mạng).
  savedOnPhoneOnly,

  /// Người dùng không cho app hiện thông báo, nên không bật được.
  permissionDenied,
}

/// Giờ nhắc học của người đang đăng nhập. Giá trị null nghĩa là đang tắt.
class ReminderSettings extends AsyncNotifier<ReminderTime?> {
  @override
  Future<ReminderTime?> build() async {
    final String? userId = ref.watch(currentUserIdProvider);
    if (userId == null) {
      return null;
    }

    // Trường hợp 1: đã từng chỉnh trên máy này thì dùng cài đặt của máy.
    final ReminderRepository repository = ref.read(reminderRepositoryProvider);
    final String? savedOnPhone = await repository.readFromPhone(userId);
    if (savedOnPhone != null) {
      return ReminderTime.tryParse(savedOnPhone);
    }

    // Trường hợp 2: máy mới, Android chưa cho hiện thông báo thì coi như đang tắt.
    // Nếu hiện là "bật" thì người dùng tưởng sẽ được nhắc trong khi không có gì hiện ra.
    final bool allowed = await ref.read(reminderNotificationsProvider).areAllowed();
    if (!allowed) {
      return null;
    }

    // Trường hợp 3: máy mới và được phép, lấy lại giờ đã lưu trong tài khoản.
    return repository.readFromProfile(userId);
  }

  /// Bật nhắc học, hoặc đổi sang giờ khác khi đang bật.
  Future<ReminderSaveResult> turnOn(ReminderTime time) async {
    // Chỉ xin quyền lúc người dùng bật nhắc học, không xin ngay khi mở app.
    final bool allowed = await ref.read(reminderNotificationsProvider).askPermission();
    if (!allowed) {
      return ReminderSaveResult.permissionDenied;
    }
    return _save(time);
  }

  Future<ReminderSaveResult> turnOff() {
    return _save(null);
  }

  Future<ReminderSaveResult> _save(ReminderTime? time) async {
    final String? userId = ref.read(currentUserIdProvider);
    if (userId == null) {
      return ReminderSaveResult.savedOnPhoneOnly;
    }
    final ReminderRepository repository = ref.read(reminderRepositoryProvider);

    // Bước 1: lưu trên máy. Gán state xong thì reminderScheduleProvider ở dưới tự đặt lại lịch.
    await repository.saveToPhone(userId, time);
    state = AsyncData(time);

    // Bước 2: lưu lên tài khoản. Mất mạng thì nhắc học trên máy này vẫn chạy.
    try {
      await repository.saveToProfile(userId, time);
    } catch (error) {
      return ReminderSaveResult.savedOnPhoneOnly;
    }
    return ReminderSaveResult.saved;
  }
}

final AsyncNotifierProvider<ReminderSettings, ReminderTime?> reminderSettingsProvider =
    AsyncNotifierProvider<ReminderSettings, ReminderTime?>(ReminderSettings.new);

/// Đặt lại lịch nhắc học. Trả về các thời điểm đã đặt (để viết test).
///
/// KHI NÀO CHẠY? Provider này `watch` giờ nhắc và [decksProvider] (số thẻ đến hạn), nên Riverpod
/// tự chạy lại mỗi khi một trong hai thay đổi:
/// - mở app hoặc đăng nhập: decksProvider được tải lần đầu;
/// - ôn xong một thẻ: refreshAfterReview() tải lại decksProvider;
/// - thêm, xóa thẻ, hoặc sang ngày học mới;
/// - bật, tắt, đổi giờ nhắc.
/// Nhờ vậy không phải sửa màn hình ôn thẻ. `EwuApp` giữ cho provider này luôn chạy.
///
/// Mất mạng thì provider này báo lỗi và lịch cũ được giữ nguyên.
final FutureProvider<List<DateTime>> reminderScheduleProvider = FutureProvider<List<DateTime>>((ref) async {
  final String? userId = ref.watch(currentUserIdProvider);
  final Future<ReminderTime?> settingsFuture = ref.watch(reminderSettingsProvider.future);
  final ReminderNotifications notifications = ref.read(reminderNotificationsProvider);

  // Bước 1: đã đăng xuất hoặc đang tắt nhắc học thì xóa hết lịch.
  final ReminderTime? time = await settingsFuture;
  if (!ref.mounted) {
    return [];
  }
  if (userId == null || time == null) {
    await notifications.replaceSchedule([]);
    return [];
  }

  // Bước 2: đếm số thẻ còn phải ôn hôm nay và số thẻ đến hạn tính tới hết ngày mai.
  final List<DeckSummary> decks = await ref.watch(decksProvider.future);
  final Profile? profile = await ref.read(profileProvider.future);
  final String timezone = profile?.timezone ?? defaultTimezone;
  final DateTime now = ref.read(clockProvider)();
  final DateTime startOfTomorrow = endOfStudyDay(now, timezone);
  final int dueTomorrow = await ref.read(reminderRepositoryProvider).countDueCards(
        userId,
        before: endOfStudyDay(startOfTomorrow, timezone),
      );

  // Trong lúc chờ mạng, người dùng có thể đã ôn thêm thẻ hoặc đổi giờ. Khi đó provider này đã chạy lại
  // từ đầu, còn kết quả của lần chạy này đã cũ nên bỏ đi.
  if (!ref.mounted) {
    return [];
  }

  // Bước 3: tính các thời điểm cần nhắc rồi giao cho Android.
  final List<DateTime> moments = planReminders(
    now: now,
    time: time,
    dueToday: totalDue(decks),
    dueTomorrow: dueTomorrow,
    timezone: timezone,
  );
  await notifications.replaceSchedule(moments);
  return moments;
});
