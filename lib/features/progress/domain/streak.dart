// Logic thuần của dashboard: streak, lấp ngày trống, định dạng thời gian.
// Không phụ thuộc Flutter hay Supabase nên test được bằng unit test.
//
// Mọi "ngày" ở đây là ngày học dạng DateTime.utc(năm, tháng, ngày) đúng như studyDay() trả về,
// nên cộng trừ ngày luôn chính xác và so sánh bằng `==` được.

/// Một dòng `daily_stats` của người dùng (một ngày học).
class DailyStat {
  const DailyStat({required this.day, this.cardsReviewed = 0, this.exercisesDone = 0, this.studyMs = 0, this.xp = 0});

  final DateTime day;
  final int cardsReviewed;
  final int exercisesDone;
  final int studyMs;

  /// XP nhận trong ngày (cột `daily_stats.xp`).
  final int xp;

  /// Quy tắc đã chốt: một ngày "có học" khi có ít nhất 1 lần ôn thẻ hoặc 1 bài tập.
  bool get studied => cardsReviewed > 0 || exercisesDone > 0;

  /// Số lượt học trong ngày (thẻ đã ôn + câu ngữ pháp đã làm), là cột của biểu đồ tuần.
  int get activities => cardsReviewed + exercisesDone;
}

/// Streak hiện tại và dài nhất, tính bằng số ngày.
typedef Streak = ({int current, int longest});

/// Tính streak từ danh sách ngày có học. [today] là ngày học hiện tại của người dùng.
/// Hôm nay chưa học thì streak vẫn tính tới hôm qua: chỉ mất khi hết ngày hôm nay mà chưa học.
Streak computeStreak(Iterable<DateTime> studiedDays, DateTime today) {
  // Bỏ ngày trùng và ngày "tương lai" (giờ máy lệch), rồi sắp xếp tăng dần.
  final days = studiedDays.where((d) => !d.isAfter(today)).toSet().toList()..sort();

  var longest = 0;
  var run = 0;
  DateTime? previous;
  for (final day in days) {
    run = previous != null && day.difference(previous).inDays == 1 ? run + 1 : 1;
    if (run > longest) longest = run;
    previous = day;
  }

  final studied = days.toSet();
  var cursor = studied.contains(today) ? today : today.subtract(const Duration(days: 1));
  var current = 0;
  while (studied.contains(cursor)) {
    current++;
    cursor = cursor.subtract(const Duration(days: 1));
  }
  return (current: current, longest: longest);
}

/// [count] ngày gần nhất tính tới [today] (cũ → mới); ngày không có dòng `daily_stats` thành cột 0.
List<DailyStat> lastDays(List<DailyStat> stats, DateTime today, {int count = 7}) {
  final byDay = {for (final s in stats) s.day: s};
  return [
    for (var i = count - 1; i >= 0; i--)
      byDay[today.subtract(Duration(days: i))] ?? DailyStat(day: today.subtract(Duration(days: i))),
  ];
}

/// Đổi mili giây sang chữ dễ đọc: "45 giây", "12 phút", "2 giờ", "1 giờ 5 phút".
String formatStudyTime(int ms) {
  if (ms < 60000) return '${ms ~/ 1000} giây';
  final minutes = ms ~/ 60000;
  if (minutes < 60) return '$minutes phút';
  final rest = minutes % 60;
  return rest == 0 ? '${minutes ~/ 60} giờ' : '${minutes ~/ 60} giờ $rest phút';
}

/// Nhãn thứ tiếng Việt cho trục biểu đồ: T2…T7, CN.
String weekdayLabel(DateTime day) => day.weekday == DateTime.sunday ? 'CN' : 'T${day.weekday + 1}';

/// Toàn bộ số liệu của tab Hôm nay và Tiến độ. Cả hai màn hình chỉ đọc từ đây
/// để cùng một con số không bị tính theo hai cách.
class Dashboard {
  Dashboard({required this.stats, required this.masteredCount, required this.today});

  /// Mọi dòng `daily_stats` của người dùng.
  final List<DailyStat> stats;

  /// Số từ đã thuộc, đếm theo isMastered() của Phase 4.
  final int masteredCount;

  /// Ngày học hiện tại theo múi giờ trong hồ sơ.
  final DateTime today;

  late final Streak streak = computeStreak(stats.where((s) => s.studied).map((s) => s.day), today);

  late final List<DailyStat> week = lastDays(stats, today);

  DailyStat get todayStat => week.last;

  bool get studiedToday => todayStat.studied;

  int get totalStudyMs => stats.fold(0, (sum, s) => sum + s.studyMs);

  /// Tổng XP từ trước tới nay.
  int get totalXp => stats.fold(0, (sum, s) => sum + s.xp);

  /// Người mới, chưa học buổi nào.
  bool get isEmpty => !stats.any((s) => s.studied);
}
