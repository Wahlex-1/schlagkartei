import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../assistant/assistant.dart';
import '../../l10n/gen/app_localizations.dart';
import '../messages.dart';
import '../widgets/app_page.dart';
import '../widgets/readable.dart';
import '../widgets/sheet.dart';
import 'assistant_chat.dart';

/// KI-Assistent for `admin` (ADR-095): provider, own API key, who may ask and the
/// monthly limit. The key goes to the server and never comes back.
class AssistantSettingsScreen extends ConsumerStatefulWidget {
  const AssistantSettingsScreen({super.key});

  @override
  ConsumerState<AssistantSettingsScreen> createState() => _AssistantSettingsScreenState();
}

class _AssistantSettingsScreenState extends ConsumerState<AssistantSettingsScreen> {
  AssistantSettings? _saved;
  Object? _error;
  var _busy = false;

  String _provider = 'anthropic';
  final _model = TextEditingController();
  final _key = TextEditingController();
  final _limit = TextEditingController();
  var _allowStaff = true;
  var _allowSeasonal = false;
  var _removeKey = false;
  var _mcpEnabled = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _model.dispose();
    _key.dispose();
    _limit.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final api = ref.read(assistantApiProvider);
    if (api == null) return;
    try {
      _apply(await api.settings());
    } on Object catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  void _apply(AssistantSettings s) {
    if (!mounted) return;
    setState(() {
      _saved = s;
      _provider = s.provider;
      _model.text = s.model;
      _limit.text = '${s.monthlyLimit}';
      _allowStaff = s.allowStaff;
      _allowSeasonal = s.allowSeasonal;
      _key.clear();
      _removeKey = false;
      _mcpEnabled = s.mcpEnabled;
    });
  }

  int? get _limitValue {
    final v = int.tryParse(_limit.text.trim());
    return v != null && v >= 1 && v <= 100000 ? v : null;
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    final saved = _saved;
    final api = ref.read(assistantApiProvider);
    final limit = _limitValue;
    if (saved == null || api == null) return;
    if (limit == null || _model.text.trim().isEmpty) {
      showSnack(context, l10n.assistantCheckFields);
      return;
    }
    final newKey = _key.text.trim();
    final keepsKey = newKey.isNotEmpty || (saved.hasKey && !_removeKey);
    final needsNotice = keepsKey && (!saved.consented || saved.provider != _provider);
    String? accepted;
    if (needsNotice) {
      final ok = await showAssistantNotice(context, _provider);
      if (ok != true) return;
      accepted = saved.consentVersion;
    }
    String? acceptedMcp;
    if (_mcpEnabled && !saved.mcpConsented) {
      if (!mounted) return;
      final ok = await showConnectorNotice(context);
      if (ok != true) return;
      acceptedMcp = saved.mcpConsentVersion;
    }
    setState(() => _busy = true);
    try {
      final result = await api.save(
        provider: _provider,
        model: _model.text.trim(),
        allowStaff: _allowStaff,
        allowSeasonal: _allowSeasonal,
        monthlyLimit: limit,
        apiKey: _removeKey ? '' : (newKey.isEmpty ? null : newKey),
        acceptedNotice: accepted,
        mcpEnabled: _mcpEnabled,
        acceptedMcpNotice: acceptedMcp,
      );
      _apply(result);
      ref.invalidate(assistantStatusProvider);
      if (mounted) showSnack(context, l10n.saved);
    } on Object catch (e) {
      if (mounted) showSnack(context, assistantErrorText(l10n, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _test() async {
    final l10n = AppLocalizations.of(context);
    final api = ref.read(assistantApiProvider);
    if (api == null) return;
    setState(() => _busy = true);
    try {
      final code = await api.test();
      if (mounted) {
        showSnack(context, code == null ? l10n.assistantTestOk : assistantCodeText(l10n, code));
      }
    } on Object catch (e) {
      if (mounted) showSnack(context, assistantErrorText(l10n, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final saved = _saved;
    final models = saved?.models[_provider] ?? const <String>[];
    return Scaffold(
      appBar: PageBar(
        title: Text(l10n.assistantTitle),
        backTo: '/settings',
        actions: [SaveAction(label: l10n.save, onPressed: _busy || saved == null ? null : _save)],
      ),
      body: _error != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Text(assistantErrorText(l10n, _error!), textAlign: TextAlign.center),
              ),
            )
          : saved == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: Readable.padding(context, const EdgeInsets.all(16)),
              children: [
                Text(l10n.assistantSettingsIntro, style: theme.textTheme.bodyMedium),
                const SizedBox(height: 16),
                Text(l10n.assistantProvider, style: theme.textTheme.titleSmall),
                const SizedBox(height: 8),
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'anthropic', label: Text('Claude (Anthropic)')),
                    ButtonSegment(value: 'openai', label: Text('ChatGPT (OpenAI)')),
                  ],
                  selected: {_provider},
                  onSelectionChanged: (s) => setState(() {
                    _provider = s.single;
                    final list = saved.models[_provider] ?? const <String>[];
                    if (!list.contains(_model.text) && list.isNotEmpty) _model.text = list.first;
                  }),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _model,
                  decoration: InputDecoration(
                    labelText: l10n.assistantModel,
                    helperText: l10n.assistantModelHint,
                    suffixIcon: models.isEmpty
                        ? null
                        : PopupMenuButton<String>(
                            icon: const Icon(Icons.arrow_drop_down),
                            onSelected: (m) => setState(() => _model.text = m),
                            itemBuilder: (_) => [
                              for (final m in models) PopupMenuItem(value: m, child: Text(m)),
                            ],
                          ),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _key,
                  obscureText: true,
                  autocorrect: false,
                  enableSuggestions: false,
                  enabled: !_removeKey,
                  decoration: InputDecoration(
                    labelText: l10n.assistantKey,
                    helperText: saved.keyUnreadable
                        ? l10n.assistantKeyUnreadable
                        : saved.hasKey
                        ? l10n.assistantKeyStored(saved.keyHint ?? '')
                        : l10n.assistantKeyHint,
                    helperMaxLines: 3,
                  ),
                ),
                if (saved.hasKey)
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    value: _removeKey,
                    onChanged: (v) => setState(() => _removeKey = v ?? false),
                    title: Text(l10n.assistantKeyRemove),
                  ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerLeft,
                  child: OutlinedButton.icon(
                    onPressed: _busy || !saved.hasKey ? null : _test,
                    icon: const Icon(Icons.network_check),
                    label: Text(l10n.assistantTest),
                  ),
                ),
                const Divider(height: 32),
                Text(l10n.assistantWho, style: theme.textTheme.titleSmall),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _allowStaff,
                  onChanged: (v) => setState(() => _allowStaff = v),
                  title: Text(l10n.assistantAllowStaff),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _allowSeasonal,
                  onChanged: (v) => setState(() => _allowSeasonal = v),
                  title: Text(l10n.assistantAllowSeasonal),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _limit,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: InputDecoration(
                    labelText: l10n.assistantLimit,
                    helperText: l10n.assistantLimitHint,
                    helperMaxLines: 2,
                    errorText: _limitValue == null ? l10n.assistantLimitInvalid : null,
                  ),
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 16),
                Text(
                  l10n.assistantUsage(
                    saved.usedThisMonth,
                    saved.monthlyLimit,
                    saved.inputTokensThisMonth,
                    saved.outputTokensThisMonth,
                  ),
                  style: theme.textTheme.bodySmall,
                ),
                const Divider(height: 32),
                Text(l10n.assistantNoticeTitle, style: theme.textTheme.titleSmall),
                const SizedBox(height: 4),
                AssistantNoticeText(provider: _provider),
                const Divider(height: 32),
                Text(l10n.connectorSettingsTitle, style: theme.textTheme.titleSmall),
                const SizedBox(height: 4),
                Text(l10n.connectorSettingsIntro, style: theme.textTheme.bodyMedium),
                if (saved.mcpUrl == null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      l10n.connectorNoHttps,
                      style: TextStyle(color: theme.colorScheme.error),
                    ),
                  )
                else ...[
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    value: _mcpEnabled,
                    onChanged: (v) => setState(() => _mcpEnabled = v),
                    title: Text(l10n.connectorSwitch),
                    subtitle: Text(l10n.connectorSwitchHint),
                  ),
                  if (saved.mcpEnabled)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: OutlinedButton.icon(
                        onPressed: () => context.push('/assistant/connections'),
                        icon: const Icon(Icons.hub_outlined),
                        label: Text(l10n.connectorTitle),
                      ),
                    ),
                ],
                const SizedBox(height: 16),
                Text(l10n.connectorNoticeTitle, style: theme.textTheme.titleSmall),
                const SizedBox(height: 4),
                const ConnectorNoticeText(),
              ],
            ),
    );
  }
}

