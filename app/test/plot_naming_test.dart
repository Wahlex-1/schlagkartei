import 'package:flutter_test/flutter_test.dart';
import 'package:schlagkartei/auth/session.dart';
import 'package:schlagkartei/plots/plot.dart';

PlotInfo _plot(String name, {String? fieldName, String? fieldLabel}) => PlotInfo(
  id: name,
  name: name,
  fieldName: fieldName,
  fieldLabel: fieldLabel,
  kind: PlotKind.vineyard,
  polygons: const [],
  areaM2Calc: 5000,
  status: PlotStatus.active,
  validFrom: DateTime.utc(2020),
  needsReview: false,
  version: 1,
  rowCount: 7,
);

void main() {
  test('plots are shown by Gewanne where there is one, keeping the unit name', () {
    final kreuz = _plot('Kreuz', fieldName: 'Beim Bierkeller', fieldLabel: 'Bierkeller Riesling');
    final acker = _plot('Acker am Bach');

    final named = kreuz.named(byField: true);
    expect(named.name, 'Bierkeller Riesling');
    expect(named.unitName, 'Kreuz');
    expect(named.fieldName, 'Beim Bierkeller');
    expect(named.rowCount, 7);
    expect(named.named(byField: false).name, 'Kreuz');
    // Without a Gewanne the unit name stays.
    expect(acker.named(byField: true).name, 'Acker am Bach');
    expect(identical(kreuz.named(byField: false), kreuz), isTrue);
  });

  test('the naming choice is kept with the session', () {
    const user = SessionUser(id: 'u1', displayName: 'U', role: Role.staff, language: 'de');
    expect(user.plotsByField, isFalse);

    final byField = SessionUser.fromJson(user.withPlotsByField(true).toJson());
    expect(byField.plotsByField, isTrue);
    expect(byField.withLanguage('pl').plotsByField, isTrue);
    // Sessions stored before the switch existed.
    expect(
      SessionUser.fromJson({'id': 'u1', 'display_name': 'U', 'role': 'staff', 'language': 'de'})
          .plotsByField,
      isFalse,
    );
  });
}
