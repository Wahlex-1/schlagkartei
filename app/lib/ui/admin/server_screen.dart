import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../api/api_client.dart';
import '../../api/api_exception.dart';
import '../../auth/auth_controller.dart';
import '../../core/time.dart';
import '../../export/file_saver.dart';
import '../../l10n/gen/app_localizations.dart';
import '../messages.dart';
import '../widgets/app_page.dart';
import '../widgets/readable.dart';

/// What the server helper reports (ADR-092), from GET /api/v1/admin/server.
class ServerState {
  ServerState.fromJson(Map<String, dynamic> j)
    : installed = j['installed'] == true,
      available = j['available'] == true,
      repository = j['repository'] as String? ?? '',
      publicKey = j['public_key'] as String? ?? '',
      autoUpdate = j['auto_update'] == true,
      backupConfigured = (j['backup'] as Map<String, dynamic>?)?['configured'] == true,
      lastSuccess = DateTime.tryParse(
        (j['backup'] as Map<String, dynamic>?)?['last_success'] as String? ?? '',
      )?.toUtc(),
      failingSince = DateTime.tryParse(
        (j['backup'] as Map<String, dynamic>?)?['failing_since'] as String? ?? '',
      )?.toUtc(),
      requests = {
        for (final e in ((j['requests'] as Map<String, dynamic>?) ?? const {}).entries)
          e.key: (
            state: (e.value as Map<String, dynamic>)['state'] as String? ?? '',
            message: (e.value as Map<String, dynamic>)['message'] as String? ?? '',
          ),
      },
      emergency = j['emergency'] as Map<String, dynamic>?;

  final bool installed;
  final bool available;
  final String repository;
  final String publicKey;
  final bool autoUpdate;
  final bool backupConfigured;
  final DateTime? lastSuccess;
  final DateTime? failingSince;
  final Map<String, ({String state, String message})> requests;
  final Map<String, dynamic>? emergency;
}

/// The Storage Box user of a backup target such as
/// `sftp://u12345-sub1@u12345.your-storagebox.de:23//schlagkartei`, else null.
String? storageBoxUser(String repository) =>
    RegExp(r'^sftp:(?://)?(u\d+(?:-sub\d+)?)@u\d+\.your-storagebox\.de')
        .firstMatch(repository)
        ?.group(1);

/// Backup target, test backup, automatic updates and the backup password in the
/// browser; carried out on the server by infra/helfer.py (ADR-092). Web only.
class ServerScreen extends ConsumerStatefulWidget {
  const ServerScreen({super.key});

  @override
  ConsumerState<ServerScreen> createState() => _ServerScreenState();
}

class _ServerScreenState extends ConsumerState<ServerScreen> {
  ServerState? _state;
  Object? _error;
  // The request we wait for, and what it was for (shown while it runs).
  String? _pending;
  String? _pendingLabel;
  ({String state, String message})? _result;
  Timer? _poll;

  final _repository = TextEditingController();
  final _password = TextEditingController();
  final _keyId = TextEditingController();
  final _secret = TextEditingController();
  final _region = TextEditingController();
  final _boxUser = TextEditingController();
  final _boxPassword = TextEditingController();
  // Hetzner Storage Box by user and password (ADR-100) or any other target.
  bool? _box;

