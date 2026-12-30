import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/auth_controller.dart';
import '../../l10n/gen/app_localizations.dart';

/// Whether the open farm is a public demo that strangers share (ADR-130).
final publicDemoProvider = FutureProvider<bool>((ref) async {
  final services = ref.watch(servicesProvider);
  if (services == null) return false;
  try {
    final json = await services.api.getAnonymous('/api/v1/health');
    return json is Map<String, dynamic> && json['demo'] == true;
  } on Object {
    // Offline, or a server that does not say: no notice.
    return false;
  }
});

/// Puts a line above every page of a public demo: enter nothing real here.
class DemoFrame extends ConsumerWidget {
  const DemoFrame({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final demo = ref.watch(publicDemoProvider).value ?? false;
    final scheme = Theme.of(context).colorScheme;
    // Always the same tree, so the page keeps its state when the answer arrives.
    return Column(
      children: [
        if (demo)
          Material(
            key: const ValueKey('demo-notice'),
            color: scheme.tertiaryContainer,
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                child: SizedBox(
                  width: double.infinity,
                  child: Text(
                    AppLocalizations.of(context).demoNotice,
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 13, color: scheme.onTertiaryContainer),
                  ),
                ),
              ),
            ),
          ),
        Expanded(
          key: const ValueKey('demo-page'),
          child: MediaQuery.removePadding(context: context, removeTop: demo, child: child),
        ),
      ],
    );
  }
}
