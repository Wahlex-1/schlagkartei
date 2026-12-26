import 'package:flutter/material.dart';

import '../../l10n/gen/app_localizations.dart';
import '../messages.dart';
import '../widgets/app_page.dart';

/// Shown by the plan and application forms until their data is there, or when
/// the plan to edit does not exist (any more).
class SprayFormLoading extends StatelessWidget {
  const SprayFormLoading({required this.title, required this.ready, this.error, super.key});

  final String title;
  final bool ready;
  final Object? error;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final error = this.error;
    return Scaffold(
      appBar: PageBar(title: Text(title)),
      body: Center(
        child: error != null
            ? Text(errorText(l10n, error))
            : ready
            ? Text(l10n.sprayPlansEmpty)
            : const CircularProgressIndicator(),
      ),
    );
  }
}
