import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../api/api_exception.dart';
import '../../assistant/assistant.dart';
import '../../auth/auth_controller.dart';
import '../../auth/session.dart';
import '../../core/time.dart';
import '../../l10n/gen/app_localizations.dart';
import '../messages.dart';
import '../widgets/app_page.dart';
import '../widgets/readable.dart';
import '../widgets/sheet.dart';
import 'assistant_chat.dart';

/// Claude or ChatGPT with the person's own subscription (ADR-098): the address to
/// add, the code from the login page, the own connections and who is "Person N".
class ConnectionsScreen extends ConsumerStatefulWidget {
  const ConnectionsScreen({super.key});

  @override
  ConsumerState<ConnectionsScreen> createState() => _ConnectionsScreenState();
}

class _ConnectionsScreenState extends ConsumerState<ConnectionsScreen> {
  List<Connection>? _mine;
  List<Connection>? _everyone;
  List<PersonRef>? _people;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final api = ref.read(assistantApiProvider);
    if (api == null) return;
    final admin = ref.read(currentUserProvider)?.role == Role.admin;
    try {
      final results = await Future.wait([
        api.connections(),
        if (admin) api.connections(everyone: true),
      ]);
      final people = await api.people();
      if (!mounted) return;
      setState(() {
        _mine = results.first;
        _everyone = admin ? results.last : null;
        _people = people;
        _error = null;
      });
    } on Object catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  Future<void> _enterCode() async {
    final l10n = AppLocalizations.of(context);
    final api = ref.read(assistantApiProvider);
    if (api == null) return;
    final code = await showDialog<String>(
      context: context,
      builder: (context) => const _CodeDialog(),
    );
    if (code == null || code.trim().isEmpty || !mounted) return;
    final PendingConnection pending;
    try {
      pending = await api.checkCode(code);
    } on Object catch (e) {
      if (mounted) showSnack(context, connectorErrorText(l10n, e));
      return;
    }
    if (!mounted) return;
    final allow = await showDialog<bool>(
      context: context,
      builder: (context) => AppAlert(
        title: Text(l10n.connectorConfirmTitle(pending.clientName)),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Text(l10n.connectorConfirmText(pending.clientName, pending.redirectHost)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.connectorDeny),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.connectorAllow),
          ),
        ],
      ),
    );
    if (allow == null || !mounted) return;
    try {
      await api.decide(code, allow: allow);
      if (!mounted) return;
      showSnack(context, allow ? l10n.connectorAllowed : l10n.connectorDenied);
      await _load();
    } on Object catch (e) {
      if (mounted) showSnack(context, connectorErrorText(l10n, e));
    }
  }

  Future<void> _revoke(Connection c) async {
    final l10n = AppLocalizations.of(context);
    final api = ref.read(assistantApiProvider);
    if (api == null) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AppAlert(
        title: Text(l10n.connectorRevokeTitle(c.clientName)),
        content: Text(l10n.connectorRevokeText),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l10n.cancel)),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.connectorRevoke),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      await api.revoke(c.id);
      await _load();
    } on Object catch (e) {
      if (mounted) showSnack(context, errorText(l10n, e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final status = ref.watch(assistantStatusProvider).value;
    final url = status?.connectorUrl;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final mine = _mine;
    final everyone = _everyone;
    final people = _people;

    Widget connectionTile(Connection c, {bool withUser = false}) => ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.link),
      title: Text(withUser ? '${c.clientName} · ${c.userName}' : c.clientName),
      subtitle: Text(
        l10n.connectorSince(
          AppTime.formatDate(c.createdAt, locale),
          c.lastUsedAt == null ? '–' : AppTime.formatDateTime(c.lastUsedAt!, locale),
        ),
      ),
      trailing: IconButton(
        tooltip: l10n.connectorRevoke,
        icon: const Icon(Icons.link_off),
        onPressed: () => _revoke(c),
      ),
    );

    return Scaffold(
      appBar: PageBar(title: Text(l10n.connectorTitle), backTo: '/settings'),
      body: _error != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Text(connectorErrorText(l10n, _error!), textAlign: TextAlign.center),
              ),
            )
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: Readable.padding(context, const EdgeInsets.all(16)),
                children: [
                  Text(l10n.connectorIntro, style: theme.textTheme.bodyMedium),
                  if (url != null) ...[
                    const SizedBox(height: 16),
                    Text(l10n.connectorAddress, style: theme.textTheme.titleSmall),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Expanded(
                          child: SelectableText(
                            url,
                            style: theme.textTheme.bodyLarge?.copyWith(fontFamily: 'monospace'),
                          ),
                        ),
                        IconButton(
                          tooltip: l10n.connectorCopy,
                          icon: const Icon(Icons.copy),
                          onPressed: () async {
                            await Clipboard.setData(ClipboardData(text: url));
                            if (context.mounted) showSnack(context, l10n.connectorCopied);
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(l10n.connectorStepsClaude, style: theme.textTheme.bodySmall),
                    const SizedBox(height: 4),
                    Text(l10n.connectorStepsChatgpt, style: theme.textTheme.bodySmall),
                  ],
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: _enterCode,
                    icon: const Icon(Icons.pin_outlined),
                    label: Text(l10n.connectorEnterCode),
                  ),
                  const Divider(height: 32),
                  Text(l10n.connectorMine, style: theme.textTheme.titleSmall),
                  if (mine == null)
                    const Padding(
                      padding: EdgeInsets.all(16),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (mine.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Text(l10n.connectorNone, style: theme.textTheme.bodySmall),
                    )
                  else
                    for (final c in mine) connectionTile(c),
                  if (everyone != null) ...[
                    const Divider(height: 32),
                    Text(l10n.connectorEveryone, style: theme.textTheme.titleSmall),
                    if (everyone.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Text(l10n.connectorNone, style: theme.textTheme.bodySmall),
                      )
                    else
                      for (final c in everyone) connectionTile(c, withUser: true),
                  ],
                  const Divider(height: 32),
                  Text(l10n.connectorPeople, style: theme.textTheme.titleSmall),
                  const SizedBox(height: 4),
                  Text(l10n.connectorPeopleHint, style: theme.textTheme.bodySmall),
                  if (people != null)
                    for (final p in people)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        dense: true,
                        leading: SizedBox(
                          width: 88,
                          child: Text(
                            p.ref,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        title: Text(p.name),
                        subtitle: p.active ? null : Text(l10n.connectorInactive),
                      ),
                ],
              ),
            ),
    );
  }
}

class _CodeDialog extends StatefulWidget {
  const _CodeDialog();

  @override
  State<_CodeDialog> createState() => _CodeDialogState();
}

class _CodeDialogState extends State<_CodeDialog> {
  final _code = TextEditingController();

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AppAlert(
      title: Text(l10n.connectorEnterCode),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.connectorCodeHint),
          const SizedBox(height: 12),
          TextField(
            controller: _code,
            autofocus: true,
            textCapitalization: TextCapitalization.characters,
            autocorrect: false,
            enableSuggestions: false,
            decoration: const InputDecoration(hintText: 'ABCD-2345'),
            onSubmitted: (v) => Navigator.pop(context, v),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l10n.cancel)),
        FilledButton(
          onPressed: () => Navigator.pop(context, _code.text),
          child: Text(l10n.connectorCheck),
        ),
      ],
    );
  }
}

String connectorErrorText(AppLocalizations l10n, Object error) => switch (error) {
  ApiException(code: 'code_unknown') => l10n.connectorCodeUnknown,
  ApiException(code: 'too_many_attempts') => l10n.connectorTooManyAttempts,
  ApiException(code: 'connector_off' || 'module_off') => l10n.connectorOff,
  _ => assistantErrorText(l10n, error),
};
