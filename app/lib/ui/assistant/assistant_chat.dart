import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../api/api_exception.dart';
import '../../assistant/assistant.dart';
import '../../assistant/prefill.dart';
import '../../auth/auth_controller.dart';
import '../../l10n/gen/app_localizations.dart';
import '../messages.dart';
import '../widgets/app_page.dart';

/// Text for the error codes of the assistant (ADR-095).
String assistantErrorText(AppLocalizations l10n, Object error) => switch (error) {
  ApiException(code: 'limit_reached') => l10n.assistantLimitReached,
  ApiException(code: 'not_allowed') => l10n.assistantNotAllowed,
  ApiException(code: 'not_configured' || 'key_unreadable') => l10n.assistantNotConfigured,
  ApiException(code: 'assistant_key_invalid') => l10n.assistantKeyInvalid,
  ApiException(code: 'assistant_no_credit') => l10n.assistantNoCredit,
  ApiException(code: 'assistant_model_unknown') => l10n.assistantModelUnknown,
  ApiException(code: 'assistant_provider_busy') => l10n.assistantProviderBusy,
  ApiException(code: 'assistant_provider_unreachable') => l10n.assistantProviderUnreachable,
  ApiException(code: 'assistant_refused') => l10n.assistantRefused,
  ApiException(code: 'assistant_too_many_steps') => l10n.assistantTooManySteps,
  ApiException(code: 'assistant_provider_error') => l10n.assistantProviderError,
  _ => errorText(l10n, error),
};

String assistantCodeText(AppLocalizations l10n, String code) =>
    assistantErrorText(l10n, ApiException(0, code));

/// The chat of this app session; the server keeps none.
class AssistantChat extends Notifier<List<ChatTurn>> {
  /// Starts empty for each sign-in, also when switching farms (ADR-103).
  @override
  List<ChatTurn> build() {
    ref.watch(servicesProvider);
    return const [];
  }

  void add(ChatTurn turn) => state = [...state, turn];

  void clear() => state = const [];
}

final assistantChatProvider = NotifierProvider<AssistantChat, List<ChatTurn>>(AssistantChat.new);

/// The assistant's button for an app bar; hidden while it is not available.
class AssistantButton extends ConsumerWidget {
  const AssistantButton({this.page = const {}, super.key});

  /// Where the person is, e.g. {"page": "plot", "plot_id": "…", "plot": "Bannäcker"}.
  final Map<String, String> page;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(assistantStatusProvider).value;
    if (status == null || !(status.available || status.reason == 'limit_reached')) {
      return const SizedBox.shrink();
    }
    return IconButton(
      tooltip: AppLocalizations.of(context).assistantTitle,
      icon: const Icon(Icons.auto_awesome_outlined),
      onPressed: () => openAssistant(context, page),
    );
  }
}

/// A panel on the right on wide screens, a full page on phones.
Future<void> openAssistant(BuildContext context, Map<String, String> page) {
  if (MediaQuery.sizeOf(context).width >= 700) {
    return showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
      pageBuilder: (context, _, _) => Align(
        alignment: Alignment.centerRight,
        child: Material(
          elevation: 8,
          child: SizedBox(
            width: 440,
            height: double.infinity,
            child: AssistantPanel(page: page),
          ),
        ),
      ),
    );
  }
  return Navigator.of(context, rootNavigator: true).push(
    MaterialPageRoute<void>(fullscreenDialog: true, builder: (_) => AssistantPanel(page: page)),
  );
}

class AssistantPanel extends ConsumerStatefulWidget {
  const AssistantPanel({this.page = const {}, super.key});

  final Map<String, String> page;

  @override
  ConsumerState<AssistantPanel> createState() => _AssistantPanelState();
}

