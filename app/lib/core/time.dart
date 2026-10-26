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

  static String formatTime(DateTime utc, String locale) =>
      DateFormat.Hm(locale).format(toBerlin(utc));
}
