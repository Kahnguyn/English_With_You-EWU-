import '../../../core/utils/study_day.dart';

/// Giờ nhắc học người dùng chọn, ví dụ 20:00.
class ReminderTime {
  const ReminderTime({required this.hour, required this.minute});

  final int hour;
  final int minute;

  /// Giờ dùng khi người dùng bật nhắc học lần đầu.
  static const ReminderTime defaultTime = ReminderTime(hour: 20, minute: 0);

  /// Đọc chuỗi "20:00" (lưu trên máy) hoặc "20:00:00" (cột `time` của Supabase).
  /// Chuỗi trống hoặc sai dạng thì trả về null, nghĩa là không nhắc.
  static ReminderTime? tryParse(String? text) {
    if (text == null) {
      return null;
    }
    final List<String> parts = text.split(':');
    if (parts.length < 2) {
      return null;
    }
    final int? hour = int.tryParse(parts[0]);
    final int? minute = int.tryParse(parts[1]);
    if (hour == null || minute == null) {
      return null;
    }
    if (hour < 0 || hour > 23 || minute < 0 || minute > 59) {
      return null;
    }
    return ReminderTime(hour: hour, minute: minute);
  }

  /// Viết thành "08:05", luôn đủ hai chữ số.
  String toText() {
    final String hourText = hour.toString().padLeft(2, '0');
    final String minuteText = minute.toString().padLeft(2, '0');
    return '$hourText:$minuteText';
  }
}

/// Đặt trước tối đa bao nhiêu ngày.
///
/// VÌ SAO KHÔNG CHỈ ĐẶT NGÀY MAI? Lịch chỉ được tính lại khi người dùng mở app. Người quên học
/// 3 ngày mà chỉ đặt 1 lần nhắc thì từ ngày thứ hai app im luôn, trong khi thẻ vẫn còn đó.
const int reminderDaysAhead = 7;

/// Tính những thời điểm (giờ UTC) cần hiện thông báo. Danh sách rỗng nghĩa là không nhắc.
///
/// Thông báo do điện thoại tự hiện, lúc đó app không chạy nên không hỏi được máy chủ.
/// Vì vậy phải tính TRƯỚC xem lúc đó còn thẻ để ôn hay không:
/// - [dueToday]: số thẻ hôm nay còn phải ôn.
/// - [dueTomorrow]: số thẻ đến hạn tính tới hết ngày mai.
List<DateTime> planReminders({
  required DateTime now,
  required ReminderTime time,
  required int dueToday,
  required int dueTomorrow,
  String timezone = defaultTimezone,
}) {
  final DateTime today = studyDay(now, timezone);

  // Giờ nhắc của ngày thứ [daysFromToday] kể từ hôm nay (0 = hôm nay, 1 = ngày mai).
  DateTime reminderMoment(int daysFromToday) {
    final DateTime day = today.add(Duration(days: daysFromToday));
    return startOfStudyDay(day, timezone).add(Duration(hours: time.hour, minutes: time.minute));
  }

  // Bước 1: tìm ngày nhắc đầu tiên.
  final bool timeIsStillAhead = reminderMoment(0).isAfter(now);
  final int firstDay;
  if (timeIsStillAhead && dueToday > 0) {
    firstDay = 0;
  } else if (dueTomorrow > 0) {
    firstDay = 1;
  } else {
    return [];
  }

  // Bước 2: nhắc liên tiếp từ ngày đó. Thẻ chưa ôn thì hôm sau vẫn còn đến hạn.
  // Người dùng mở app ngày nào thì lịch được tính lại từ ngày đó.
  final List<DateTime> moments = [];
  for (int i = 0; i < reminderDaysAhead; i++) {
    moments.add(reminderMoment(firstDay + i));
  }
  return moments;
}