class _AssistantPanelState extends ConsumerState<AssistantPanel> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  var _busy = false;
  Object? _error;

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _input.text.trim();
    final api = ref.read(assistantApiProvider);
    if (text.isEmpty || _busy || api == null) return;
    final chat = ref.read(assistantChatProvider.notifier)
      ..add(ChatTurn(fromUser: true, text: text));
    _input.clear();
    setState(() {
      _busy = true;
      _error = null;
    });
    _scrollDown();
    try {
      final answer = await api.chat(ref.read(assistantChatProvider), widget.page);
      chat.add(ChatTurn(fromUser: false, text: answer.text, proposals: answer.proposals));
    } on Object catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _busy = false);
      ref.invalidate(assistantStatusProvider);
      _scrollDown();
    }
  }

  void _scrollDown() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (_scroll.hasClients) _scroll.jumpTo(_scroll.position.maxScrollExtent);
  });

  void _open(Proposal p) {
    final (path, extra) = switch (p.kind) {
      'work_entry' => ('/work/new', WorkPrefill.fromProposal(p) as Object),
      'task' => ('/tasks/new', TaskPrefill.fromProposal(p)),
      _ => ('/alerts/new', AlertPrefill.fromProposal(p)),
    };
    final router = GoRouter.of(context);
    Navigator.of(context).pop();
    router.push(path, extra: extra);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final turns = ref.watch(assistantChatProvider);
    final status = ref.watch(assistantStatusProvider).value;
    final remaining = status?.remaining;
    return Scaffold(
      appBar: PageBar(
        title: Text(l10n.assistantTitle),
        actions: [
          if (turns.isNotEmpty)
            IconButton(
              tooltip: l10n.assistantNewChat,
              icon: const Icon(Icons.restart_alt),
              onPressed: _busy ? null : () => ref.read(assistantChatProvider.notifier).clear(),
            ),
        ],
      ),
      body: LayoutBuilder(
        builder: (context, room) => Column(
          children: [
            Expanded(
              child: ListView(
                controller: _scroll,
                padding: const EdgeInsets.all(12),
                children: [
                  if (turns.isEmpty) ...[
                    Text(l10n.assistantIntro, style: theme.textTheme.bodyMedium),
                    const SizedBox(height: 8),
                    for (final example in [
                      l10n.assistantExample1,
                      l10n.assistantExample2,
                      l10n.assistantExample3,
                    ])
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: ActionChip(
                          label: Text(example),
                          onPressed: () {
                            _input.text = example;
                            _send();
                          },
                        ),
                      ),
                  ],
                  for (final t in turns) ...[
                    _Bubble(turn: t),
                    for (final p in t.proposals) _ProposalCard(proposal: p, onOpen: () => _open(p)),
                  ],
                  if (_busy)
                    const Padding(
                      padding: EdgeInsets.all(12),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: CircularProgressIndicator(),
                      ),
                    ),
                  if (_error != null)
                    Padding(
                      padding: const EdgeInsets.all(8),
                      child: Text(
                        assistantErrorText(l10n, _error!),
                        style: TextStyle(color: theme.colorScheme.error),
                      ),
                    ),
                ],
              ),
            ),
            const Divider(height: 1),
            // Large text above an open keyboard: the note below scrolls away.
            ConstrainedBox(
              constraints: BoxConstraints(maxHeight: room.maxHeight * 0.7),
              child: SingleChildScrollView(
                child: SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _input,
                                minLines: 1,
                                maxLines: 4,
                                maxLength: 2000,
                                textInputAction: TextInputAction.send,
                                onSubmitted: (_) => _send(),
                                decoration: InputDecoration(
                                  hintText: l10n.assistantInputHint,
                                  counterText: '',
                                ),
                              ),
                            ),
                            IconButton(
                              tooltip: l10n.assistantSend,
                              icon: const Icon(Icons.send),
                              onPressed: _busy ? null : _send,
                            ),
                          ],
                        ),
                        Text(
                          remaining == null
                              ? l10n.assistantCloudNote
                              : '${l10n.assistantCloudNote} ${l10n.assistantRemaining(remaining)}',
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.turn});

  final ChatTurn turn;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Align(
      alignment: turn.fromUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 360),
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: turn.fromUser ? scheme.primaryContainer : scheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(12),
        ),
        child: SelectableText(turn.text),
      ),
    );
  }
}

/// A suggested entry: nothing is saved until the person saves the form.
class _ProposalCard extends StatelessWidget {
  const _ProposalCard({required this.proposal, required this.onOpen});

  final Proposal proposal;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = proposal;
    final plots = [for (final r in p.refs('plots')) r.name, ?p.ref('plot')?.name].join(', ');
    final (icon, title) = switch (p.kind) {
      'work_entry' => (Icons.work_history_outlined, l10n.assistantProposalWork),
      'task' => (Icons.assignment_outlined, l10n.assistantProposalTask),
      _ => (Icons.report_outlined, l10n.assistantProposalAlert),
    };
    final lines = <String>[
      ?p.ref('work_type')?.name,
      ?p.text('title'),
      if (plots.isNotEmpty) plots,
      ?p.text('date'),
      ?p.text('due_date'),
      if (p.data['hours'] case final num h) l10n.assistantHours(h.toDouble()),
      ?p.ref('machine')?.name,
      if (p.refs('people').isNotEmpty) p.refs('people').map((r) => r.name).join(', '),
      if (p.refs('assigned').isNotEmpty) p.refs('assigned').map((r) => r.name).join(', '),
      ?p.text('description'),
      ?p.text('note'),
      ?p.text('notes'),
    ];
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 20),
                const SizedBox(width: 8),
                Flexible(child: Text(title, style: Theme.of(context).textTheme.titleSmall)),
              ],
            ),
            const SizedBox(height: 6),
            for (final line in lines) Text(line),
            const SizedBox(height: 6),
            Text(l10n.assistantProposalHint, style: Theme.of(context).textTheme.bodySmall),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton.tonal(onPressed: onOpen, child: Text(l10n.assistantProposalOpen)),
            ),
          ],
        ),
      ),
    );
  }
}
