import '../api/api_client.dart';

class PushItem {
  const PushItem({required this.table, required this.id, required this.payload});

  final String table;
  final String id;
  final Map<String, Object?> payload;

  Map<String, Object?> toJson() => {'table': table, 'id': id, 'payload': payload};
}

enum PushStatus { accepted, duplicate, conflict, rejected }

class PushResult {
  const PushResult({required this.id, required this.status, this.reason});

  factory PushResult.fromJson(Map<String, dynamic> json) => PushResult(
    id: json['id'] as String,
    status: PushStatus.values.byName(json['status'] as String),
    reason: json['reason'] as String?,
  );

  final String id;
  final PushStatus status;
  final String? reason;
}

class PulledChange {
  const PulledChange({
    required this.table,
    required this.id,
    required this.serverSeq,
    required this.data,
  });

  factory PulledChange.fromJson(Map<String, dynamic> json) => PulledChange(
    table: json['table'] as String,
    id: json['id'] as String,
    serverSeq: json['server_seq'] as int,
    data: json['data'] as Map<String, dynamic>,
  );

  final String table;
  final String id;
  final int serverSeq;
  final Map<String, dynamic> data;
}

class PullPage {
  const PullPage({
    required this.changes,
    required this.cursor,
    required this.hasMore,
    this.features = const {},
  });

  final List<PulledChange> changes;
  final int cursor;
  final bool hasMore;

  /// What the server understands beyond the first protocol, e.g. "plant_height";
  /// empty for older servers (ADR-076).
  final Set<String> features;
}

/// Server side of the sync protocol (docs/SPEC.md §5).
abstract class SyncApi {
  Future<List<PushResult>> push(List<PushItem> items);
  Future<PullPage> pull(int cursor);
}

class HttpSyncApi implements SyncApi {
  HttpSyncApi(this._api);

  final ApiClient _api;

  @override
  Future<List<PushResult>> push(List<PushItem> items) async {
    final json = await _api.post(
      '/api/v1/sync/push',
      body: {
        'changes': [for (final i in items) i.toJson()],
      },
    ) as Map<String, dynamic>;
    return [
      for (final r in json['results'] as List<dynamic>)
        PushResult.fromJson(r as Map<String, dynamic>),
    ];
  }

  @override
  Future<PullPage> pull(int cursor) async {
    final json =
        await _api.get('/api/v1/sync/pull', query: {'cursor': '$cursor'}) as Map<String, dynamic>;
    return PullPage(
      changes: [
        for (final c in json['changes'] as List<dynamic>)
          PulledChange.fromJson(c as Map<String, dynamic>),
      ],
      cursor: json['cursor'] as int,
      hasMore: json['has_more'] as bool,
      features: {for (final f in json['features'] as List<dynamic>? ?? const []) f as String},
    );
  }
}
