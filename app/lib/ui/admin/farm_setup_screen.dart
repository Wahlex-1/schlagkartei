import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/auth_controller.dart';
import '../../farm/farm_type.dart';
import '../../l10n/gen/app_localizations.dart';
import '../messages.dart';
import '../widgets/readable.dart';

/// The three choices, also offered under More → Farm.
enum FarmTypeChoice {
  vineyardOnly(hasVineyard: true, hasArable: false),
  arableOnly(hasVineyard: false, hasArable: true),
  both(hasVineyard: true, hasArable: true);

  const FarmTypeChoice({required this.hasVineyard, required this.hasArable});

  final bool hasVineyard;
  final bool hasArable;

  static FarmTypeChoice of(FarmType t) => t.both ? both : (t.vineyard ? vineyardOnly : arableOnly);

  String label(AppLocalizations l10n) => switch (this) {
    vineyardOnly => l10n.farmTypeVineyard,
    arableOnly => l10n.farmTypeArable,
    both => l10n.farmTypeBoth,
  };

  String hint(AppLocalizations l10n) => switch (this) {
    vineyardOnly => l10n.farmTypeVineyardHint,
    arableOnly => l10n.farmTypeArableHint,
    both => l10n.farmTypeBothHint,
  };

  IconData get icon => switch (this) {
    vineyardOnly => Icons.wine_bar_outlined,
    arableOnly => Icons.grass_outlined,
    both => Icons.landscape_outlined,
  };
}

/// First sign-in of the farm manager on a new installation: what the farm uses
/// the Schlagkartei for, and its details (ADR-061).
class FarmSetupScreen extends ConsumerStatefulWidget {
  const FarmSetupScreen({super.key});

  @override
  ConsumerState<FarmSetupScreen> createState() => _FarmSetupScreenState();
}

class _FarmSetupScreenState extends ConsumerState<FarmSetupScreen> {
  final _name = TextEditingController();
  final _address = TextEditingController();
  final _number = TextEditingController();
  FarmTypeChoice? _choice;
  var _busy = false;

  @override
  void dispose() {
    _name.dispose();
    _address.dispose();
    _number.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    final choice = _choice;
    final api = ref.read(servicesProvider)?.api;
    if (choice == null || api == null) return;
    final l10n = AppLocalizations.of(context);
    setState(() => _busy = true);
    try {
      final farm = await api.get('/api/v1/admin/settings/farm') as Map<String, dynamic>;
      final details = farm['details'] as Map<String, dynamic>;
      String or(TextEditingController c, String key) =>
          c.text.trim().isEmpty ? details[key] as String : c.text.trim();
      await api.put(
        '/api/v1/admin/settings/farm',
        body: {
          'version': farm['version'],
          'details': {
            'name': or(_name, 'name'),
            'address': or(_address, 'address'),
            'farm_number': or(_number, 'farm_number'),
          },
        },
      );
      final current = await loadFarmType(api);
      await saveFarmType(
        api,
        vineyard: choice.hasVineyard,
        arable: choice.hasArable,
        version: current.version,
      );
      ref.invalidate(farmTypeProvider);
    } on Object catch (e) {
      if (mounted) showSnack(context, errorText(l10n, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: Readable.padding(context, const EdgeInsets.fromLTRB(20, 32, 20, 32)),
          children: [
            Text(l10n.farmSetupTitle, style: theme.textTheme.headlineSmall),
            const SizedBox(height: 8),
            Text(l10n.farmSetupHint, style: theme.textTheme.bodyMedium),
            const SizedBox(height: 20),
            for (final c in FarmTypeChoice.values)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Card(
                  margin: EdgeInsets.zero,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(
                      color: _choice == c ? theme.colorScheme.primary : theme.dividerColor,
                      width: _choice == c ? 2 : 1,
                    ),
                  ),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    leading: Icon(c.icon, size: 32),
                    title: Text(c.label(l10n), style: theme.textTheme.titleMedium),
                    subtitle: Text(c.hint(l10n)),
                    trailing: _choice == c
                        ? Icon(Icons.check_circle, color: theme.colorScheme.primary)
                        : null,
                    onTap: _busy ? null : () => setState(() => _choice = c),
                  ),
                ),
              ),
            const SizedBox(height: 16),
            Text(l10n.farmSetupDetails, style: theme.textTheme.titleMedium),
            Text(l10n.farmHint, style: theme.textTheme.bodySmall),
            TextField(
              controller: _name,
              maxLength: 200,
              decoration: InputDecoration(labelText: l10n.farmName),
            ),
            TextField(
              controller: _address,
              maxLength: 500,
              minLines: 2,
              maxLines: 4,
              decoration: InputDecoration(labelText: l10n.farmAddress),
            ),
            TextField(
              controller: _number,
              maxLength: 50,
              decoration: InputDecoration(labelText: l10n.farmNumber),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _busy || _choice == null ? null : _start,
              child: Text(l10n.farmSetupStart),
            ),
          ],
        ),
      ),
    );
  }
}
