import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/auth_controller.dart';
import '../../core/units.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../work/gps_assignment.dart';
import '../messages.dart';
import '../widgets/readable.dart';

/// GPS parameters of the farm; admin, online (docs/SPEC.md §7, ADR-035).
class GpsSettingsScreen extends ConsumerStatefulWidget {
  const GpsSettingsScreen({super.key});

  @override
  ConsumerState<GpsSettingsScreen> createState() => _GpsSettingsScreenState();
}

enum _Field { maxAccuracy, buffer, enterPoints, enterDwell, exitAfter, interval, distance }

class _GpsSettingsScreenState extends ConsumerState<GpsSettingsScreen> {
  final _form = GlobalKey<FormState>();
  final _controllers = {for (final f in _Field.values) f: TextEditingController()};
  int? _version;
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
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  String _plain(num v) =>
      (v == v.roundToDouble() ? v.toInt().toString() : '$v').replaceAll('.', ',');

  void _show(GpsParams p) {
    final values = {
      _Field.maxAccuracy: p.maxAccuracyM,
      _Field.buffer: p.bufferM,
      _Field.enterPoints: p.enterPoints,
      _Field.enterDwell: p.enterDwell.inSeconds,
      _Field.exitAfter: p.exitAfter.inSeconds,
      _Field.interval: p.interval.inSeconds,
      _Field.distance: p.distanceM,
    };
    for (final e in values.entries) {
      _controllers[e.key]!.text = _plain(e.value);
    }
  }

  Future<void> _load() async {
    final api = ref.read(servicesProvider)?.api;
    if (api == null) return;
    try {
      final j = await api.get('/api/v1/admin/settings/gps') as Map<String, dynamic>;
      _show(GpsParams.fromJson(j['params'] as Map<String, dynamic>));
      setState(() {
        _version = j['version'] as int?;
        _loaded = true;
      });
    } on Object catch (e) {
      setState(() => _error = e);
    }
  }

  double _value(_Field f) => Units.parse(_controllers[f]!.text)!;

  Future<void> _save() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    final l10n = AppLocalizations.of(context);
    final api = ref.read(servicesProvider)?.api;
    if (api == null) return;
    final params = GpsParams(
      maxAccuracyM: _value(_Field.maxAccuracy),
      bufferM: _value(_Field.buffer),
      enterPoints: _value(_Field.enterPoints).round(),
      enterDwell: Duration(seconds: _value(_Field.enterDwell).round()),
      exitAfter: Duration(seconds: _value(_Field.exitAfter).round()),
      interval: Duration(seconds: _value(_Field.interval).round()),
      distanceM: _value(_Field.distance).round(),
    );
    setState(() => _busy = true);
    try {
      final j = await api.put(
        '/api/v1/admin/settings/gps',
        body: {'version': _version, 'params': params.toJson()},
      ) as Map<String, dynamic>;
      setState(() => _version = j['version'] as int?);
      unawaited(ref.read(servicesProvider)?.scheduler?.runNow());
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
    final labels = {
      _Field.maxAccuracy: (l10n.gpsMaxAccuracy, 1.0, 100.0),
      _Field.buffer: (l10n.gpsBuffer, 0.0, 50.0),
      _Field.enterPoints: (l10n.gpsEnterPoints, 1.0, 50.0),
      _Field.enterDwell: (l10n.gpsEnterDwell, 0.0, 600.0),
      _Field.exitAfter: (l10n.gpsExitAfter, 5.0, 1800.0),
      _Field.interval: (l10n.gpsInterval, 1.0, 60.0),
      _Field.distance: (l10n.gpsDistance, 0.0, 100.0),
    };
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.gpsSettingsTitle),
        actions: [TextButton(onPressed: _busy || !_loaded ? null : _save, child: Text(l10n.save))],
      ),
      body: _error != null
          ? Center(child: Text(errorText(l10n, _error!)))
          : !_loaded
          ? const Center(child: CircularProgressIndicator())
          : Form(
              key: _form,
              child: ListView(
                padding: Readable.padding(context, const EdgeInsets.all(16)),
                children: [
                  Text(l10n.gpsSettingsHint, style: theme.textTheme.bodySmall),
                  const SizedBox(height: 8),
                  for (final e in labels.entries)
                    TextFormField(
                      controller: _controllers[e.key],
                      decoration: InputDecoration(labelText: e.value.$1),
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      validator: (v) {
                        final value = Units.parse(v ?? '');
                        final (_, min, max) = e.value;
                        return value == null || value < min || value > max
                            ? l10n.gpsRange(_plain(min), _plain(max))
                            : null;
                      },
                    ),
                ],
              ),
            ),
    );
  }
}
