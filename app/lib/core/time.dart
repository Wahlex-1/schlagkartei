import 'package:intl/intl.dart';
import 'package:timezone/data/latest_10y.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// Times are stored in UTC and shown in Europe/Berlin (CLAUDE.md rule 7),
/// independent of the device's time zone setting.
class AppTime {
  AppTime._();

  static late final tz.Location _berlin;
  static bool _initialized = false;

  static void init() {
    if (_initialized) return;
    tzdata.initializeTimeZones();
    _berlin = tz.getLocation('Europe/Berlin');
    _initialized = true;
  }

  static DateTime nowUtc() => DateTime.now().toUtc();

  static tz.TZDateTime toBerlin(DateTime utc) {
    init();
    return tz.TZDateTime.from(utc, _berlin);
  }

  static String formatDateTime(DateTime utc, String locale) =>
      DateFormat.yMd(locale).add_Hm().format(toBerlin(utc));

  static String formatDate(DateTime utc, String locale) =>
      DateFormat.yMd(locale).format(toBerlin(utc));

  /// Time of a booking on calendar [day] (Berlin): now for today, otherwise noon.
  static DateTime onDay(DateTime day) {
    final now = toBerlin(nowUtc());
    if (now.year == day.year && now.month == day.month && now.day == day.day) return nowUtc();
    return tz.TZDateTime(_berlin, day.year, day.month, day.day, 12).toUtc();
  }

  /// Wall-clock time in Berlin, as UTC.
  static DateTime fromBerlin(int year, int month, int day, int hour, int minute) {
    init();
    return tz.TZDateTime(_berlin, year, month, day, hour, minute).toUtc();
  }

  static String formatTime(DateTime utc, String locale) =>
      DateFormat.Hm(locale).format(toBerlin(utc));
}
