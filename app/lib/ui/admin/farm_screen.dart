import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../auth/auth_controller.dart';
import '../../data/database.dart';
import '../../farm/farm_type.dart';
import '../../farm/modules.dart';
import '../../l10n/gen/app_localizations.dart';
import '../messages.dart';
import '../overview/setup_checklist.dart';
import '../widgets/readable.dart';
import 'farm_details_form.dart';
import 'farm_setup_screen.dart';
import 'module_switches.dart';

/// Name and address for the plant protection record; admin, online
/// (ADR-041).
class FarmScreen extends ConsumerStatefulWidget {
  const FarmScreen({super.key});

  @override
  ConsumerState<FarmScreen> createState() => _FarmScreenState();
}

class _FarmScreenState extends ConsumerState<FarmScreen> {
  final _details = FarmDetailsForm();
  int? _version;
  var _type = FarmTypeChoice.both;
  FarmType _savedType = FarmType.all;
  FarmModules _savedModules = FarmModules.defaults;
  var _modules = FarmModules.defaults;
  var _loaded = false;
  var _busy = false;
  Object? _error;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  @override
  void dispose() {
    _details.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final api = ref.read(servicesProvider)?.api;
    if (api == null) return;
    try {
      final j = await api.get('/api/v1/admin/settings/farm') as Map<String, dynamic>;
      _details.fill(j['details'] as Map<String, dynamic>);
      final type = await loadFarmType(api);
      final modules = await loadModules(api);
      setState(() {
        _savedModules = modules;
        _modules = modules;
        _savedType = type;
        _type = FarmTypeChoice.of(type);
        _version = j['version'] as int?;
        _loaded = true;
      });
    } on Object catch (e) {
      setState(() => _error = e);
    }
  }

  /// Shows the setup checklist on the overview again (ADR-092).
  Future<void> _showChecklist() async {
    final api = ref.read(servicesProvider)?.api;
    if (api == null) return;
    try {
      await api.put(checklistPath, body: {'hidden': false});
      ref.invalidate(setupChecklistProvider);
      if (mounted) context.go('/overview');
    } on Object catch (e) {
      if (mounted) showSnack(context, errorText(AppLocalizations.of(context), e));
    }
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    final api = ref.read(servicesProvider)?.api;
    if (api == null) return;
    setState(() => _busy = true);
    try {
      final j = await api.put(
        '/api/v1/admin/settings/farm',
        body: {'version': _version, 'details': _details.toJson()},
      ) as Map<String, dynamic>;
      setState(() => _version = j['version'] as int?);
      if (_type != FarmTypeChoice.of(_savedType) || !_savedType.chosen) {
        final type = await saveFarmType(
          api,
          vineyard: _type.hasVineyard,
          arable: _type.hasArable,
          version: _savedType.version,
        );
        setState(() => _savedType = type);
        ref.invalidate(farmTypeProvider);
      }
      if (!mapEquals(_modules.toJson(), _savedModules.toJson())) {
        final modules = await saveModules(api, _modules);
        setState(() {
          _savedModules = modules;
          _modules = modules;
        });
        await ref
            .read(servicesProvider)
            ?.db
            ?.setKeyValue(AppDatabase.modulesKey, jsonEncode(modules.toJson()));
        ref.invalidate(farmModulesProvider);
      }
      if (mounted) showSnack(context, l10n.saved);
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
      appBar: AppBar(
        title: Text(l10n.farmTitle),
        actions: [TextButton(onPressed: _busy || !_loaded ? null : _save, child: Text(l10n.save))],
      ),
      body: _error != null
          ? Center(child: Text(errorText(l10n, _error!)))
          : !_loaded
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: Readable.padding(context, const EdgeInsets.all(16)),
              children: [
                Text(l10n.farmTypeLabel, style: theme.textTheme.titleSmall),
                const SizedBox(height: 8),
                SegmentedButton<FarmTypeChoice>(
                  segments: [
                    for (final c in FarmTypeChoice.values)
                      ButtonSegment(value: c, label: Text(c.label(l10n)), icon: Icon(c.icon)),
                  ],
                  selected: {_type},
                  onSelectionChanged: (s) => setState(() => _type = s.single),
                ),
                const SizedBox(height: 4),
                Text(l10n.farmTypeChangeHint, style: theme.textTheme.bodySmall),
                const SizedBox(height: 16),
                Text(l10n.modulesTitle, style: theme.textTheme.titleSmall),
                const SizedBox(height: 4),
                Text(l10n.modulesHint, style: theme.textTheme.bodySmall),
                ModuleSwitches(
                  modules: _modules,
                  showWeingut: _savedModules.weingut,
                  onChanged: (m) => setState(() => _modules = m),
                ),
                const Divider(height: 24),
                if (_savedModules.assistant)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.auto_awesome_outlined),
                    title: Text(l10n.assistantTitle),
                    subtitle: Text(l10n.assistantSettingsHint),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.push('/admin/farm/assistant'),
                  ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.agriculture_outlined),
                  title: Text(l10n.guidanceTitle),
                  subtitle: Text(l10n.guidanceHint),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push('/admin/farm/guidance'),
                ),
                // Load or reload districts from the surveying office (ADR-100).
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.grid_on_outlined),
                  title: Text(l10n.cadastreTitle),
                  subtitle: Text(l10n.cadastreHint),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push('/admin/farm/cadastre'),
                ),
                if (kIsWeb) ...[
                  // Backup, automatic updates and the backup password (ADR-092).
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.dns_outlined),
                    title: Text(l10n.serverTitle),
                    subtitle: Text(l10n.serverHint),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.push('/admin/farm/server'),
                  ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.checklist),
                    title: Text(l10n.setupChecklistShow),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: _showChecklist,
                  ),
                ],
                const SizedBox(height: 24),
                Text(l10n.farmHint, style: theme.textTheme.bodySmall),
                const SizedBox(height: 8),
                ..._details.fields(l10n),
              ],
            ),
    );
  }
}
