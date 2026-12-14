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
