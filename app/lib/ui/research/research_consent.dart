import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../api/api_exception.dart';
import '../../auth/auth_controller.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../research/research.dart';
import '../messages.dart';
import '../widgets/sheet.dart';

String researchErrorText(AppLocalizations l10n, Object error) => switch (error) {
  ApiException(code: 'research_unavailable') => l10n.researchUnavailable,
  ApiException(code: 'consent_outdated') => l10n.researchConsentOutdated,
  ApiException(code: 'research_delete_pending') => l10n.researchDeleteStillPending,
  _ => errorText(l10n, error),
};

/// What the farm agrees to: data, protection, timing, who (ADR-058).
class ResearchConsentText extends StatelessWidget {
  const ResearchConsentText({required this.researcher, super.key});

  final Researcher researcher;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final who = [
      researcher.name,
      if (researcher.institution.isNotEmpty) researcher.institution,
    ].join(', ');
    Widget heading(String text) => Padding(
      padding: const EdgeInsets.only(top: 14, bottom: 4),
      child: Text(text, style: theme.textTheme.titleSmall),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        // The comparison first; keeping the data for research comes second (ADR-094).
        Text(l10n.researchPromptIntro(who)),
        const SizedBox(height: 8),
        Text(l10n.researchBenefit),
        heading(l10n.researchAlsoTitle),
        Text(l10n.researchAlso(who)),
        if (researcher.purpose.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(l10n.researchPurpose(researcher.purpose)),
        ],
        heading(l10n.researchWhatTitle),
        Text(l10n.researchWhat),
        heading(l10n.researchNotTitle),
        Text(l10n.researchNot),
        heading(l10n.researchSecurityTitle),
        Text(l10n.researchSecurity(who)),
        heading(l10n.researchWhenTitle),
        Text(l10n.researchWhen),
        if (researcher.contact.isNotEmpty) ...[
          const SizedBox(height: 14),
          SelectableText(l10n.researchContact(researcher.contact)),
        ],
      ],
    );
  }
}

/// Asks once; true for joining, false for declining, null if closed without answer.
Future<bool?> askToJoin(BuildContext context, Researcher researcher) {
  final l10n = AppLocalizations.of(context);
  return showDialog<bool>(
    context: context,
    builder: (context) => AppAlert(
      title: Text(l10n.researchPromptTitle),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: SingleChildScrollView(child: ResearchConsentText(researcher: researcher)),
      ),
      // Two equal answers; neither is preselected.
      actions: [
        OutlinedButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(l10n.researchDecline),
        ),
        OutlinedButton(
          onPressed: () => Navigator.pop(context, true),
          child: Text(l10n.researchJoin),
        ),
      ],
    ),
  );
}

/// Shows the question once after the farm manager signs in to the web app, as
/// long as nobody has decided (ADR-058).
class ResearchPrompt extends ConsumerStatefulWidget {
  const ResearchPrompt({required this.child, super.key});

  final Widget child;

  /// Only once per page load, also when the question is closed without answer.
  @visibleForTesting
  static bool asked = false;

  @override
  ConsumerState<ResearchPrompt> createState() => _ResearchPromptState();
}

class _ResearchPromptState extends ConsumerState<ResearchPrompt> {
  @override
  void initState() {
    super.initState();
    if (kIsWeb && !ResearchPrompt.asked) {
      ResearchPrompt.asked = true;
      unawaited(_check());
    }
  }

  Future<void> _check() async {
    final api = ref.read(servicesProvider)?.api;
    if (api == null) return;
    final research = ResearchApi(api);
    final ResearchState state;
    try {
      state = await research.load();
    } on Object {
      return; // Offline or no inbox: asked again with the next sign-in.
    }
    if (!mounted || !state.shouldAsk) return;
    final join = await askToJoin(context, state.researcher!);
    if (join == null || !mounted) return;
    try {
      await research.decide(join: join, consentVersion: state.consentVersion);
    } on Object catch (e) {
      // The question comes again with the next sign-in.
      if (mounted) showSnack(context, researchErrorText(AppLocalizations.of(context), e));
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
