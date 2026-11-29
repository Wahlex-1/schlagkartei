import '../api/api_client.dart';

/// Who does the research, as the research inbox states it (ADR-058).
class Researcher {
  Researcher.fromJson(Map<String, dynamic> j)
    : name = (j['researcher'] as String? ?? '').trim(),
      institution = (j['institution'] as String? ?? '').trim(),
      contact = (j['contact'] as String? ?? '').trim(),
      purpose = (j['purpose'] as String? ?? '').trim();

  final String name;
  final String institution;
  final String contact;
  final String purpose;

  bool get isNamed => name.isNotEmpty;
}

class ResearchExport {
  ResearchExport.fromJson(Map<String, dynamic> j)
    : quarter = j['quarter'] as String,
      sentAt = DateTime.parse(j['sent_at'] as String),
      rows = {for (final e in (j['rows'] as Map<String, dynamic>).entries) e.key: e.value as int};

  /// "2026-Q3", or "delete" for the deletion after a withdrawal.
  final String quarter;
  final DateTime sentAt;
  final Map<String, int> rows;

  bool get isDeletion => quarter == 'delete';
}

/// The farm's decision on the voluntary data donation (ADR-058).
class ResearchState {
  ResearchState.fromJson(Map<String, dynamic> j)
    : available = j['available'] as bool,
      researcher = _researcher(j['researcher']),
      consentVersion = j['consent_version'] as String,
      status = j['status'] as String?,
      decidedAt = _date(j['decided_at']),
      decidedBy = j['decided_by'] as String?,
      participantId = j['participant_id'] as String?,
      nextSend = _date(j['next_send']),
      lastAttemptAt = _date(j['last_attempt_at']),
      lastError = j['last_error'] as String?,
      deletePending = j['delete_pending'] as bool,
      exports = [
        for (final e in j['exports'] as List<dynamic>)
          ResearchExport.fromJson(e as Map<String, dynamic>),
      ];

  final bool available;
  final Researcher? researcher;
  final String consentVersion;

  /// "joined", "declined", "withdrawn", or null while nobody has decided.
  final String? status;
  final DateTime? decidedAt;
  final String? decidedBy;
  final String? participantId;
  final DateTime? nextSend;
  final DateTime? lastAttemptAt;
  final String? lastError;
  final bool deletePending;
  final List<ResearchExport> exports;

  bool get joined => status == 'joined';

  /// The one-time question at the start: only while undecided and the inbox names
  /// who does the research.
  bool get shouldAsk => available && status == null && (researcher?.isNamed ?? false);

  static Researcher? _researcher(Object? j) =>
      j is Map<String, dynamic> ? Researcher.fromJson(j) : null;
}

DateTime? _date(Object? v) => v == null ? null : DateTime.parse(v as String).toLocal();

class ResearchPreview {
  ResearchPreview.fromJson(Map<String, dynamic> j)
    : quarter = j['quarter'] as String,
      meta = j['meta'] as Map<String, dynamic>,
      rows = {for (final e in (j['rows'] as Map<String, dynamic>).entries) e.key: e.value as int},
      samples = {
        for (final e in (j['samples'] as Map<String, dynamic>).entries)
          e.key: [
            for (final r in e.value as List<dynamic>)
              {for (final c in (r as Map<String, dynamic>).entries) c.key: '${c.value}'},
          ],
      };

  final String quarter;
  final Map<String, dynamic> meta;
  final Map<String, int> rows;
  final Map<String, List<Map<String, String>>> samples;
}

class ResearchApi {
  ResearchApi(this._api);

  final ApiClient _api;
  static const _path = '/api/v1/admin/research';

  Future<ResearchState> load() async =>
      ResearchState.fromJson(await _api.get(_path) as Map<String, dynamic>);

  Future<ResearchState> decide({required bool join, required String consentVersion}) async =>
      ResearchState.fromJson(
        await _api.put(_path, body: {'join': join, 'consent_version': consentVersion})
            as Map<String, dynamic>,
      );

  Future<ResearchPreview> preview() async =>
      ResearchPreview.fromJson(await _api.get('$_path/preview') as Map<String, dynamic>);
}
