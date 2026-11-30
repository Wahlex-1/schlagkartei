import 'package:intl/intl.dart';

/// Areas are kept in m² and shown in ha or a (CLAUDE.md rule 7).
class Units {
  Units._();

  static const m2PerHa = 10000.0;
  static const m2PerAr = 100.0;

  /// From 1 ha on in hectares with two decimals, below in ares with one.
  static String area(double m2, String locale) {
    if (m2 >= m2PerHa) {
      return '${NumberFormat('#,##0.00', locale).format(m2 / m2PerHa)} ha';
    }
    return '${NumberFormat('#,##0.0', locale).format(m2 / m2PerAr)} a';
  }

  static String hectares(double m2, String locale) =>
      '${NumberFormat('#,##0.00', locale).format(m2 / m2PerHa)} ha';

  static String squareMetres(double m2, String locale) =>
      '${NumberFormat('#,##0', locale).format(m2)} m²';

  static String decimal(double value, String locale, {int digits = 2}) =>
      NumberFormat.decimalPatternDigits(locale: locale, decimalDigits: digits).format(value);

  /// Reads "12,5" as well as "12.5"; null if it is not a number.
  static double? parse(String text) => double.tryParse(text.trim().replaceAll(',', '.'));
}

/// A number for an input field: no trailing zeros, decimal comma, at most
/// [digits] decimals; empty for null. Fields accept comma and point alike.
String plainNumber(num? v, {int digits = 4}) {
  if (v == null) return '';
  final text = v == v.roundToDouble()
      ? v.toInt().toString()
      : v.toStringAsFixed(digits).replaceFirst(RegExp(r'\.?0+$'), '');
  return text.replaceAll('.', ',');
}
