import 'package:flutter_test/flutter_test.dart';
import 'package:schlagkartei/ui/spray/export_dialog.dart';

void main() {
  test('the export query has calendar days and repeats plot ids', () {
    final query = exportQuery(
      from: DateTime.utc(2026),
      to: DateTime.utc(2026, 6, 30),
      format: ExportFormat.csv,
      order: ExportOrder.plot,
      plotIds: const ['a', 'b'],
    );

    expect(query, {
      'from': '2026-01-01',
      'to': '2026-06-30',
      'format': 'csv',
      'order': 'plot',
      'plot_ids': ['a', 'b'],
    });
    final uri = Uri.parse('https://x/export').replace(queryParameters: query);
    expect(uri.query, 'from=2026-01-01&to=2026-06-30&format=csv&order=plot&plot_ids=a&plot_ids=b');
  });

  test('without plots all are exported; the file is named after the period', () {
    final query = exportQuery(
      from: DateTime.utc(2025),
      to: DateTime.utc(2025, 12, 31),
      format: ExportFormat.pdf,
      order: ExportOrder.date,
    );

    expect(query.containsKey('plot_ids'), isFalse);
    expect(
      exportFileName(DateTime.utc(2025), DateTime.utc(2025, 12, 31), ExportFormat.pdf),
      'pflanzenschutz_2025-01-01_2025-12-31.pdf',
    );
  });
}
