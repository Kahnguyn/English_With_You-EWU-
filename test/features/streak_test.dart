import 'package:flutter_test/flutter_test.dart';
import 'package:nhom4_ewu/core/utils/study_day.dart';
import 'package:nhom4_ewu/features/progress/domain/streak.dart';

// Ngày học dạng DateTime.utc như studyDay() trả về.
DateTime d(int day) => DateTime.utc(2026, 12, day);

void main() {
  setUpAll(initTimezones);

  group('computeStreak', () {
    test('học liên tục 5 ngày tới hôm nay', () {
      expect(computeStreak([d(12), d(13), d(14), d(15), d(16)], d(16)), (current: 5, longest: 5));
    });

    test('nghỉ một ngày thì streak đếm lại từ sau ngày nghỉ', () {
      // Nghỉ ngày 13: chuỗi cũ 10–12 (3 ngày), chuỗi mới 14–16 (3 ngày).
      expect(computeStreak([d(10), d(11), d(12), d(14), d(15), d(16)], d(16)), (current: 3, longest: 3));
    });

    test('hôm nay chưa học nhưng hôm qua có: streak vẫn giữ', () {
      expect(computeStreak([d(13), d(14), d(15)], d(16)), (current: 3, longest: 3));
    });

    test('hôm qua và hôm nay đều chưa học: streak về 0, dài nhất vẫn giữ', () {
      expect(computeStreak([d(10), d(11), d(12), d(13)], d(16)), (current: 0, longest: 4));
    });

    test('học lúc 23:59 và 00:01 giờ Việt Nam là hai ngày liên tiếp', () {
      final days = [
        studyDay(DateTime.utc(2026, 12, 14, 16, 59)), // 23:59 ngày 14 giờ VN
        studyDay(DateTime.utc(2026, 12, 14, 17, 1)), // 00:01 ngày 15 giờ VN
      ];
      expect(computeStreak(days, d(15)), (current: 2, longest: 2));
    });

    test('hai lần học trong cùng một ngày chỉ tính một ngày', () {
      final days = [
        studyDay(DateTime.utc(2026, 12, 15, 1)), // 08:00 ngày 15 giờ VN
        studyDay(DateTime.utc(2026, 12, 15, 16, 59)), // 23:59 ngày 15 giờ VN
      ];
      expect(computeStreak(days, d(15)), (current: 1, longest: 1));
    });

    test('danh sách rỗng', () {
      expect(computeStreak(const [], d(16)), (current: 0, longest: 0));
    });

    test('chuỗi dài nhất nằm trong quá khứ', () {
      expect(computeStreak([d(1), d(2), d(3), d(4), d(5), d(15), d(16)], d(16)), (current: 2, longest: 5));
    });
  });

  test('lastDays lấp ngày trống thành 0, sắp xếp cũ → mới', () {
    final week = lastDays([DailyStat(day: d(14), cardsReviewed: 5), DailyStat(day: d(16), exercisesDone: 2)], d(16));
    expect(week.map((s) => s.day), [d(10), d(11), d(12), d(13), d(14), d(15), d(16)]);
    expect(week.map((s) => s.activities), [0, 0, 0, 0, 5, 0, 2]);
  });

  test('Dashboard: ngày chỉ có dòng 0 lượt không tính là có học', () {
    final dash = Dashboard(
      stats: [DailyStat(day: d(15), cardsReviewed: 3, studyMs: 90000), DailyStat(day: d(16))],
      masteredCount: 0,
      today: d(16),
    );
    expect(dash.studiedToday, isFalse);
    expect(dash.streak, (current: 1, longest: 1));
    expect(dash.totalStudyMs, 90000);
    expect(dash.isEmpty, isFalse);
  });

  test('formatStudyTime', () {
    expect(formatStudyTime(0), '0 giây');
    expect(formatStudyTime(45000), '45 giây');
    expect(formatStudyTime(12 * 60000 + 5000), '12 phút');
    expect(formatStudyTime(120 * 60000), '2 giờ');
    expect(formatStudyTime(65 * 60000), '1 giờ 5 phút');
  });

  test('weekdayLabel', () {
    expect(weekdayLabel(d(14)), 'T2'); // 14/12/2026 là thứ Hai
    expect(weekdayLabel(d(19)), 'T7');
    expect(weekdayLabel(d(20)), 'CN');
  });
}
