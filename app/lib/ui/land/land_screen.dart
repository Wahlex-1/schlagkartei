import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';

import '../../l10n/gen/app_localizations.dart';
import '../../land/land.dart';
import '../../map/base_map.dart';
import '../../map/place_names.dart';
import '../../plots/geometry.dart';
import '../widgets/app_page.dart';
import '../widgets/glass.dart';
import '../widgets/inset_group.dart';
import '../widgets/readable.dart';
import 'land_texts.dart';

enum _View { map, list, payday }

/// Leases, plough swaps and agreements of the farm's parcels (ADR-089).
class LandScreen extends ConsumerStatefulWidget {
  const LandScreen({super.key});

  @override
  ConsumerState<LandScreen> createState() => _LandScreenState();
}

class _LandScreenState extends ConsumerState<LandScreen> {
  var _view = _View.map;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final data = ref.watch(landDataProvider);
    return AppPage(
      title: l10n.landTitle,
      large: false,
      grouped: _view != _View.map,
      actions: [
        IconButton(
          tooltip: l10n.landRefresh,
          icon: const Icon(Icons.refresh),
          onPressed: () => ref.invalidate(landDataProvider),
        ),
        PopupMenuButton<String>(
          icon: const Icon(Icons.add),
          tooltip: l10n.landAdd,
          onSelected: (path) => unawaited(context.push(path)),
          itemBuilder: (_) => [
            PopupMenuItem(value: '/admin/land/parcels/new', child: Text(l10n.landAddParcels)),
            PopupMenuItem(value: '/admin/land/lessors/new', child: Text(l10n.landAddLessor)),
          ],
        ),
      ],
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(52),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
          child: SegmentedButton<_View>(
            segments: [
              ButtonSegment(value: _View.map, label: Text(l10n.landViewMap)),
              ButtonSegment(value: _View.list, label: Text(l10n.landViewList)),
              ButtonSegment(value: _View.payday, label: Text(l10n.landViewPayday)),
            ],
            selected: {_view},
            showSelectedIcon: false,
            onSelectionChanged: (s) => setState(() => _view = s.single),
          ),
        ),
      ),
      body: switch (data) {
        AsyncError(:final error) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(landErrorText(l10n, error), textAlign: TextAlign.center),
          ),
        ),
        AsyncData(:final value) => switch (_view) {
          _View.map => _LandMap(value),
          _View.list => _LandList(value),
          _View.payday => const _PaydayView(),
        },
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }
}

// --- map ------------------------------------------------------------------------------

class _LandMap extends StatefulWidget {
  const _LandMap(this.data);

  final LandData data;

  @override
  State<_LandMap> createState() => _LandMapState();
}

class _LandMapState extends State<_LandMap> {
  final _controller = MapController();
  final _hits = LayerHitNotifier<String>(null);
  final Set<ParcelState> _hidden = {};
  var _legend = true;

  @override
  void dispose() {
    _controller.dispose();
    _hits.dispose();
    super.dispose();
  }

