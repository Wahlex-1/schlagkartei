import 'dart:convert';

import '../core/ids.dart';
import '../data/database.dart';
import 'photo_store.dart';

/// Kinds of alerts (docs/SPEC.md §4, ADR-038).
enum AlertCategory { disease, pest, damage, infrastructure, other }

enum AlertEventKind { seen, resolved, comment }

/// Derived from the events, never stored.
enum AlertStatus { open, seen, resolved }

/// A choice within a category, kept by `admin`, e.g. Peronospora.
class AlertSubtypeInfo {
  const AlertSubtypeInfo({
    required this.id,
    required this.category,
    required this.names,
    required this.sortOrder,
    required this.active,
    required this.version,
  });

  factory AlertSubtypeInfo.fromJson(Map<String, dynamic> j) => AlertSubtypeInfo(
    id: j['id'] as String,
    category: AlertCategory.values.byName(j['category'] as String),
    names: _names(j['name_l10n']),
    sortOrder: j['sort_order'] as int? ?? 0,
    active: j['active'] as bool? ?? true,
    version: j['version'] as int,
  );

  final String id;
  final AlertCategory category;
  final Map<String, String> names;
  final int sortOrder;
  final bool active;
  final int version;

  /// German is the reference language (rule 5).
  String nameIn(String language) => names[language] ?? names['de'] ?? '';
}

class AlertEventInfo {
  const AlertEventInfo({
    required this.id,
    required this.alertId,
    required this.kind,
    required this.ts,
    required this.createdBy,
    this.text,
    this.isReversal = false,
    this.correctsId,
    this.syncState = RowSyncState.synced,
    this.rejectReason,
  });

  factory AlertEventInfo.fromJson(Map<String, dynamic> j, {required String alertId}) =>
      AlertEventInfo(
        id: j['id'] as String,
        alertId: alertId,
        kind: AlertEventKind.values.byName(j['kind'] as String),
        ts: DateTime.parse(j['ts'] as String).toUtc(),
        text: j['text'] as String?,
        createdBy: j['created_by'] as String,
        isReversal: j['is_reversal'] as bool? ?? false,
        correctsId: j['corrects_id'] as String?,
      );

  final String id;
  final String alertId;
  final AlertEventKind kind;
  final DateTime ts;
  final String? text;
  final String createdBy;
  final bool isReversal;
  final String? correctsId;
  final RowSyncState syncState;
  final String? rejectReason;

  Map<String, Object?> toPayload() => {
    'alert_id': alertId,
    'kind': kind.name,
    'ts': ts.toUtc().toIso8601String(),
    'text': text,
    'is_reversal': isReversal,
    'corrects_id': correctsId,
  };
}

class AlertPhotoInfo {
  const AlertPhotoInfo({
    required this.id,
    required this.alertId,
    required this.sha256,
    required this.sizeBytes,
    required this.width,
    required this.height,
    required this.createdBy,
    this.kind = PhotoKind.alert,
    this.uploaded = true,
    this.isReversal = false,
    this.correctsId,
    this.syncState = RowSyncState.synced,
  });

  factory AlertPhotoInfo.fromJson(
    Map<String, dynamic> j, {
    required String alertId,
    PhotoKind kind = PhotoKind.alert,
  }) => AlertPhotoInfo(
    kind: kind,
    id: j['id'] as String,
    alertId: alertId,
    sha256: j['sha256'] as String,
    sizeBytes: j['size_bytes'] as int? ?? 0,
    width: j['width'] as int,
    height: j['height'] as int,
    createdBy: j['created_by'] as String? ?? '',
    isReversal: j['is_reversal'] as bool? ?? false,
    correctsId: j['corrects_id'] as String?,
  );

  final String id;

  /// The alert, or the defect for [PhotoKind.machineEvent] (ADR-039).
  final String alertId;
  final PhotoKind kind;
  final String sha256;
  final int sizeBytes;
  final int width;
  final int height;
  final String createdBy;

  /// Whether the file reached the server; false for photos still on this device.
  final bool uploaded;
  final bool isReversal;
  final String? correctsId;
  final RowSyncState syncState;

