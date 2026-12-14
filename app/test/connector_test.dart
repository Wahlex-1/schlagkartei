import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:schlagkartei/api/api_exception.dart';
import 'package:schlagkartei/assistant/assistant.dart';
import 'package:schlagkartei/assistant/prefill.dart';
import 'package:schlagkartei/l10n/gen/app_localizations_de.dart';
import 'package:schlagkartei/ui/assistant/connections_screen.dart';
import 'package:schlagkartei/ui/assistant/draft_screen.dart';

/// Connector for Claude and ChatGPT (ADR-098): links that open the form, references
/// back to names in the app, and the server's answers.

String _link(Object json) => base64Url.encode(utf8.encode(jsonEncode(json))).replaceAll('=', '');

void main() {
  const people = [
    PersonRef(ref: 'Person 1', name: 'Anna Wahl', active: true),
    PersonRef(ref: 'Person 12', name: 'Max Muster', active: true),
  ];

  test('a link from Claude opens the work form with names back in', () {
    final draft = decodeDraft(
      _link({
        'kind': 'work_entry',
        'data': {
          'work_type': {'id': 'wt1', 'name': 'Mulchen'},
          'plots': [
            {'id': 'p1', 'name': 'Bannäcker'},
          ],
          'date': '2026-12-12',
          'hours': 2.5,
          'people': [
            {'id': 'u12', 'name': 'Person 12'},
          ],
          'note': 'mit Person 12 und Person 1',
        },
      }),
    );
    expect(draft, isNotNull);
    final shown = revealDraft(draft!, people);
    // "Person 12" must not turn into "Anna Wahl2".
    expect(shown.text('note'), 'mit Max Muster und Anna Wahl');
    final prefill = WorkPrefill.fromProposal(shown);
    expect(prefill.crewIds, ['u12']);
    expect(prefill.plotIds, ['p1']);
    expect(prefill.hours, 2.5);
    expect(prefill.day, DateTime.utc(2026, 12, 12));
  });

  test('damaged or foreign links open nothing', () {
    expect(decodeDraft(null), isNull);
    expect(decodeDraft(''), isNull);
    expect(decodeDraft('%%%'), isNull);
    expect(decodeDraft(_link({'kind': 'delete_all', 'data': <String, Object?>{}})), isNull);
    expect(decodeDraft(_link(['work_entry'])), isNull);
  });

  test('status and settings read the connector fields, old servers stay off', () {
    final on = AssistantStatus.fromJson({
      'available': false,
      'reason': 'not_configured',
      'remaining': null,
      'connector': true,
      'connector_url': 'https://hof.example/mcp',
    });
    expect(on.connector, isTrue);
    expect(on.connectorUrl, 'https://hof.example/mcp');
    final old = AssistantStatus.fromJson({'available': true, 'remaining': 3});
    expect(old.connector, isFalse);

    final connection = Connection.fromJson({
      'id': 'g1',
      'client_name': 'Claude',
      'user_id': 'u1',
      'user_name': 'Anna Wahl',
      'created_at': '2026-12-13T10:00:00Z',
      'last_used_at': null,
    });
    expect(connection.clientName, 'Claude');
    expect(connection.lastUsedAt, isNull);
  });

  test('errors of the code have their own texts', () {
    final l10n = AppLocalizationsDe();
    expect(connectorErrorText(l10n, ApiException(404, 'code_unknown')), l10n.connectorCodeUnknown);
    expect(
      connectorErrorText(l10n, ApiException(429, 'too_many_attempts')),
      l10n.connectorTooManyAttempts,
    );
    expect(connectorErrorText(l10n, ApiException(403, 'connector_off')), l10n.connectorOff);
  });
}