  CameraFit? _fit() {
    final bounds = boundsOf(widget.data.parcels.expand((p) => p.polygons));
    if (bounds == null) return null;
    return CameraFit.bounds(
      bounds: LatLngBounds(bounds.$1, bounds.$2),
      padding: const EdgeInsets.all(40),
      maxZoom: 18,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final data = widget.data;
    final shown = [
      for (final p in data.parcels)
        if (!_hidden.contains(data.stateOf(p))) p,
    ];
    final points = {
      for (final p in data.parcels)
        if (labelPoint(p.polygons) case final LatLng point) p.id: point,
    };
    final states = {for (final p in data.parcels) data.stateOf(p)};
    return BaseMap(
      controller: _controller,
      initialFit: _fit(),
      layers: [
        GestureDetector(
          onTap: () {
            final hit = _hits.value?.hitValues.firstOrNull;
            if (hit != null) unawaited(context.push('/admin/land/parcels/$hit'));
          },
          child: PolygonLayer<String>(
            hitNotifier: _hits,
            simplificationTolerance: 0.3,
            polygons: [
              for (final p in shown)
                for (final rings in p.polygons)
                  Polygon<String>(
                    points: rings.outer,
                    holePointsList: rings.holes,
                    color: stateColor(data.stateOf(p)).withValues(alpha: 0.4),
                    borderColor: stateColor(data.stateOf(p)),
                    borderStrokeWidth: 2,
                    pattern: data.stateOf(p) == ParcelState.swappedOut
                        ? StrokePattern.dashed(segments: const [8, 5])
                        : const StrokePattern.solid(),
                    hitValue: p.id,
                  ),
            ],
          ),
        ),
        // A dashed line from the parcel given away to the one worked instead.
        IgnorePointer(
          child: PolylineLayer(
            polylines: [
              for (final s in data.swaps)
                if (!s.ended &&
                    points[s.givenParcelId] != null &&
                    points[s.receivedParcelId] != null)
                  Polyline(
                    points: [points[s.givenParcelId]!, points[s.receivedParcelId]!],
                    color: stateColor(ParcelState.swappedIn),
                    strokeWidth: 3,
                    pattern: StrokePattern.dashed(segments: const [10, 6]),
                  ),
            ],
          ),
        ),
        IgnorePointer(
          child: MarkerLayer(
            markers: [
              for (final p in shown)
                if (points[p.id] case final point?)
                  Marker(
                    point: point,
                    width: 110,
                    height: 22,
                    child: Center(child: OutlinedLabel(p.parcelNumber, fontSize: 12)),
                  ),
            ],
          ),
        ),
      ],
      controls: [
        GlassButton(
          icon: Icons.legend_toggle,
          tooltip: l10n.landLegend,
          selected: _legend,
          onPressed: () => setState(() => _legend = !_legend),
        ),
      ],
      overlays: [
        if (data.parcels.isEmpty)
          Center(
            child: Glass(
              radius: 18,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(l10n.landEmpty, textAlign: TextAlign.center),
              ),
            ),
          ),
        if (_legend && states.isNotEmpty)
          Align(
            alignment: Alignment.bottomLeft,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 28),
              child: Glass(
                radius: 14,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final s in ParcelState.values)
                        if (states.contains(s))
                          InkWell(
                            onTap: () => setState(
                              () => _hidden.contains(s) ? _hidden.remove(s) : _hidden.add(s),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    _hidden.contains(s)
                                        ? Icons.check_box_outline_blank
                                        : Icons.square,
                                    size: 16,
                                    color: stateColor(s),
                                  ),
                                  const SizedBox(width: 6),
                                  Text(stateLabel(l10n, s)),
                                ],
                              ),
                            ),
                          ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

// --- list -----------------------------------------------------------------------------

enum _Filter { all, ending, noContract, swaps, owned }

class _LandList extends StatefulWidget {
  const _LandList(this.data);

  final LandData data;

  @override
  State<_LandList> createState() => _LandListState();
}

class _LandListState extends State<_LandList> {
  var _filter = _Filter.all;

  bool _matches(LandParcel p) {
    final state = widget.data.stateOf(p);
    return switch (_filter) {
      _Filter.all => true,
      _Filter.ending => state == ParcelState.leaseEnding,
      _Filter.noContract =>
        state == ParcelState.leaseWithoutContract || state == ParcelState.leaseMissing,
      _Filter.swaps => widget.data.swapsOf(p.id).isNotEmpty,
      _Filter.owned => p.tenure == Tenure.owned,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final data = widget.data;
    final parcels = data.parcels.where(_matches).toList();
    final leased = [
      for (final p in data.parcels)
        if (p.tenure == Tenure.leased) p,
    ];
    final leasedArea = leased.fold(0.0, (s, p) => s + (p.areaM2 ?? 0));
    final ownedArea = data.parcels
        .where((p) => p.tenure == Tenure.owned)
        .fold(0.0, (s, p) => s + (p.areaM2 ?? 0));
    final rent = data.leases.where((l) => l.current).fold(0.0, (s, l) => s + (l.yearlyRent ?? 0));
    final byDistrict = <String, List<LandParcel>>{};
    for (final p in parcels) {
      byDistrict.putIfAbsent(p.district, () => []).add(p);
    }
    return ListView(
      padding: Readable.padding(context, const EdgeInsets.symmetric(vertical: 8)),
      children: [
        FactGroup([
          (l10n.landTenureOwned, areaText(ownedArea, locale)),
          (l10n.landTenureLeased, areaText(leasedArea, locale)),
          (l10n.landRentPerYear, money(rent, locale)),
        ]),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              for (final f in _Filter.values) ...[
                ChoiceChip(
                  label: Text(switch (f) {
                    _Filter.all => l10n.landFilterAll,
                    _Filter.ending => l10n.landStateEnding,
                    _Filter.noContract => l10n.landFilterNoContract,
                    _Filter.swaps => l10n.landFilterSwaps,
                    _Filter.owned => l10n.landTenureOwned,
                  }),
                  selected: _filter == f,
                  onSelected: (_) => setState(() => _filter = f),
                ),
                const SizedBox(width: 8),
              ],
            ],
          ),
        ),
        if (parcels.isEmpty)
          Padding(
            padding: const EdgeInsets.all(24),
            child: Text(l10n.landEmpty, textAlign: TextAlign.center),
          ),
        for (final MapEntry(key: district, value: list) in byDistrict.entries)
          InsetGroup(
            header: district,
            dividerIndent: 52,
            children: [
              for (final p in list)
                ListTile(
                  leading: Icon(Icons.square, color: stateColor(data.stateOf(p))),
                  title: Text('${l10n.landParcelShort} ${p.parcelNumber}'),
                  subtitle: Text(_subtitle(l10n, locale, p), maxLines: 2),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push('/admin/land/parcels/${p.id}'),
                ),
            ],
          ),
        if (data.lessors.isNotEmpty)
          InsetGroup(
            header: l10n.landLessors,
            dividerIndent: 16,
            children: [
              for (final lessor in data.lessors)
                ListTile(
                  title: Text(lessor.name),
                  subtitle: Text(
                    l10n.landLessorLeases(
                      data.leases.where((l) => l.lessorId == lessor.id && l.current).length,
                    ),
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push('/admin/land/lessors/${lessor.id}'),
                ),
            ],
          ),
      ],
    );
  }

  String _subtitle(AppLocalizations l10n, String locale, LandParcel p) {
    final data = widget.data;
    final leases = data.leasesOf(p.id).where((l) => l.current).toList();
    return [
      stateLabel(l10n, data.stateOf(p)),
      areaText(p.areaM2, locale),
      for (final l in leases) ?data.lessor(l.lessorId)?.name,
      if (leases.any((l) => l.currentEnd != null))
        l10n.landUntil(day(leases.firstWhere((l) => l.currentEnd != null).currentEnd!, locale)),
      if (p.plots.isNotEmpty) p.plots.join(', '),
    ].join(' · ');
  }
}

// --- payday ---------------------------------------------------------------------------

class _PaydayView extends ConsumerStatefulWidget {
  const _PaydayView();

