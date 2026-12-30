import '../data/database.dart';
import '../plots/plot.dart';

/// What was harvested (ADR-131): loads as weighed, and plots that are finished.

/// The harvest year of a day. From November on the farm year is already the next one
/// (`seasonOf`), but beets, grain maize and ice wine still belong to the year they grew in.
int harvestSeasonOf(DateTime day) => day.month >= 3 ? day.year : day.year - 1;

/// A weight as typed: "12.340" is twelve tons, not twelve kilograms.
double? parseKg(String text) {
  var t = text.trim().replaceAll(RegExp(r'[\s\u00a0\u202f]'), '');
  if (RegExp(r'^\d{1,3}(\.\d{3})+(,\d+)?$').hasMatch(t)) t = t.replaceAll('.', '');
  return double.tryParse(t.replaceAll(',', '.'));
}

/// [net] shared out by [weights] so that the parts add up exactly: in whole kilograms,
/// or in tenths where the weight itself has some.
List<double> splitWeight(double net, List<double> weights) {
  final tenths = (net * 10).round();
  final unit = tenths % 10 == 0 ? 10 : 1;
  final units = tenths ~/ unit;
  final sum = weights.fold(0.0, (s, w) => s + w);
  if (sum <= 0) return [for (final _ in weights) 0];
  final exact = [for (final w in weights) units * w / sum];
  final parts = [for (final e in exact) e.floor()];
  // What rounding down left over goes to the largest fractions.
  final order = [for (var i = 0; i < parts.length; i++) i]
    ..sort((a, b) {
      final byRest = (exact[b] - parts[b]).compareTo(exact[a] - parts[a]);
      return byRest != 0 ? byRest : a.compareTo(b);
    });
  final left = units - parts.fold(0, (s, p) => s + p);
  for (var i = 0; i < left; i++) {
    parts[order[i % order.length]]++;
  }
  return [for (final p in parts) p * unit / 10];
}

enum HarvestSplit { area, manual }

double _num(Object? v) => switch (v) {
  final num n => n.toDouble(),
  final String s => double.parse(s),
  _ => 0,
};

double? _maybe(Object? v) => v == null ? null : _num(v);

