import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/auth_controller.dart';
import '../../data/database.dart';
import '../../farm/modules.dart';
import '../../l10n/gen/app_localizations.dart';
import '../messages.dart';
import '../widgets/app_page.dart';
import '../widgets/discard_guard.dart';
import '../widgets/inset_group.dart';
import 'module_switches.dart';

/// What the farm uses (ADR-093), on a page of its own (ADR-116); admin, online.
class ModulesScreen extends ConsumerStatefulWidget {
  const ModulesScreen({super.key});

  @override
  ConsumerState<ModulesScreen> createState() => _ModulesScreenState();
}

class _ModulesScreenState extends ConsumerState<ModulesScreen> {
  FarmModules? _saved;
  var _modules = FarmModules.defaults;
  var _busy = false;
  Object? _error;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    final api = ref.read(servicesProvider)?.api;
    if (api == null) return;
    try {
      final modules = await loadModules(api);
      if (mounted) setState(() => _saved = _modules = modules);
    } on Object catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  bool get _dirty {
    final saved = _saved;
    return saved != null && !mapEquals(_modules.toJson(), saved.toJson());
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    final services = ref.read(servicesProvider);
    if (services == null) return;
    setState(() => _busy = true);
    try {
      if (_dirty) {
        final modules = await saveModules(services.api, _modules);
        if (mounted) setState(() => _saved = _modules = modules);
        await services.db?.setKeyValue(AppDatabase.modulesKey, jsonEncode(modules.toJson()));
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
    final saved = _saved;
    return DiscardGuard(
      dirty: _dirty,
      child: Scaffold(
        appBar: PageBar(
          title: Text(l10n.modulesTitle),
          backTo: '/settings',
          actions: [SaveAction(label: l10n.save, onPressed: _busy || saved == null ? null : _save)],
        ),
        body: _error != null
            ? Center(child: Text(errorText(l10n, _error!)))
            : saved == null
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: EdgeInsets.only(bottom: 24 + MediaQuery.paddingOf(context).bottom),
                children: [
                  InsetGroup(
                    footer: l10n.modulesHint,
                    children: moduleSwitches(
                      l10n,
                      modules: _modules,
                      showWeingut: saved.weingut,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
                      onChanged: (m) => setState(() => _modules = m),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
