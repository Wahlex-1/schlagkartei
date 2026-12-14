import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api/api_client.dart';
import '../auth/auth_controller.dart';
import '../farm/modules.dart';

/// KI-Assistent (ADR-095): online only. It answers questions about the farm's data
/// and suggests entries; a suggestion opens the normal form, nothing is saved here.

class AssistantStatus {
  const AssistantStatus({
    required this.available,
    this.reason,
    this.remaining,
    this.connector = false,
    this.connectorUrl,
  });

  factory AssistantStatus.fromJson(Map<String, dynamic> j) => AssistantStatus(
    available: j['available'] as bool,
    reason: j['reason'] as String?,
    remaining: j['remaining'] as int?,
    connector: j['connector'] as bool? ?? false,
    connectorUrl: j['connector_url'] as String?,
  );

  static const unavailable = AssistantStatus(available: false);

  final bool available;

  /// module_off, not_configured, not_allowed, limit_reached or key_unreadable.
  final String? reason;
  final int? remaining;

  /// This person may connect Claude or ChatGPT to the server (ADR-098).
  final bool connector;
  final String? connectorUrl;
}

/// Who is behind "Person N" in answers from Claude or ChatGPT (ADR-098).
class PersonRef {
  const PersonRef({required this.ref, required this.name, required this.active});

  factory PersonRef.fromJson(Map<String, dynamic> j) =>
      PersonRef(ref: j['ref'] as String, name: j['name'] as String, active: j['active'] as bool);

  final String ref;
  final String name;
  final bool active;
}

/// A connection waiting for the code typed in the app.
class PendingConnection {
  const PendingConnection({required this.clientName, required this.redirectHost});

  factory PendingConnection.fromJson(Map<String, dynamic> j) => PendingConnection(
    clientName: j['client_name'] as String,
    redirectHost: j['redirect_host'] as String,
  );

  final String clientName;
  final String redirectHost;
}

class Connection {
  const Connection({
    required this.id,
    required this.clientName,
    required this.userName,
    required this.createdAt,
    this.lastUsedAt,
  });

  factory Connection.fromJson(Map<String, dynamic> j) => Connection(
    id: j['id'] as String,
    clientName: j['client_name'] as String,
    userName: j['user_name'] as String,
    createdAt: DateTime.parse(j['created_at'] as String),
    lastUsedAt: switch (j['last_used_at']) {
      final String at => DateTime.parse(at),
      _ => null,
    },
  );

  final String id;
  final String clientName;
  final String userName;
  final DateTime createdAt;
  final DateTime? lastUsedAt;
}

class ChatTurn {
  const ChatTurn({required this.fromUser, required this.text, this.proposals = const []});

  final bool fromUser;
  final String text;
  final List<Proposal> proposals;

  Map<String, Object> toJson() => {'role': fromUser ? 'user' : 'assistant', 'text': text};
}

/// A suggested entry: "work_entry", "task" or "alert" with the server's data.
class Proposal {
  const Proposal(this.kind, this.data);

  factory Proposal.fromJson(Map<String, dynamic> j) =>
      Proposal(j['kind'] as String, (j['data'] as Map).cast<String, dynamic>());

  final String kind;
  final Map<String, dynamic> data;

  /// {"id": …, "name": …} or null.
  ({String id, String name})? ref(String key) => switch (data[key]) {
    {'id': final String id, 'name': final String name} => (id: id, name: name),
    _ => null,
  };

  List<({String id, String name})> refs(String key) => [
    for (final r in (data[key] as List?) ?? const [])
      if (r case {'id': final String id, 'name': final String name}) (id: id, name: name),
  ];

  String? text(String key) => data[key] as String?;
}

class ChatAnswer {
  const ChatAnswer({required this.text, required this.proposals, required this.remaining});

  factory ChatAnswer.fromJson(Map<String, dynamic> j) => ChatAnswer(
    text: j['text'] as String,
    proposals: [
      for (final p in j['proposals'] as List) Proposal.fromJson(p as Map<String, dynamic>),
    ],
    remaining: j['remaining'] as int,
  );

  final String text;
  final List<Proposal> proposals;
  final int remaining;
}

class AssistantSettings {
  const AssistantSettings({
    required this.configured,
    required this.provider,
    required this.model,
    required this.models,
    required this.hasKey,
    required this.keyHint,
    required this.keyUnreadable,
    required this.allowStaff,
    required this.allowSeasonal,
    required this.monthlyLimit,
    required this.consentVersion,
    required this.consented,
    required this.usedThisMonth,
    required this.inputTokensThisMonth,
    required this.outputTokensThisMonth,
    this.mcpEnabled = false,
    this.mcpConsentVersion = '1',
    this.mcpConsented = false,
    this.mcpUrl,
  });

