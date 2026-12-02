import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/app_update.dart';
import '../../l10n/gen/app_localizations.dart';
import '../widgets/inset_group.dart';

/// A newer Android app on the website (ADR-074); nothing while there is none.
class UpdateNotice extends ConsumerWidget {
  const UpdateNotice({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final update = ref.watch(appUpdateProvider).value;
    if (update == null || ref.watch(dismissedUpdateProvider) == update.build) {
      return const SizedBox.shrink();
    }
    final l10n = AppLocalizations.of(context);
    return InsetGroup(
      children: [
        ListTile(
          leading: Icon(Icons.system_update, color: Theme.of(context).colorScheme.primary),
          title: Text(l10n.updateAvailable),
          subtitle: Text(l10n.updateAvailableText('${update.version} (${update.build})')),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: Wrap(
            spacing: 8,
            children: [
              FilledButton.icon(
                icon: const Icon(Icons.download),
                label: Text(l10n.updateDownload),
                onPressed: () => launchUrl(update.page, mode: LaunchMode.externalApplication),
              ),
              TextButton(
                onPressed: () => ref.read(dismissedUpdateProvider.notifier).dismiss(update.build),
                child: Text(l10n.updateLater),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
