import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../api/api_client.dart';
import '../../api/api_exception.dart';
import '../../api/plot_admin_api.dart';
import '../../auth/auth_controller.dart';
import '../../core/time.dart';
import '../../l10n/gen/app_localizations.dart';
import '../messages.dart';
import '../widgets/app_page.dart';
import '../widgets/readable.dart';

/// A district stored on the server, from GET /api/v1/admin/cadastre/districts.
class StoredDistrict {
  StoredDistrict.fromJson(Map<String, dynamic> j)
    : number = j['number'] as String,
      name = j['name'] as String,
      county = j['county'] as String? ?? '',
      parcels = j['parcels'] as int? ?? 0,
      importedAt = DateTime.tryParse(j['imported_at'] as String? ?? '')?.toUtc();

  final String number;
  final String name;
  final String county;
  final int parcels;
  final DateTime? importedAt;
}

/// Load districts from the surveying office of RLP, or reload them after parcels were
/// split (ADR-100). Used to need `app.cli fetch-cadastre` on the server.
class CadastreScreen extends ConsumerStatefulWidget {
  const CadastreScreen({super.key});

  @override
  ConsumerState<CadastreScreen> createState() => _CadastreScreenState();
}

class _CadastreScreenState extends ConsumerState<CadastreScreen> {
  List<StoredDistrict>? _districts;
  Object? _error;
  District? _chosen;
  // Number of the district being loaded.
  String? _busy;

  ApiClient? get _api => ref.read(servicesProvider)?.api;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    final api = _api;
    if (api == null) return;
    try {
      final list = await api.get('/api/v1/admin/cadastre/districts') as List<dynamic>;
      if (!mounted) return;
      setState(() {
        _districts = [for (final d in list) StoredDistrict.fromJson(d as Map<String, dynamic>)];
        _error = null;
      });
    } on Object catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  Future<void> _fetch(String number) async {
    final api = _api;
    if (api == null || _busy != null) return;
    final l10n = AppLocalizations.of(context);
    setState(() => _busy = number);
    try {
      final json =
          await api.post('/api/v1/admin/cadastre/districts/$number') as Map<String, dynamic>;
      if (!mounted) return;
      showSnack(
        context,
        l10n.cadastreResult(json['name'] as String, json['parcels'] as int, json['removed'] as int),
      );
      await _load();
    } on ApiException catch (e) {
      if (!mounted) return;
      showSnack(context, switch (e.code) {
        'district_not_found' => l10n.cadastreNotFound,
        'cadastre_unreachable' => l10n.cadastreUnreachable,
        _ => errorText(l10n, e),
      });
    } on Object catch (e) {
      if (mounted) showSnack(context, errorText(l10n, e));
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final api = _api;
    final districts = _districts;
    Widget spinner() =>
        const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2));
    return Scaffold(
      appBar: PageBar(title: Text(l10n.cadastreTitle), backTo: '/settings'),
      body: ListView(
        padding: Readable.padding(context, const EdgeInsets.all(16)),
        children: [
          Text(l10n.cadastreIntro, style: theme.textTheme.bodyMedium),
          const SizedBox(height: 16),
          if (api != null)
            Wrap(
              spacing: 12,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.end,
              children: [
                SizedBox(
                  width: 300,
                  child: Autocomplete<District>(
                    displayStringForOption: (d) => d.name,
                    optionsBuilder: (value) async {
                      if (value.text.trim().length < 2) return const [];
                      try {
                        return await PlotAdminApi(api).districts(value.text.trim());
                      } on Object {
                        return const [];
                      }
                    },
                    onSelected: (d) => setState(() => _chosen = d),
                    fieldViewBuilder: (context, controller, focus, onSubmit) => TextField(
                      controller: controller,
                      focusNode: focus,
                      decoration: InputDecoration(
                        labelText: l10n.cadastreSearch,
                        helperText: _chosen == null
                            ? l10n.cadastreSearchHint
                            : '${_chosen!.number} · ${_chosen!.county}',
                      ),
                    ),
                  ),
                ),
                FilledButton.tonalIcon(
                  onPressed: _chosen == null || _busy != null
                      ? null
                      : () => _fetch(_chosen!.number),
                  icon: _busy != null && _busy == _chosen?.number
                      ? spinner()
                      : const Icon(Icons.download),
                  label: Text(l10n.cadastreLoad),
                ),
              ],
            ),
          const SizedBox(height: 16),
          if (districts == null)
            Center(
              child: _error != null
                  ? Text(errorText(l10n, _error!))
                  : const CircularProgressIndicator(),
            )
          else if (districts.isEmpty)
            Text(l10n.cadastreNone, style: theme.textTheme.bodySmall)
          else
            for (final d in districts)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('${d.name} (${d.number})'),
                subtitle: Text(
                  [
                    if (d.county.isNotEmpty) d.county,
                    l10n.cadastreStored(
                      d.parcels,
                      d.importedAt == null ? '–' : AppTime.formatDate(d.importedAt!, locale),
                    ),
                  ].join(' · '),
                ),
                trailing: _busy == d.number
                    ? spinner()
                    : IconButton(
                        tooltip: l10n.cadastreReload,
                        icon: const Icon(Icons.refresh),
                        onPressed: _busy == null ? () => _fetch(d.number) : null,
                      ),
              ),
        ],
      ),
    );
  }
}
