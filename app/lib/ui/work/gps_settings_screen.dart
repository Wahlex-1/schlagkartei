import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/auth_controller.dart';
import '../../core/units.dart';
import '../../export/file_saver.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../work/gps_assignment.dart';
import '../messages.dart';
import '../widgets/app_page.dart';
import '../widgets/form_parts.dart';
import '../widgets/inset_group.dart';
import '../widgets/readable.dart';

/// GPS parameters of the farm; admin, online (docs/SPEC.md §7, ADR-035). Only
/// under Settings → Advanced (ADR-116).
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
  var _study = false;
  ({int sessions, int points})? _studyData;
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

  static Map<_Field, num> _values(GpsParams p) => {
    _Field.maxAccuracy: p.maxAccuracyM,
    _Field.buffer: p.bufferM,
    _Field.enterPoints: p.enterPoints,
    _Field.enterDwell: p.enterDwell.inSeconds,
    _Field.exitAfter: p.exitAfter.inSeconds,
    _Field.interval: p.interval.inSeconds,
    _Field.distance: p.distanceM,
  };

  void _enter(GpsParams p) {
    for (final e in _values(p).entries) {
      _controllers[e.key]!.text = plainNumber(e.value);
    }
  }

  /// Fills in what the app starts with; nothing is stored before "Save". The
  /// study recording is no such value and stays as it is.
  void _enterDefaults() {
    setState(() => _enter(const GpsParams()));
    _form.currentState?.validate();
    showSnack(context, AppLocalizations.of(context).gpsDefaultsEntered);
  }

  /// How much the study kept so far (ADR-108).
  Future<void> _loadStudy() async {
    final api = ref.read(servicesProvider)?.api;
    if (api == null) return;
    try {
      final j = await api.get('/api/v1/admin/study') as Map<String, dynamic>;
      if (mounted) {
        setState(() => _studyData = (sessions: j['sessions'] as int, points: j['points'] as int));
      }
    } on Object catch (_) {
      // Only the line below the switch is missing.
    }
  }

  Future<void> _exportStudy() async {
    final l10n = AppLocalizations.of(context);
    final api = ref.read(servicesProvider)?.api;
    if (api == null) return;
    final box = context.findRenderObject() as RenderBox?;
    final origin = box == null ? null : box.localToGlobal(Offset.zero) & box.size;
    setState(() => _busy = true);
    try {
      final bytes = await api.getBytes('/api/v1/admin/study/export');
      final day = DateTime.now().toIso8601String().substring(0, 10);
      await saveFile(bytes, 'studie_gps_$day.zip', 'application/zip', origin: origin);
    } on Object catch (e) {
      if (mounted) showSnack(context, errorText(l10n, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _releaseStudy() async {
    final l10n = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        content: Text(l10n.gpsStudyReleaseConfirm),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l10n.cancel)),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.gpsStudyRelease),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final api = ref.read(servicesProvider)?.api;
    if (api == null) return;
    try {
      await api.post('/api/v1/admin/study/release');
      await _loadStudy();
    } on Object catch (e) {
      if (mounted) showSnack(context, errorText(l10n, e));
    }
  }

  Future<void> _load() async {
    final api = ref.read(servicesProvider)?.api;
    if (api == null) return;
    try {
      final j = await api.get('/api/v1/admin/settings/gps') as Map<String, dynamic>;
      final params = GpsParams.fromJson(j['params'] as Map<String, dynamic>);
      _enter(params);
      _study = params.study;
      unawaited(_loadStudy());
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
      study: _study,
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
      _Field.maxAccuracy: (l10n.gpsMaxAccuracy, l10n.gpsMaxAccuracyHint, 1.0, 100.0),
      _Field.buffer: (l10n.gpsBuffer, l10n.gpsBufferHint, 0.0, 50.0),
      _Field.enterPoints: (l10n.gpsEnterPoints, l10n.gpsEnterPointsHint, 1.0, 50.0),
      _Field.enterDwell: (l10n.gpsEnterDwell, l10n.gpsEnterDwellHint, 0.0, 600.0),
      _Field.exitAfter: (l10n.gpsExitAfter, l10n.gpsExitAfterHint, 5.0, 1800.0),
      _Field.interval: (l10n.gpsInterval, l10n.gpsIntervalHint, 1.0, 60.0),
      _Field.distance: (l10n.gpsDistance, l10n.gpsDistanceHint, 0.0, 100.0),
    };
    final defaults = _values(const GpsParams());
    return Scaffold(
      appBar: PageBar(
        title: Text(l10n.gpsSettingsTitle),
        backTo: '/admin/advanced',
        actions: [SaveAction(label: l10n.save, onPressed: _busy || !_loaded ? null : _save)],
      ),
      body: _error != null
          ? Center(child: Text(errorText(l10n, _error!)))
          : !_loaded
          ? const Center(child: CircularProgressIndicator())
          : Form(
              key: _form,
              // All fields built, so that saving checks every one (ADR-119).
              child: SingleChildScrollView(
                padding: const EdgeInsets.only(bottom: 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    StatusBanner(text: l10n.settingsAdvancedNote),
                    Padding(
                      padding: Readable.padding(context, const EdgeInsets.fromLTRB(16, 8, 16, 0)),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(l10n.gpsSettingsHint, style: theme.textTheme.bodySmall),
                          const SizedBox(height: 16),
                          for (final e in labels.entries) ...[
                            TextFormField(
                              controller: _controllers[e.key],
                              decoration: InputDecoration(
                                labelText: e.value.$1,
                                helperText:
                                    '${e.value.$2} ${l10n.gpsDefaultValue(plainNumber(defaults[e.key]))}',
                              ),
                              keyboardType: const TextInputType.numberWithOptions(decimal: true),
                              validator: (v) {
                                final value = Units.parse(v ?? '');
                                final (_, _, min, max) = e.value;
                                return value == null || value < min || value > max
                                    ? l10n.gpsRange(plainNumber(min), plainNumber(max))
                                    : null;
                              },
                            ),
                            const SizedBox(height: 14),
                          ],
                          OutlinedButton.icon(
                            icon: const Icon(Icons.settings_backup_restore),
                            label: Text(l10n.gpsDefaults),
                            onPressed: _busy ? null : _enterDefaults,
                          ),
                          const SizedBox(height: 24),
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(l10n.gpsStudy),
                            subtitle: Text(l10n.gpsStudyHint),
                            value: _study,
                            onChanged: (v) => setState(() => _study = v),
                          ),
                          if (_studyData case final data?) ...[
                            Text(
                              l10n.gpsStudyKept(data.sessions, data.points),
                              style: theme.textTheme.bodyMedium,
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                FilledButton.tonalIcon(
                                  onPressed: _busy || data.points == 0 ? null : _exportStudy,
                                  icon: const Icon(Icons.download),
                                  label: Text(l10n.gpsStudyExport),
                                ),
                                OutlinedButton(
                                  onPressed: _busy || data.points == 0 ? null : _releaseStudy,
                                  child: Text(l10n.gpsStudyRelease),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                    Padding(
                      padding: Readable.padding(
                        context,
                        const EdgeInsets.symmetric(horizontal: 16),
                      ),
                      child: SaveAtEnd(label: l10n.save, onPressed: _busy ? null : _save),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