  /// The same photo, e.g. as key for loading its file once.
  @override
  bool operator ==(Object other) =>
      other is AlertPhotoInfo && other.id == id && other.sha256 == sha256;

  @override
  int get hashCode => Object.hash(id, sha256);

  Map<String, Object?> toPayload() => {
    'alert_id': alertId,
    'sha256': sha256,
    'content_type': 'image/jpeg',
    'size_bytes': sizeBytes,
    'width': width,
    'height': height,
    'is_reversal': isReversal,
    'corrects_id': correctsId,
  };
}

/// An alert with its events and photos.
class AlertInfo {
  const AlertInfo({
    required this.id,
    required this.ts,
    required this.category,
    required this.createdBy,
    this.lat,
    this.lon,
    this.plotId,
    this.subtypeId,
    this.subtypeText,
    this.severity,
    this.incidencePct,
    this.description,
    this.isReversal = false,
    this.correctsId,
    this.events = const [],
    this.photos = const [],
    this.syncState = RowSyncState.synced,
    this.rejectReason,
  });

  factory AlertInfo.fromJson(Map<String, dynamic> j) {
    final id = j['id'] as String;
    return AlertInfo(
      id: id,
      ts: DateTime.parse(j['ts'] as String).toUtc(),
      lat: (j['lat'] as num?)?.toDouble(),
      lon: (j['lon'] as num?)?.toDouble(),
      plotId: j['plot_id'] as String?,
      category: AlertCategory.values.byName(j['category'] as String),
      subtypeId: j['subtype_id'] as String?,
      subtypeText: j['subtype_text'] as String?,
      severity: j['severity'] as int?,
      incidencePct: _number(j['incidence_pct']),
      description: j['description'] as String?,
      createdBy: j['created_by'] as String,
      isReversal: j['is_reversal'] as bool? ?? false,
      correctsId: j['corrects_id'] as String?,
      events: [
        for (final e in j['events'] as List<dynamic>? ?? const [])
          AlertEventInfo.fromJson(e as Map<String, dynamic>, alertId: id),
      ],
      photos: [
        for (final p in j['photos'] as List<dynamic>? ?? const [])
          AlertPhotoInfo.fromJson(p as Map<String, dynamic>, alertId: id),
      ],
    );
  }

  final String id;
  final DateTime ts;

  /// Tapped on the map (EPSG:4326); null when only the plot is known.
  final double? lat;
  final double? lon;
  final String? plotId;
  final AlertCategory category;
  final String? subtypeId;

  /// Free text when the list has nothing fitting.
  final String? subtypeText;

  /// 0–5, optional.
  final int? severity;
  final double? incidencePct;
  final String? description;
  final String createdBy;
  final bool isReversal;
  final String? correctsId;
  final List<AlertEventInfo> events;
  final List<AlertPhotoInfo> photos;
  final RowSyncState syncState;
  final String? rejectReason;

  AlertInfo withDetails(List<AlertEventInfo> events, List<AlertPhotoInfo> photos) => AlertInfo(
    id: id,
    ts: ts,
    lat: lat,
    lon: lon,
    plotId: plotId,
    category: category,
    subtypeId: subtypeId,
    subtypeText: subtypeText,
    severity: severity,
    incidencePct: incidencePct,
    description: description,
    createdBy: createdBy,
    isReversal: isReversal,
    correctsId: correctsId,
    events: events,
    photos: photos,
    syncState: syncState,
    rejectReason: rejectReason,
  );

  /// Events that count: neither reversals, reversed nor rejected.
  List<AlertEventInfo> get validEvents {
    final reversed = {
      for (final e in events)
        if (e.isReversal && e.syncState != RowSyncState.rejected) ?e.correctsId,
    };
    return [
      for (final e in events)
        if (!e.isReversal && e.syncState != RowSyncState.rejected && !reversed.contains(e.id)) e,
    ];
  }

  List<AlertPhotoInfo> get validPhotos {
    final reversed = {
      for (final p in photos)
        if (p.isReversal && p.syncState != RowSyncState.rejected) ?p.correctsId,
    };
    return [
      for (final p in photos)
        if (!p.isReversal && p.syncState != RowSyncState.rejected && !reversed.contains(p.id)) p,
    ];
  }