/// Where the data go and what follows from it; confirmed before a key is kept.
class AssistantNoticeText extends StatelessWidget {
  const AssistantNoticeText({required this.provider, super.key});

  final String provider;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final name = provider == 'openai' ? 'OpenAI' : 'Anthropic';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final text in [
          l10n.assistantNoticeTransfer(name),
          l10n.assistantNoticeWhat,
          l10n.assistantNoticeNames,
          l10n.assistantNoticeTraining(name),
          l10n.assistantNoticeContract(name),
          l10n.assistantNoticeSaving,
        ])
          Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(text)),
      ],
    );
  }
}

Future<bool?> showAssistantNotice(BuildContext context, String provider) {
  final l10n = AppLocalizations.of(context);
  return showDialog<bool>(
    context: context,
    builder: (context) => AppAlert(
      title: Text(l10n.assistantNoticeTitle),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: SingleChildScrollView(child: AssistantNoticeText(provider: provider)),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l10n.cancel)),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: Text(l10n.assistantNoticeAccept),
        ),
      ],
    ),
  );
}

/// Notice for the connector: the person's own subscription, possibly with training.
class ConnectorNoticeText extends StatelessWidget {
  const ConnectorNoticeText({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final text in [
          l10n.connectorNoticeTransfer,
          l10n.connectorNoticeWhat,
          l10n.connectorNoticeNames,
          l10n.connectorNoticeTraining,
          l10n.connectorNoticeContract,
          l10n.connectorNoticeSaving,
        ])
          Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(text)),
      ],
    );
  }
}

Future<bool?> showConnectorNotice(BuildContext context) {
  final l10n = AppLocalizations.of(context);
  return showDialog<bool>(
    context: context,
    builder: (context) => AppAlert(
      title: Text(l10n.connectorNoticeTitle),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: const SingleChildScrollView(child: ConnectorNoticeText()),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l10n.cancel)),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: Text(l10n.assistantNoticeAccept),
        ),
      ],
    ),
  );
}
