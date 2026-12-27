import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/auth_controller.dart';
import '../../farm/farm_type.dart';
import '../../farm/modules.dart';
import '../../l10n/gen/app_localizations.dart';
import '../messages.dart';
import '../widgets/app_page.dart';
import '../widgets/form_parts.dart';
import 'farm_details_form.dart';
import 'module_switches.dart';

/// The three choices, also offered under Settings → Farm details.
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
  final _details = FarmDetailsForm();
  FarmTypeChoice? _choice;
  // What the farm wants to use (ADR-093); the defaults of a new installation.
  var _modules = FarmModules.defaults;
  var _busy = false;
  var _submitted = false;
  final _choiceField = GlobalKey();

  @override
  void initState() {
    super.initState();
    unawaited(_loadModules());
  }

  /// Modules switched on by the install script (cloud-init) are preselected.
  Future<void> _loadModules() async {
    final api = ref.read(servicesProvider)?.api;
    if (api == null) return;
    final stored = await loadModules(api);
    if (mounted && stored.version != null) setState(() => _modules = stored);
  }

  @override
  void dispose() {
    _details.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    final choice = _choice;
    final api = ref.read(servicesProvider)?.api;
    setState(() => _submitted = true);
    if (showFirstError(context, {_choiceField: choice == null}) || choice == null || api == null) {
      return;
    }
    final l10n = AppLocalizations.of(context);
    setState(() => _busy = true);
    try {
      final farm = await api.get('/api/v1/admin/settings/farm') as Map<String, dynamic>;
      await api.put(
        '/api/v1/admin/settings/farm',
        body: {
          'version': farm['version'],
          'details': _details.toJson(keep: farm['details'] as Map<String, dynamic>),
        },
      );
      final stored = await loadModules(api);
      await saveModules(
        api,
        FarmModules.fromJson({..._modules.toJson(), 'version': ?stored.version}),
      );
      ref.invalidate(farmModulesProvider);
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
        child: FormBody(
          children: [
            Text(l10n.farmSetupTitle, style: theme.textTheme.headlineSmall),
            const SizedBox(height: 8),
            Text(l10n.farmSetupHint, key: _choiceField, style: theme.textTheme.bodyMedium),
            const SizedBox(height: 20),
            if (_submitted && _choice == null)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: FieldNote(l10n.farmSetupTypeMissing, error: true),
              ),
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
            const SizedBox(height: 12),
            ...spaced(_details.fields(l10n)),
            const SizedBox(height: 24),
            Text(l10n.farmSetupModules, style: theme.textTheme.titleMedium),
            Text(l10n.modulesHint, style: theme.textTheme.bodySmall),
            ModuleSwitches(modules: _modules, onChanged: (m) => setState(() => _modules = m)),
            const SizedBox(height: 16),
            FilledButton(onPressed: _busy ? null : _start, child: Text(l10n.farmSetupStart)),
          ],
        ),
      ),
    );
  }
}