  factory AssistantSettings.fromJson(Map<String, dynamic> j) => AssistantSettings(
    configured: j['configured'] as bool,
    provider: j['provider'] as String,
    model: j['model'] as String,
    models: {
      for (final MapEntry(:key, :value) in (j['models'] as Map).entries)
        key as String: [for (final m in value as List) m as String],
    },
    hasKey: j['has_key'] as bool,
    keyHint: j['key_hint'] as String?,
    keyUnreadable: j['key_unreadable'] as bool,
    allowStaff: j['allow_staff'] as bool,
    allowSeasonal: j['allow_seasonal'] as bool,
    monthlyLimit: j['monthly_limit'] as int,
    consentVersion: j['consent_version'] as String,
    consented: j['consented'] as bool,
    usedThisMonth: j['used_this_month'] as int,
    inputTokensThisMonth: j['input_tokens_this_month'] as int,
    outputTokensThisMonth: j['output_tokens_this_month'] as int,
    mcpEnabled: j['mcp_enabled'] as bool? ?? false,
    mcpConsentVersion: j['mcp_consent_version'] as String? ?? '1',
    mcpConsented: j['mcp_consented'] as bool? ?? false,
    mcpUrl: j['mcp_url'] as String?,
  );

  final bool configured;

  /// "anthropic" or "openai".
  final String provider;
  final String model;
  final Map<String, List<String>> models;
  final bool hasKey;
  final String? keyHint;
  final bool keyUnreadable;
  final bool allowStaff;
  final bool allowSeasonal;
  final int monthlyLimit;
  final String consentVersion;
  final bool consented;
  final int usedThisMonth;
  final int inputTokensThisMonth;
  final int outputTokensThisMonth;

  /// Connector for Claude and ChatGPT (ADR-098); null url = server not on HTTPS.
  final bool mcpEnabled;
  final String mcpConsentVersion;
  final bool mcpConsented;
  final String? mcpUrl;
}

class AssistantApi {
  AssistantApi(this._api);

  final ApiClient _api;

  Future<AssistantStatus> status() async =>
      AssistantStatus.fromJson(await _api.get('/api/v1/assistant/status') as Map<String, dynamic>);

  Future<ChatAnswer> chat(List<ChatTurn> turns, Map<String, String> context) async =>
      ChatAnswer.fromJson(
        await _api.post(
          '/api/v1/assistant/chat',
          body: {
            'turns': [for (final t in turns) t.toJson()],
            'context': context,
          },
        ) as Map<String, dynamic>,
      );

  Future<AssistantSettings> settings() async =>
      AssistantSettings.fromJson(await _api.get('/api/v1/admin/assistant') as Map<String, dynamic>);

  /// [apiKey] null keeps the stored key, "" removes it; [acceptedNotice] is the
  /// version of the notice the farm manager confirmed just now.
  Future<AssistantSettings> save({
    required String provider,
    required String model,
    required bool allowStaff,
    required bool allowSeasonal,
    required int monthlyLimit,
    String? apiKey,
    String? acceptedNotice,
    bool? mcpEnabled,
    String? acceptedMcpNotice,
  }) async => AssistantSettings.fromJson(
    await _api.put(
      '/api/v1/admin/assistant',
      body: {
        'provider': provider,
        'model': model,
        'api_key': apiKey,
        'allow_staff': allowStaff,
        'allow_seasonal': allowSeasonal,
        'monthly_limit': monthlyLimit,
        'accepted_notice': acceptedNotice,
        'mcp_enabled': mcpEnabled,
        'accepted_mcp_notice': acceptedMcpNotice,
      },
    ) as Map<String, dynamic>,
  );

  Future<List<PersonRef>> people() async => [
    for (final p in await _api.get('/api/v1/assistant/people') as List)
      PersonRef.fromJson(p as Map<String, dynamic>),
  ];

  Future<PendingConnection> checkCode(String code) async => PendingConnection.fromJson(
    await _api.post('/api/v1/assistant/connect/check', body: {'code': code})
        as Map<String, dynamic>,
  );

  Future<void> decide(String code, {required bool allow}) async {
    await _api.post('/api/v1/assistant/connect/decide', body: {'code': code, 'allow': allow});
  }

  /// Own connections; [everyone] lists all of the farm (farm manager only).
  Future<List<Connection>> connections({bool everyone = false}) async => [
    for (final c in await _api.get(
      '/api/v1/assistant/connections',
      query: {'everyone': '$everyone'},
    ) as List)
      Connection.fromJson(c as Map<String, dynamic>),
  ];

  Future<void> revoke(String id) async {
    await _api.delete('/api/v1/assistant/connections/$id');
  }

  /// Null on success, otherwise the error code.
  Future<String?> test() async {
    final j = await _api.post('/api/v1/admin/assistant/test') as Map<String, dynamic>;
    return j['ok'] == true ? null : j['code'] as String? ?? 'assistant_provider_error';
  }
}

final assistantApiProvider = Provider<AssistantApi?>((ref) {
  final services = ref.watch(servicesProvider);
  return services == null ? null : AssistantApi(services.api);
});

/// Whether the button shows; unavailable while offline or with the module off.
final assistantStatusProvider = FutureProvider<AssistantStatus>((ref) async {
  final modules = await ref.watch(farmModulesProvider.future);
  final api = ref.watch(assistantApiProvider);
  if (!modules.assistant || api == null) return AssistantStatus.unavailable;
  try {
    return await api.status();
  } on Object {
    return AssistantStatus.unavailable;
  }
});