  @override
  ConsumerState<_PaydayView> createState() => _PaydayViewState();
}

class _PaydayViewState extends ConsumerState<_PaydayView> {
  DateTime? _on;
  Future<Payday>? _future;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    final api = landApi(ref);
    if (api != null) setState(() => _future = api.payday(on: _on));
  }

  Future<void> _pick(DateTime current) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked == null) return;
    _on = picked;
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    return FutureBuilder<Payday>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.hasError) return Center(child: Text(landErrorText(l10n, snapshot.error!)));
        final payday = snapshot.data;
        if (payday == null) return const Center(child: CircularProgressIndicator());
        return ListView(
          padding: Readable.padding(context, const EdgeInsets.symmetric(vertical: 8)),
          children: [
            InsetGroup(
              footer: l10n.landPaydayHint,
              children: [
                InsetRow(
                  title: l10n.landPaydayDay,
                  value: day(payday.day, locale),
                  icon: Icons.event,
                  onTap: () => _pick(payday.day),
                ),
              ],
            ),
            InsetGroup(
              header: l10n.landPaydayWho,
              dividerIndent: 16,
              children: [
                for (final line in payday.lines)
                  ListTile(
                    title: Text(line.name ?? l10n.landNoLessor),
                    subtitle: Text(
                      [
                        l10n.landLessorLeases(line.leases),
                        if (line.withoutRent > 0) l10n.landWithoutRent(line.withoutRent),
                      ].join(' · '),
                    ),
                    trailing: Text(
                      money(line.amount, locale),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    onTap: line.lessorId == null
                        ? null
                        : () => context.push('/admin/land/lessors/${line.lessorId}'),
                  ),
                ListTile(
                  title: Text(
                    l10n.landPaydayTotal,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  trailing: Text(
                    money(payday.total, locale),
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}
