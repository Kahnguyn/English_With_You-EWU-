import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timezone/timezone.dart' as tz;

/// Chỗ duy nhất trong app nói chuyện với phần thông báo của Android.
class ReminderNotifications {
  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();

  /// Đường dây gọi sang code Kotlin trong MainActivity.kt để mở trang cài đặt thông báo.
  static const MethodChannel _settingsChannel = MethodChannel('com.nhom4.ewu/settings');

  /// Số hiệu của thông báo thử. Các thông báo nhắc học dùng số 0, 1, 2...
  static const int _testId = 1000;

  static const String _title = 'Đến giờ học rồi!';
  static const String _body = 'Bạn còn thẻ cần ôn. Chạm để ôn ngay nhé.';

  static const NotificationDetails _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'daily_reminder', // mã của kênh thông báo, đã phát hành thì không đổi
      'Nhắc học hằng ngày', // tên kênh, hiện trong phần Cài đặt của Android
      channelDescription: 'Nhắc khi còn thẻ cần ôn',
      importance: Importance.high,
      priority: Priority.high,
    ),
  );

  /// Gọi một lần khi mở app. [onTap] chạy khi người dùng chạm vào thông báo.
  Future<void> start({required void Function() onTap}) async {
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('ic_notification'),
      ),
      onDidReceiveNotificationResponse: (NotificationResponse response) {
        onTap();
      },
    );

    // App đang tắt hẳn mà người dùng chạm thông báo thì Android mở app lên,
    // và hàm ở trên KHÔNG được gọi. Phải tự hỏi xem app có được mở từ thông báo không.
    final NotificationAppLaunchDetails? launch = await _plugin.getNotificationAppLaunchDetails();
    if (launch != null && launch.didNotificationLaunchApp) {
      onTap();
    }
  }

  AndroidFlutterLocalNotificationsPlugin? get _android {
    return _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
  }

  /// Android có đang cho app hiện thông báo không?
  Future<bool> areAllowed() async {
    final bool? allowed = await _android?.areNotificationsEnabled();
    return allowed ?? false;
  }

  /// Hiện hộp xin quyền (Android 13 trở lên). Trả về true nếu được phép.
  /// Đã từ chối hai lần thì Android không hiện hộp này nữa và trả về false luôn.
  Future<bool> askPermission() async {
    final bool? allowed = await _android?.requestNotificationsPermission();
    return allowed ?? false;
  }

  /// Mở trang cài đặt thông báo của riêng app này.
  Future<void> openSettings() async {
    await _settingsChannel.invokeMethod<void>('openNotificationSettings');
  }

  /// Xóa lịch cũ rồi đặt lịch mới. [moments] rỗng thì chỉ xóa.
  Future<void> replaceSchedule(List<DateTime> moments) async {
    await _plugin.cancelAll();
    for (int i = 0; i < moments.length; i++) {
      await _plugin.zonedSchedule(
        id: i,
        title: _title,
        body: _body,
        scheduledDate: tz.TZDateTime.from(moments[i], tz.UTC),
        notificationDetails: _details,
        // "inexact" = Android được phép hiện trễ một chút để tiết kiệm pin.
        // Đổi lại app không phải xin thêm quyền báo thức chính xác.
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    }
  }

  /// Hiện ngay một thông báo giống hệt thông báo thật, dùng khi quay video demo.
  Future<void> showTest() async {
    await _plugin.show(id: _testId, title: _title, body: _body, notificationDetails: _details);
  }
}

final Provider<ReminderNotifications> reminderNotificationsProvider =
    Provider<ReminderNotifications>((ref) => ReminderNotifications());