  ApiClient? get _api => ref.read(servicesProvider)?.api;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  @override
  void dispose() {
    _poll?.cancel();
    for (final c in [_repository, _password, _keyId, _secret, _region, _boxUser, _boxPassword]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    final api = _api;
    if (api == null) return;
    try {
      final json = await api.get('/api/v1/admin/server') as Map<String, dynamic>;
      if (!mounted) return;
      final state = ServerState.fromJson(json);
      setState(() {
        _state = state;
        _error = null;
        if (_repository.text.isEmpty) _repository.text = state.repository;
        _box ??= state.repository.isEmpty || state.repository.contains('.your-storagebox.de');
        if (_boxUser.text.isEmpty) {
          _boxUser.text = storageBoxUser(state.repository) ?? '';
        }
      });
      final pending = _pending;
      if (pending != null) {
        final r = state.requests[pending];
        if (r != null && (r.state == 'done' || r.state == 'failed')) {
          _poll?.cancel();
          setState(() {
            _result = r;
            _pending = null;
          });
        }
      }
    } on Object catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  Future<void> _send(String label, Future<Object?> Function(ApiClient api) call) async {
    final api = _api;
    if (api == null) return;
    final l10n = AppLocalizations.of(context);
    try {
      final json = await call(api) as Map<String, dynamic>;
      setState(() {
        _pending = json['request_id'] as String;
        _pendingLabel = label;
        _result = null;
      });
      _poll?.cancel();
      _poll = Timer.periodic(const Duration(seconds: 2), (_) => _load());
    } on ApiException catch (e) {
      if (!mounted) return;
      showSnack(context, switch (e.code) {
        'password_wrong' => l10n.serverPasswordWrong,
        'helper_unavailable' => l10n.serverHelperMissing,
        _ => errorText(l10n, e),
      });
    } on Object catch (e) {
      if (mounted) showSnack(context, errorText(l10n, e));
    }
  }

  bool get _usesKeys {
    final r = _repository.text.trim();
    return r.startsWith('s3:') || r.startsWith('b2:');
  }

  Future<void> _saveTarget() async {
    final l10n = AppLocalizations.of(context);
    final repository = _repository.text.trim();
    final b2 = repository.startsWith('b2:');
    String? value(TextEditingController c) => c.text.trim().isEmpty ? null : c.text.trim();
    await _send(
      l10n.serverTargetSave,
      (api) => api.post(
        '/api/v1/admin/server/backup-target',
        body: {
          'repository': repository,
          'password': _password.text,
          if (_usesKeys && !b2) ...{
            'aws_access_key_id': ?value(_keyId),
            'aws_secret_access_key': ?value(_secret),
            'aws_default_region': ?value(_region),
          },
          if (b2) ...{'b2_account_id': ?value(_keyId), 'b2_account_key': ?value(_secret)},
        },
      ),
    );
    _password.clear();
  }

  Future<void> _connectBox() async {
    final l10n = AppLocalizations.of(context);
    await _send(
      l10n.serverBoxConnect,
      (api) => api.post(
        '/api/v1/admin/server/storage-box',
        body: {
          'user': _boxUser.text.trim(),
          'box_password': _boxPassword.text,
          'password': _password.text,
        },
      ),
    );
    _password.clear();
    _boxPassword.clear();
  }

  Future<void> _passwordNoted() async {
    final l10n = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.serverPasswordNoted),
        content: Text(l10n.serverPasswordNotedConfirm),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l10n.cancel)),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.serverPasswordNoted),
          ),
        ],
      ),
    );
    if (ok ?? false) {
      await _send(
        l10n.serverPasswordNoted,
        (api) => api.post('/api/v1/admin/server/password-noted'),
      );
    }
  }

  Future<void> _sheet() async {
    final api = _api;
    if (api == null) return;
    final l10n = AppLocalizations.of(context);
    try {
      final bytes = await api.getBytes('/api/v1/admin/server/emergency.pdf');
      await saveFile(bytes, 'notfallblatt.pdf', 'application/pdf');
    } on Object catch (e) {
      if (mounted) showSnack(context, errorText(l10n, e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final state = _state;
    final mono = theme.textTheme.bodyMedium?.copyWith(fontFamily: 'monospace');
    final box = _box ?? true;
    return Scaffold(
      appBar: PageBar(
        title: Text(l10n.serverTitle),
        backTo: '/settings',
        actions: [
          IconButton(
            tooltip: l10n.serverRefresh,
            onPressed: _load,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: state == null
          ? Center(
              child: _error != null
                  ? Text(errorText(l10n, _error!))
                  : const CircularProgressIndicator(),
            )
          : ListView(
              padding: Readable.padding(context, const EdgeInsets.all(16)),
              children: [
                if (!state.available)
                  Card(
                    color: theme.colorScheme.errorContainer,
                    child: ListTile(
                      leading: const Icon(Icons.build_outlined),
                      title: Text(l10n.serverHelperMissing),
                      subtitle: SelectableText(
                        'sudo /opt/schlagkartei/infra/deploy.sh',
                        style: mono,
                      ),
                    ),
                  ),
                if (_pending != null || _result != null) ...[
                  Card(
                    child: ListTile(
                      leading: _pending != null
                          ? const SizedBox.square(
                              dimension: 24,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Icon(
                              _result?.state == 'done' ? Icons.check_circle : Icons.error,
                              color: _result?.state == 'done'
                                  ? theme.colorScheme.primary
                                  : theme.colorScheme.error,
                            ),
                      title: Text(_pendingLabel ?? ''),
                      subtitle: Text(
                        _pending != null ? l10n.serverRunning : (_result?.message ?? ''),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
                if (state.emergency case final e?) ...[
                  Text(l10n.serverPasswordTitle, style: theme.textTheme.titleMedium),
                  const SizedBox(height: 4),
                  Text(l10n.serverPasswordHint),
                  const SizedBox(height: 8),
                  SelectableText(e['restic_password'] as String? ?? '', style: mono),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      OutlinedButton.icon(
                        onPressed: _sheet,
                        icon: const Icon(Icons.print_outlined),
                        label: Text(l10n.serverEmergencySheet),
                      ),
                      FilledButton.icon(
                        onPressed: state.available && _pending == null ? _passwordNoted : null,
                        icon: const Icon(Icons.check),
                        label: Text(l10n.serverPasswordNoted),
                      ),
                    ],
                  ),
                  const Divider(height: 32),
                ],
                Text(l10n.serverBackupTitle, style: theme.textTheme.titleMedium),
                const SizedBox(height: 4),
                Text(switch (state) {
                  ServerState(repository: '') => l10n.serverBackupNone,
                  ServerState(failingSince: final since?) => l10n.backupFailingSince(
                    AppTime.formatDate(since, locale),
                  ),
                  ServerState(lastSuccess: final last?) => l10n.backupLastSuccess(
                    AppTime.formatDate(last, locale),
                  ),
                  _ => l10n.backupNeverSucceeded,
                }),
                const SizedBox(height: 12),
                SegmentedButton<bool>(
                  segments: [
                    ButtonSegment(value: true, label: Text(l10n.serverStorageBox)),
                    ButtonSegment(value: false, label: Text(l10n.serverOtherTarget)),
                  ],
                  selected: {box},
                  onSelectionChanged: (v) => setState(() => _box = v.first),
                ),
                const SizedBox(height: 12),
                if (box) ...[
                  Text(l10n.serverBoxHint, style: theme.textTheme.bodySmall),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _boxUser,
                    autocorrect: false,
                    decoration: InputDecoration(
                      labelText: l10n.serverBoxUser,
                      helperText: l10n.serverBoxUserHint,
                      helperMaxLines: 3,
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _boxPassword,
                    obscureText: true,
                    decoration: InputDecoration(labelText: l10n.serverBoxPassword),
                    onChanged: (_) => setState(() {}),
                  ),
                ] else
                  TextField(
                    controller: _repository,
                    decoration: InputDecoration(
                      labelText: l10n.serverTarget,
                      helperText: l10n.serverTargetHint,
                      helperMaxLines: 4,
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                if (!box && _usesKeys) ...[
                  const SizedBox(height: 16),
                  TextField(
                    controller: _keyId,
                    decoration: InputDecoration(labelText: l10n.serverKeyId),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _secret,
                    obscureText: true,
                    decoration: InputDecoration(labelText: l10n.serverKeySecret),
                  ),
                  if (_repository.text.trim().startsWith('s3:')) ...[
                    const SizedBox(height: 16),
                    TextField(
                      controller: _region,
                      decoration: InputDecoration(labelText: l10n.serverRegion),
                    ),
                  ],
                ],
                const SizedBox(height: 24),
                TextField(
                  controller: _password,
                  obscureText: true,
                  autofillHints: const [AutofillHints.password],
                  decoration: InputDecoration(
                    labelText: l10n.serverOwnPassword,
                    helperText: l10n.serverOwnPasswordHint,
                    helperMaxLines: 3,
                  ),
                ),
                const SizedBox(height: 16),
                // Why the button below does nothing yet.
                if (!state.available)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(l10n.serverUnavailable),
                  )
                else if (box && (_boxUser.text.trim().isEmpty || _boxPassword.text.isEmpty))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(l10n.serverBoxMissing),
                  ),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (box)
                      FilledButton(
                        onPressed:
                            state.available &&
                                _pending == null &&
                                _boxUser.text.trim().isNotEmpty &&
                                _boxPassword.text.isNotEmpty
                            ? _connectBox
                            : null,
                        child: Text(l10n.serverBoxConnect),
                      )
                    else
                      FilledButton(
                        onPressed: state.available && _pending == null ? _saveTarget : null,
                        child: Text(l10n.serverTargetSave),
                      ),
                    OutlinedButton.icon(
                      onPressed: state.available && _pending == null && state.repository.isNotEmpty
                          ? () => _send(
                              l10n.serverBackupTest,
                              (api) => api.post('/api/v1/admin/server/backup-test'),
                            )
                          : null,
                      icon: const Icon(Icons.cloud_upload_outlined),
                      label: Text(l10n.serverBackupTest),
                    ),
                  ],
                ),
                if (!box && state.publicKey.isNotEmpty && state.repository.startsWith('sftp:')) ...[
                  const SizedBox(height: 16),
                  Text(l10n.serverPublicKey, style: theme.textTheme.titleSmall),
                  const SizedBox(height: 4),
                  Text(l10n.serverPublicKeyHint, style: theme.textTheme.bodySmall),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Expanded(child: SelectableText(state.publicKey, style: mono)),
                      IconButton(
                        tooltip: l10n.serverCopy,
                        icon: const Icon(Icons.copy),
                        onPressed: () async {
                          await Clipboard.setData(ClipboardData(text: state.publicKey));
                          if (context.mounted) showSnack(context, l10n.serverCopied);
                        },
                      ),
                    ],
                  ),
                ],
                const Divider(height: 32),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  secondary: const Icon(Icons.system_update_alt),
                  title: Text(l10n.serverAutoUpdate),
                  subtitle: Text(l10n.serverAutoUpdateHint),
                  value: state.autoUpdate,
                  onChanged: state.available && _pending == null
                      ? (on) => _send(
                          l10n.serverAutoUpdate,
                          (api) => api.put('/api/v1/admin/server/auto-update', body: {'on': on}),
                        )
                      : null,
                ),
              ],
            ),
    );
  }
}
