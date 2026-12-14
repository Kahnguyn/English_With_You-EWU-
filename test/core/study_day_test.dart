import 'package:flutter_test/flutter_test.dart';
import 'package:nhom4_ewu/core/utils/study_day.dart';

void main() {
  setUpAll(initTimezones);

  test('23:59 Vietnam time stays on the same day', () {
    // 16:59 UTC = 23:59 in Vietnam (UTC+7)
    expect(studyDay(DateTime.utc(2026, 12, 14, 16, 59)), DateTime.utc(2026, 12, 14));
  });

  test('00:01 Vietnam time is already the next day', () {
    // 17:01 UTC = 00:01 next day in Vietnam
    expect(studyDay(DateTime.utc(2026, 12, 14, 17, 1)), DateTime.utc(2026, 12, 15));
  });

  test('other timezones use their own day', () {
    expect(studyDay(DateTime.utc(2026, 12, 14, 17, 1), 'Europe/London'), DateTime.utc(2026, 12, 14));
  });
}
