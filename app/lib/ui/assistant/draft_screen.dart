import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../assistant/assistant.dart';
import '../../assistant/prefill.dart';
import '../../l10n/gen/app_localizations.dart';
import '../widgets/app_page.dart';
import '../widgets/readable.dart';

/// A link from Claude or ChatGPT (ADR-098): the suggestion rides in the link itself
/// and opens the normal form, filled in. Nothing is saved before the person does.
class AssistantDraftScreen extends ConsumerStatefulWidget {
  const AssistantDraftScreen({required this.data, super.key});

  /// Base64url JSON {"kind": …, "data": …}, as the server built it.
  final String? data;

  @override
  ConsumerState<AssistantDraftScreen> createState() => _AssistantDraftScreenState();
}

/// The suggestion in a link, or null if the link is damaged.
Proposal? decodeDraft(String? data) {
  if (data == null || data.isEmpty) return null;
  try {
    final padded = data + '=' * ((4 - data.length % 4) % 4);
    final json = jsonDecode(utf8.decode(base64Url.decode(padded)));
    if (json case {'kind': final String kind, 'data': final Map<String, dynamic> body}) {
      if (!const {'work_entry', 'task', 'alert'}.contains(kind)) return null;
      return Proposal(kind, body);
    }
  } on FormatException {
    return null;
  }
  return null;
}

/// "Person 3" back to names: notes and lists of people, as the app knows them.
Proposal revealDraft(Proposal p, List<PersonRef> people) {
  final byRef = {for (final r in people) r.ref: r.name};
  final refs = byRef.keys.toList()..sort((a, b) => b.length.compareTo(a.length));
  String reveal(String text) {
    var out = text;
    for (final ref in refs) {
      out = out.replaceAll(RegExp('\\b${RegExp.escape(ref)}\\b'), byRef[ref]!);
    }
    return out;
  }

  Object? walk(Object? value) => switch (value) {
    final String s => reveal(s),
    final List<Object?> l => [for (final v in l) walk(v)],
    final Map<String, dynamic> m => {for (final e in m.entries) e.key: walk(e.value)},
    _ => value,
  };
  return Proposal(p.kind, walk(p.data)! as Map<String, dynamic>);
}

class _AssistantDraftScreenState extends ConsumerState<AssistantDraftScreen> {
  var _failed = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _open());
  }

  Future<void> _open() async {
    final proposal = decodeDraft(widget.data);
    if (proposal == null) {
      setState(() => _failed = true);
      return;
    }
    var shown = proposal;
    final api = ref.read(assistantApiProvider);
    if (api != null) {
      try {
        shown = revealDraft(proposal, await api.people());
      } on Object {
        // Offline or no longer allowed: the form shows "Person N" and can be fixed.
      }
    }
    if (!mounted) return;
    final router = GoRouter.of(context);
    final (path, extra) = switch (shown.kind) {
      'work_entry' => ('/work/new', WorkPrefill.fromProposal(shown) as Object),
      'task' => ('/tasks/new', TaskPrefill.fromProposal(shown)),
      _ => ('/alerts/new', AlertPrefill.fromProposal(shown)),
    };
    router.go('/overview');
    unawaited(router.push(path, extra: extra));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: PageBar(title: Text(l10n.assistantTitle), backTo: '/overview'),
      body: Center(
        child: _failed
            ? Padding(
                padding: Readable.padding(context, const EdgeInsets.all(24)),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(l10n.connectorDraftBroken, textAlign: TextAlign.center),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: () => context.go('/overview'),
                      child: Text(l10n.connectorDraftHome),
                    ),
                  ],
                ),
              )
            : const CircularProgressIndicator(),
      ),
    );
  }
}
