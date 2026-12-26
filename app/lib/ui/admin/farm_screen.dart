import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/auth_controller.dart';
import '../../farm/farm_type.dart';
import '../../l10n/gen/app_localizations.dart';
import '../messages.dart';
import '../widgets/app_page.dart';
import '../widgets/readable.dart';
import 'farm_details_form.dart';
import 'farm_setup_screen.dart';

/// Name and address for the plant protection record, and what the farm uses
/// the Schlagkartei for; admin, online (ADR-041, ADR-116).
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
      setState(() {
        _savedType = type;
        _type = FarmTypeChoice.of(type);
        _version = j['version'] as int?;
        _loaded = true;
      });
    } on Object catch (e) {
      setState(() => _error = e);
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
      appBar: PageBar(
        title: Text(l10n.settingsFarm),
        backTo: '/settings',
        actions: [SaveAction(label: l10n.save, onPressed: _busy || !_loaded ? null : _save)],
      ),
      body: _error != null
          ? Center(child: Text(errorText(l10n, _error!)))
          : !_loaded
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: Readable.padding(context, const EdgeInsets.all(16)),
              children: [
                ...spaced(_details.fields(l10n)),
                const SizedBox(height: 8),
                Text(l10n.farmHint, style: theme.textTheme.bodySmall),
                const SizedBox(height: 28),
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
                const SizedBox(height: 8),
                Text(l10n.farmTypeChangeHint, style: theme.textTheme.bodySmall),
              ],
            ),
    );
  }
}
