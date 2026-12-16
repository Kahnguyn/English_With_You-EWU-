import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// Matches the default of profiles.timezone.
const defaultTimezone = 'Asia/Ho_Chi_Minh';

/// Call once at startup before using [studyDay].
void initTimezones() => tzdata.initializeTimeZones();

/// The "study day" a moment falls on in the user's [timezone], as a date-only value
/// (midnight UTC, so days compare with `==`). The only place that converts UTC to a day.
DateTime studyDay(DateTime moment, [String timezone = defaultTimezone]) {
  final local = tz.TZDateTime.from(moment, tz.getLocation(timezone));
  return DateTime.utc(local.year, local.month, local.day);
}

/// The UTC moment a study [day] (as returned by [studyDay]) starts: 00:00 in [timezone].
DateTime startOfStudyDay(DateTime day, [String timezone = defaultTimezone]) =>
    tz.TZDateTime(tz.getLocation(timezone), day.year, day.month, day.day).toUtc();

/// The UTC moment today's study day ends (= tomorrow 00:00 in [timezone]). "Due today" means due before this.
DateTime endOfStudyDay(DateTime now, [String timezone = defaultTimezone]) =>
    startOfStudyDay(studyDay(now, timezone).add(const Duration(days: 1)), timezone);
