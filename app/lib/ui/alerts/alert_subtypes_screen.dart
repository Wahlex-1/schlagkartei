import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../alerts/alert.dart';
import '../../auth/auth_controller.dart';
import '../../core/languages.dart';
import '../../l10n/gen/app_localizations.dart';
import '../messages.dart';
import '../widgets/app_page.dart';
import '../widgets/form_parts.dart';
import '../widgets/inset_group.dart';
import '../widgets/readable.dart';
import '../widgets/sheet.dart';
import 'alert_texts.dart';

const _path = '/api/v1/admin/alert-subtypes';

/// All subtypes, also deactivated ones; admin, online (rule 4, ADR-038).
final adminAlertSubtypesProvider = FutureProvider.autoDispose<List<AlertSubtypeInfo>>((ref) async {
  final api = ref.watch(servicesProvider)?.api;
  if (api == null) return const [];
  return [
    for (final j in await api.get(_path) as List<dynamic>)
      AlertSubtypeInfo.fromJson(j as Map<String, dynamic>),
  ];
});

/// The choices per category when recording an alert.
class AlertSubtypesScreen extends ConsumerWidget {
  const AlertSubtypesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final language = Localizations.localeOf(context).languageCode;
    final subtypes = ref.watch(adminAlertSubtypesProvider);

    return AppPage(
      title: l10n.alertSubtypesTitle,
      backTo: '/settings',
      actions: [
        AddAction(
          tooltip: l10n.alertSubtypeAdd,
          onPressed: () => _edit(context, ref, null, AlertCategory.disease),
        ),
      ],
      body: switch (subtypes) {
        AsyncError(:final error) => Center(child: Text(errorText(l10n, error))),
        AsyncData(:final value) => ListView(
          padding: EdgeInsets.only(bottom: 24 + MediaQuery.paddingOf(context).bottom),
          children: [
            Padding(
              padding: Readable.padding(context, const EdgeInsets.fromLTRB(32, 8, 32, 0)),
              child: Text(l10n.alertSubtypesHint, style: Theme.of(context).textTheme.bodySmall),
            ),
            for (final category in AlertCategory.values)
              if (category != AlertCategory.other)
                InsetGroup(
                  header: categoryLabel(l10n, category),
                  children: [
                    for (final s in value.where((s) => s.category == category))
                      ListTile(
                        enabled: s.active,
                        title: Text(s.nameIn(language)),
                        subtitle: Text(
                          [
                            if (language != 'en' && s.names['en'] != null) s.names['en']!,
                            if (!s.active) l10n.workInactive,
                          ].join(' · '),
                        ),
                        onTap: () => _edit(context, ref, s, category),
                      ),
                  ],
                ),
          ],
        ),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }

  Future<void> _edit(
    BuildContext context,
    WidgetRef ref,
    AlertSubtypeInfo? subtype,
    AlertCategory category,
  ) async {
    final l10n = AppLocalizations.of(context);
    final existing = ref.read(adminAlertSubtypesProvider).value ?? const <AlertSubtypeInfo>[];
    final body = await showAppSheet<Map<String, Object?>>(
      context,
      builder: (_) => _SubtypeDialog(subtype: subtype, category: category),
    );
    final services = ref.read(servicesProvider);
    if (body == null || services == null) return;
    try {
      if (subtype == null) {
        // New ones at the end of their category.
        final last = existing.where((s) => s.category.name == body['category']);
        await services.api.post(
          _path,
          body: {
            ...body,
            'sort_order': last.isEmpty
                ? 0
                : last.map((s) => s.sortOrder).reduce((a, b) => a > b ? a : b) + 1,
          },
        );
      } else {
        await services.api.patch(
          '$_path/${subtype.id}',
          body: {'version': subtype.version, ...body},
        );
      }
      ref.invalidate(adminAlertSubtypesProvider);
      unawaited(services.scheduler?.runNow());
      unawaited(services.alerts.refresh());
      if (context.mounted) showSnack(context, l10n.saved);
    } on Object catch (e) {
      if (context.mounted) showSnack(context, errorText(l10n, e));
    }
  }
}

class _SubtypeDialog extends StatefulWidget {
  const _SubtypeDialog({required this.category, this.subtype});

  final AlertSubtypeInfo? subtype;
  final AlertCategory category;

  @override
  State<_SubtypeDialog> createState() => _SubtypeDialogState();
}

class _SubtypeDialogState extends State<_SubtypeDialog> {
  final _form = GlobalKey<FormState>();
  late final _de = TextEditingController(text: widget.subtype?.names['de']);
  late final _names = {
    for (final l in translatedLanguages) l: TextEditingController(text: widget.subtype?.names[l]),
  };
  late var _category = widget.category;
  late var _active = widget.subtype?.active ?? true;

  @override
  void dispose() {
    _de.dispose();
    for (final c in _names.values) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isNew = widget.subtype == null;
    return SheetForm(
      title: Text(isNew ? l10n.alertSubtypeAdd : l10n.alertSubtypeEdit),
      content: SizedBox(
        width: 400,
        child: Form(
          key: _form,
          autovalidateMode: AutovalidateMode.onUserInteractionIfError,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: spaced([
                if (isNew)
                  DropdownButtonFormField<AlertCategory>(
                    initialValue: _category,
                    decoration: InputDecoration(labelText: l10n.alertCategory),
                    items: [
                      for (final c in AlertCategory.values)
                        if (c != AlertCategory.other)
                          DropdownMenuItem(value: c, child: Text(categoryLabel(l10n, c))),
                    ],
                    onChanged: (v) => setState(() => _category = v ?? _category),
                  ),
                TextFormField(
                  controller: _de,
                  autofocus: isNew,
                  decoration: InputDecoration(labelText: l10n.workTypeNameDe),
                  maxLength: 100,
                  buildCounter: counterNearLimit,
                  validator: (v) => (v ?? '').trim().isEmpty ? l10n.workNameRequired : null,
                ),
                MoreFields(
                  title: l10n.formTranslations,
                  contents: l10n.formTranslationsHint,
                  hasValue: _names.values.any((c) => c.text.isNotEmpty),
                  children: [
                    for (final l in translatedLanguages)
                      TextFormField(
                        controller: _names[l],
                        decoration: InputDecoration(
                          labelText: l10n.nameInLanguage(uiLanguages[l]!),
                        ),
                        maxLength: 100,
                        buildCounter: counterNearLimit,
                      ),
                  ],
                ),
                if (!isNew)
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    title: Text(l10n.workActive),
                    value: _active,
                    onChanged: (v) => setState(() => _active = v),
                  ),
              ]),
            ),
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l10n.cancel)),
        FilledButton(
          onPressed: () {
            if (!checkForm(context, _form)) return;
            Navigator.pop(context, {
              'name_l10n': {
                'de': _de.text.trim(),
                for (final MapEntry(key: l, value: c) in _names.entries) l: c.text.trim(),
              },
              if (isNew) 'category': _category.name else 'active': _active,
            });
          },
          child: Text(l10n.save),
        ),
      ],
    );
  }
}