String _wireDay(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';

/// What of one plot is in a load: all of it, a share, or some of its rows.
class HarvestPart {
  const HarvestPart({
    required this.plotId,
    required this.share,
    required this.areaM2,
    required this.kg,
    this.rows,
    this.rowsTotal,
  });

  factory HarvestPart.fromJson(Map<String, dynamic> j) => HarvestPart(
    plotId: j['plot_id'] as String,
    share: _num(j['share']),
    rows: _maybe(j['rows']),
    rowsTotal: j['rows_total'] as int?,
    areaM2: _num(j['area_m2']),
    kg: _num(j['kg']),
  );

  final String plotId;

  /// Of the plot's area, above 0 up to 1.
  final double share;

  /// As entered, where rows were counted.
  final double? rows;
  final int? rowsTotal;

  /// The harvested area this load comes from.
  final double areaM2;
  final double kg;

  bool get whole => rows == null && share >= 0.999999;

  Map<String, Object?> toJson() => {
    'plot_id': plotId,
    'share': share.toStringAsFixed(6),
    'rows': rows?.toStringAsFixed(1),
    'rows_total': rowsTotal,
    'area_m2': areaM2.toStringAsFixed(1),
    'kg': kg.toStringAsFixed(1),
  };
}

/// What was chosen of a plot in the form, before the weight is known.
class HarvestChoice {
  const HarvestChoice({
    required this.plotId,
    required this.plotAreaM2,
    this.share = 1,
    this.rows,
    this.rowsTotal,
  });

  final String plotId;
  final double plotAreaM2;
  final double share;
  final double? rows;
  final int? rowsTotal;

  double get areaM2 => plotAreaM2 * share;
}

/// The parts of several loads that came together from [choices]. [weights] says what
/// each plot gave of the total; without it the harvested area decides.
List<List<HarvestPart>> partsOfLoads(
  List<HarvestChoice> choices,
  List<double> netKg, {
  List<double>? weights,
}) {
  final total = netKg.fold(0.0, (s, n) => s + n);
  double atLeast(double v, double min) => v < min ? min : v;
  List<HarvestPart> partsOf(double net) {
    final kg = splitWeight(net, weights ?? [for (final c in choices) c.areaM2]);
    // Twelve rows in three loads are four rows each, so that they add up again. A
    // whole plot stays whole: its area counts only once anyway.
    final portion = netKg.length == 1 || total <= 0 ? 1.0 : net / total;
    return [
      for (final (i, c) in choices.indexed)
        if (c.rows == null && c.share >= 1)
          HarvestPart(plotId: c.plotId, share: 1, areaM2: atLeast(c.areaM2, 0.1), kg: kg[i])
        else
          HarvestPart(
            plotId: c.plotId,
            share: atLeast(c.share * portion, 0.000001),
            rows: c.rows == null
                ? null
                : atLeast((c.rows! * portion * 10).roundToDouble() / 10, 0.1),
            rowsTotal: c.rowsTotal,
            areaM2: atLeast(c.areaM2 * portion, 0.1),
            kg: kg[i],
          ),
    ];
  }

  return [for (final net in netKg) partsOf(net)];
}

/// One weighed load. Movement data: changed by a reversal plus a new row
/// (CLAUDE.md rule 2).
class HarvestLoad {
  const HarvestLoad({
    required this.id,
    required this.harvestedOn,
    required this.season,
    required this.netKg,
    required this.parts,
    required this.split,
    required this.createdBy,
    this.grossKg,
    this.tareKg,
    this.oechsle,
    this.moisturePct,
    this.proteinPct,
    this.sugarPct,
    this.buyer,
    this.ticketNumber,
    this.notes,
    this.isReversal = false,
    this.correctsId,
    this.syncState = RowSyncState.synced,
    this.rejectReason,
  });

  /// As the server sends it, by pull or to the web.
  factory HarvestLoad.fromJson(String id, Map<String, dynamic> j) {
    final day = DateTime.parse(j['harvested_on'] as String);
    return HarvestLoad(
      id: id,
      harvestedOn: DateTime.utc(day.year, day.month, day.day),
      season: j['season'] as int,
      netKg: _num(j['net_kg']),
      grossKg: _maybe(j['gross_kg']),
      tareKg: _maybe(j['tare_kg']),
      parts: [
        for (final p in j['parts'] as List<dynamic>)
          HarvestPart.fromJson(p as Map<String, dynamic>),
      ],
      split: HarvestSplit.values.byName(j['split'] as String),
      oechsle: _maybe(j['oechsle']),
      moisturePct: _maybe(j['moisture_pct']),
      proteinPct: _maybe(j['protein_pct']),
      sugarPct: _maybe(j['sugar_pct']),
      buyer: j['buyer'] as String?,
      ticketNumber: j['ticket_number'] as String?,
      notes: j['notes'] as String?,
      createdBy: j['created_by'] as String,
      correctsId: j['corrects_id'] as String?,
      isReversal: j['is_reversal'] as bool,
    );
  }

  final String id;

  /// Calendar day as UTC midnight.
  final DateTime harvestedOn;
  final int season;
  final double netKg;
  final double? grossKg;
  final double? tareKg;
  final List<HarvestPart> parts;
  final HarvestSplit split;
  final double? oechsle;
  final double? moisturePct;
  final double? proteinPct;
  final double? sugarPct;
  final String? buyer;
  final String? ticketNumber;
  final String? notes;
  final bool isReversal;
  final String? correctsId;
  final String createdBy;
  final RowSyncState syncState;
  final String? rejectReason;

  /// Shared out by area over several plots: what each gave is not known.
  bool get estimated => parts.length > 1 && split == HarvestSplit.area;

  Map<String, Object?> toPayload() => {
    'harvested_on': _wireDay(harvestedOn),
    'season': season,
    'net_kg': netKg.toStringAsFixed(1),
    'gross_kg': grossKg?.toStringAsFixed(1),
    'tare_kg': tareKg?.toStringAsFixed(1),
    'parts': [for (final p in parts) p.toJson()],
    'split': split.name,
    'oechsle': oechsle?.toStringAsFixed(1),
    'moisture_pct': moisturePct?.toStringAsFixed(1),
    'protein_pct': proteinPct?.toStringAsFixed(1),
    'sugar_pct': sugarPct?.toStringAsFixed(1),
    'buyer': buyer,
    'ticket_number': ticketNumber,
    'notes': notes,
    'corrects_id': correctsId,
    'is_reversal': isReversal,
  };

  /// The row that cancels this one; the same content, as the server checks.
  HarvestLoad reversal({required String id, required String createdBy}) => HarvestLoad(
    id: id,
    harvestedOn: harvestedOn,
    season: season,
    netKg: netKg,
    grossKg: grossKg,
    tareKg: tareKg,
    parts: parts,
    split: split,
    oechsle: oechsle,
    moisturePct: moisturePct,
    proteinPct: proteinPct,
    sugarPct: sugarPct,
    buyer: buyer,
    ticketNumber: ticketNumber,
    notes: notes,
    isReversal: true,
    correctsId: this.id,
    createdBy: createdBy,
    syncState: RowSyncState.pending,
  );
}

/// "Harvested completely", or open again; the latest one of a plot and year counts.
class HarvestMark {
  const HarvestMark({
    required this.id,
    required this.plotId,
    required this.season,
    required this.finished,
    required this.createdBy,
    this.syncState = RowSyncState.synced,
  });

  factory HarvestMark.fromJson(String id, Map<String, dynamic> j) => HarvestMark(
    id: id,
    plotId: j['plot_id'] as String,
    season: j['season'] as int,
    finished: j['finished'] as bool,
    createdBy: j['created_by'] as String,
  );

  /// UUIDv7: later marks have larger ids.
  final String id;
  final String plotId;
  final int season;
  final bool finished;
  final String createdBy;
  final RowSyncState syncState;

  Map<String, Object?> toPayload() => {
    'plot_id': plotId,
    'season': season,
    'finished': finished,
    'corrects_id': null,
    'is_reversal': false,
  };
}

/// Everything recorded, of all years.
class HarvestData {
  HarvestData({required List<HarvestLoad> loads, required this.marks}) : loads = _valid(loads);

  static final empty = HarvestData(loads: const [], marks: const []);

  /// Loads that count or were refused: neither a reversal nor reversed, newest first.
  final List<HarvestLoad> loads;
  final List<HarvestMark> marks;

  static List<HarvestLoad> _valid(List<HarvestLoad> all) {
    bool refused(HarvestLoad l) => l.syncState == RowSyncState.rejected;
    final reversed = {
      for (final l in all)
        if (l.isReversal && !refused(l)) l.correctsId,
    };
    // The server does not know a refused load and refuses its reversal, too.
    final dropped = {
      for (final l in all)
        if (l.isReversal) l.correctsId,
    };
    return [
      for (final l in all)
        if (!l.isReversal && !(refused(l) ? dropped : reversed).contains(l.id)) l,
    ]..sort((a, b) {
      final byDay = b.harvestedOn.compareTo(a.harvestedOn);
      return byDay != 0 ? byDay : b.id.compareTo(a.id);
    });
  }

  List<HarvestLoad> loadsIn(int season) => [
    for (final l in loads)
      if (l.season == season) l,
  ];

  Set<int> get seasons => {for (final l in loads) l.season};

  /// Plots harvested completely in [season].
  Set<String> finishedIn(int season) {
    final latest = <String, HarvestMark>{};
    for (final m in marks) {
      if (m.season != season || m.syncState == RowSyncState.rejected) continue;
      final known = latest[m.plotId];
      if (known == null || m.id.compareTo(known.id) > 0) latest[m.plotId] = m;
    }
    return {
      for (final m in latest.values)
        if (m.finished) m.plotId,
    };
  }

  /// What each plot gave in [season]. [areaOf] is the plot's whole area in m².
  Map<String, PlotHarvest> plotsIn(int season, double? Function(String plotId) areaOf) {
    final finished = finishedIn(season);
    final result = <String, PlotHarvest>{};
    for (final load in loadsIn(season)) {
      if (load.syncState == RowSyncState.rejected) continue;
      for (final part in load.parts) {
        (result[part.plotId] ??= PlotHarvest._(
          plotId: part.plotId,
          season: season,
          finished: finished.contains(part.plotId),
          plotAreaM2: areaOf(part.plotId),
        ))._add(load, part);
      }
    }
    return result;
  }
}

/// A mean weighted by the kilograms it was measured on.
class _Mean {
  var _sum = 0.0;
  var _kg = 0.0;

  void add(double? value, double kg) {
    if (value == null) return;
    _sum += value * kg;
    _kg += kg;
  }

  double? get value => _kg <= 0 ? null : _sum / _kg;
}

/// What one plot gave in one harvest year.
class PlotHarvest {
  PlotHarvest._({
    required this.plotId,
    required this.season,
    required this.finished,
    required this.plotAreaM2,
  });

  final String plotId;
  final int season;

  /// Harvested completely; before that the yield is provisional.
  final bool finished;
  final double? plotAreaM2;

  var kg = 0.0;
  var loads = 0;

  /// Some of it was shared out by area with other plots.
  var estimated = false;
  var _areaM2 = 0.0;
  final _oechsle = _Mean();
  final _moisture = _Mean();
  final _protein = _Mean();
  final _sugar = _Mean();

  void _add(HarvestLoad load, HarvestPart part) {
    kg += part.kg;
    loads++;
    estimated |= load.estimated;
    _areaM2 += part.areaM2;
    _oechsle.add(load.oechsle, part.kg);
    _moisture.add(load.moisturePct, part.kg);
    _protein.add(load.proteinPct, part.kg);
    _sugar.add(load.sugarPct, part.kg);
  }

  double? get oechsle => _oechsle.value;
  double? get moisturePct => _moisture.value;
  double? get proteinPct => _protein.value;
  double? get sugarPct => _sugar.value;

  /// The whole plot once it is finished, else what the loads name, at most the plot.
  double get harvestedM2 {
    final whole = plotAreaM2;
    if (whole == null) return _areaM2;
    return finished || _areaM2 > whole ? whole : _areaM2;
  }

  double? get kgPerHa => harvestedM2 <= 0 ? null : kg / harvestedM2 * 10000;
}

/// Several plots together, e.g. all of one variety.
class HarvestGroup {
  HarvestGroup(this.name, this.kind);

  final String name;
  final PlotKind kind;
  final plots = <PlotHarvest>[];

  double get kg => plots.fold(0, (s, p) => s + p.kg);

  double? get kgPerHa {
    final area = plots.fold(0.0, (s, p) => s + p.harvestedM2);
    return area <= 0 ? null : kg / area * 10000;
  }

  bool get finished => plots.every((p) => p.finished);
}

/// The plots of a year by variety or crop, the largest harvest first.
List<HarvestGroup> harvestGroups(
  Iterable<PlotHarvest> harvests,
  Map<String, PlotInfo> plots,
  String Function(PlotInfo? plot, int season) nameOf,
) {
  final groups = <String, HarvestGroup>{};
  for (final h in harvests) {
    final plot = plots[h.plotId];
    final name = nameOf(plot, h.season);
    final kind = plot?.kind ?? PlotKind.vineyard;
    (groups['${kind.name}/$name'] ??= HarvestGroup(name, kind)).plots.add(h);
  }
  for (final g in groups.values) {
    g.plots.sort((a, b) => b.kg.compareTo(a.kg));
  }
  return groups.values.toList()..sort((a, b) => b.kg.compareTo(a.kg));
}