  /// Resolved wins over seen; a reversed event no longer counts.
  AlertStatus get status {
    final kinds = {for (final e in validEvents) e.kind};
    if (kinds.contains(AlertEventKind.resolved)) return AlertStatus.resolved;
    if (kinds.contains(AlertEventKind.seen)) return AlertStatus.seen;
    return AlertStatus.open;
  }

  Map<String, Object?> toPayload() => {
    'ts': ts.toUtc().toIso8601String(),
    'lat': lat,
    'lon': lon,
    'plot_id': plotId,
    'category': category.name,
    'subtype_id': subtypeId,
    'subtype_text': subtypeText,
    'severity': severity,
    'incidence_pct': incidencePct,
    'description': description,
    'is_reversal': isReversal,
    'corrects_id': correctsId,
  };
}

/// Valid alerts, newest first; reversals and reversed ones are left out.
List<AlertInfo> currentAlerts(Iterable<AlertInfo> all) {
  final reversed = {
    for (final a in all)
      if (a.isReversal && a.syncState != RowSyncState.rejected) ?a.correctsId,
  };
  return [
    for (final a in all)
      if (!a.isReversal && !reversed.contains(a.id) && a.syncState != RowSyncState.rejected) a,
  ]..sort((a, b) => b.ts.compareTo(a.ts));
}

/// Admin and staff mark alerts seen or resolved; anyone comments (ADR-038).
bool maySetStatus({required bool seasonal}) => !seasonal;

/// The recording person or `admin` may reverse an alert (rule 2).
bool mayReverseAlert(AlertInfo a, {required String userId, required bool isAdmin}) =>
    !a.isReversal && a.syncState != RowSyncState.rejected && (isAdmin || a.createdBy == userId);

/// Builds alerts, events and their reversals for the signed-in user.
class AlertBookings {
  const AlertBookings({required this.userId});

  final String userId;

  AlertInfo create({
    required AlertCategory category,
    double? lat,
    double? lon,
    String? plotId,
    String? subtypeId,
    String? subtypeText,
    int? severity,
    double? incidencePct,
    String? description,
    DateTime? ts,
  }) => AlertInfo(
    id: newId(),
    ts: (ts ?? DateTime.now()).toUtc(),
    lat: lat,
    lon: lon,
    plotId: plotId,
    category: category,
    subtypeId: subtypeId,
    subtypeText: subtypeText,
    severity: severity,
    incidencePct: incidencePct,
    description: description,
    createdBy: userId,
    syncState: RowSyncState.pending,
  );

  AlertEventInfo event(String alertId, AlertEventKind kind, {String? text}) => AlertEventInfo(
    id: newId(),
    alertId: alertId,
    kind: kind,
    ts: DateTime.now().toUtc(),
    text: text,
    createdBy: userId,
    syncState: RowSyncState.pending,
  );

  /// Same content as the original, as the server compares it (rule 2).
  AlertInfo reversal(AlertInfo original) => AlertInfo(
    id: newId(),
    ts: original.ts,
    lat: original.lat,
    lon: original.lon,
    plotId: original.plotId,
    category: original.category,
    subtypeId: original.subtypeId,
    subtypeText: original.subtypeText,
    severity: original.severity,
    incidencePct: original.incidencePct,
    description: original.description,
    createdBy: userId,
    isReversal: true,
    correctsId: original.id,
    syncState: RowSyncState.pending,
  );

  AlertEventInfo eventReversal(AlertEventInfo original) => AlertEventInfo(
    id: newId(),
    alertId: original.alertId,
    kind: original.kind,
    ts: original.ts,
    text: original.text,
    createdBy: userId,
    isReversal: true,
    correctsId: original.id,
    syncState: RowSyncState.pending,
  );
}

Map<String, String> _names(Object? value) => {
  for (final e in ((value is String ? jsonDecode(value) : value) as Map<String, dynamic>).entries)
    e.key: e.value as String,
};

double? _number(Object? value) => switch (value) {
  final num n => n.toDouble(),
  final String s => double.tryParse(s),
  _ => null,
};
