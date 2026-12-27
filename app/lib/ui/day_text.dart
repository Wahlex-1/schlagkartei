import 'package:intl/intl.dart';

import '../core/time.dart';
import '../l10n/gen/app_localizations.dart';
import 'products/product_texts.dart';

/// Days in words where they are near (ADR-118). A day is the calendar day in
/// Berlin as UTC midnight, like [berlinToday].

/// "Today", "Yesterday" or "Tomorrow"; null for any other day. Only the date of
/// [day] counts, not its time.
String? nearDay(AppLocalizations l10n, DateTime day, {DateTime? today}) =>
    switch (DateTime.utc(day.year, day.month, day.day).difference(today ?? berlinToday()).inDays) {
      0 => l10n.dayToday,
      -1 => l10n.dayYesterday,
      1 => l10n.dayTomorrow,
      _ => null,
    };

/// "Today", else "Wed, 16.12.2026": for headings and rows of a list.
String dayWords(AppLocalizations l10n, DateTime day, String locale, {DateTime? today}) =>
    nearDay(l10n, day, today: today) ?? DateFormat.yMEd(locale).format(day);

/// "Today, 26.12.2026", else "Wed, 16.12.2026": for a chosen day in a form.
String longDay(AppLocalizations l10n, DateTime day, String locale, {DateTime? today}) =>
    switch (nearDay(l10n, day, today: today)) {
      final word? => '$word, ${DateFormat.yMd(locale).format(day)}',
      null => DateFormat.yMEd(locale).format(day),
    };

/// "Today, 14:05", else "Mi, 16.12.2026, 14:05"; in Berlin time.
String dayTimeWords(AppLocalizations l10n, DateTime ts, String locale) {
  final t = AppTime.toBerlin(ts);
  return '${dayWords(l10n, DateTime.utc(t.year, t.month, t.day), locale)}, '
      '${AppTime.formatTime(ts, locale)}';
}

/// "Today, 26.12.2026, 14:05": for records, where the date must be complete.
String longDayTime(AppLocalizations l10n, DateTime ts, String locale) =>
    '${longDay(l10n, AppTime.toBerlin(ts), locale)}, ${AppTime.formatTime(ts, locale)}';
