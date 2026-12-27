import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/auth_controller.dart';
import '../../core/languages.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../work/work_master.dart';
import '../messages.dart';
import '../widgets/app_page.dart';
import '../widgets/form_parts.dart';
import '../widgets/inset_group.dart';
import '../widgets/sheet.dart';
import 'work_texts.dart';

/// All work types, also deactivated ones; admin, online (rule 4, ADR-030).
final adminWorkTypesProvider = FutureProvider.autoDispose<List<WorkTypeInfo>>((ref) async {
  final api = ref.watch(servicesProvider)?.workAdmin;
  return api == null ? const [] : api.workTypes();
});

class WorkTypesScreen extends ConsumerWidget {
  const WorkTypesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final language = Localizations.localeOf(context).languageCode;
    final types = ref.watch(adminWorkTypesProvider);

    return AppPage(
      title: l10n.workTypesTitle,
      backTo: '/settings',
      actions: [AddAction(tooltip: l10n.workTypeAdd, onPressed: () => _edit(context, ref, null))],
      body: switch (types) {
        AsyncError(:final error) => Center(child: Text(errorText(l10n, error))),
        AsyncData(:final value) => ListView(
          padding: EdgeInsets.only(bottom: 24 + MediaQuery.paddingOf(context).bottom),
          children: [
            // By group as in the pickers (ADR-097), own types last.
            for (final group in [...WorkGroup.values, null])
              if (value.any((t) => t.group == group))
                InsetGroup(
                  header: workGroupText(l10n, group),
                  children: [
                    for (final t
                        in value.where((t) => t.group == group).toList()
                          ..sort((a, b) => a.nameIn(language).compareTo(b.nameIn(language))))
                      ListTile(
                        enabled: t.active,
                        title: Text(t.nameIn(language)),
                        subtitle: Text(
                          [
                            workBranchText(l10n, t.branch),
                            if (!t.countsArea) l10n.workTypeNoArea,
                            if (!t.active) l10n.workInactive,
                          ].join(' · '),
                        ),
                        onTap: () => _edit(context, ref, t),
                      ),
                  ],
                ),
          ],
        ),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }

  Future<void> _edit(BuildContext context, WidgetRef ref, WorkTypeInfo? type) async {
    final l10n = AppLocalizations.of(context);
    final body = await showAppSheet<Map<String, Object?>>(
      context,
      builder: (_) => _WorkTypeDialog(type: type),
    );
    final services = ref.read(servicesProvider);
    if (body == null || services == null) return;
    try {
      if (type == null) {
        await services.workAdmin.createWorkType(body);
      } else {
        await services.workAdmin.updateWorkType(type.id, type.version, body);
      }
      ref.invalidate(adminWorkTypesProvider);
      unawaited(services.scheduler?.runNow());
      if (context.mounted) showSnack(context, l10n.saved);
    } on Object catch (e) {
      if (context.mounted) showSnack(context, errorText(l10n, e));
    }
  }
}

class _WorkTypeDialog extends StatefulWidget {
  const _WorkTypeDialog({this.type});

  final WorkTypeInfo? type;

  @override
  State<_WorkTypeDialog> createState() => _WorkTypeDialogState();
}

class _WorkTypeDialogState extends State<_WorkTypeDialog> {
  final _form = GlobalKey<FormState>();
  late final _de = TextEditingController(text: widget.type?.names['de']);
  late final _names = {
    for (final l in translatedLanguages) l: TextEditingController(text: widget.type?.names[l]),
  };
  late var _category = widget.type?.category ?? WorkCategory.manual;
  late var _countsArea = widget.type?.countsArea ?? true;
  late var _group = widget.type?.group;
  late var _branch = widget.type?.branch;
  late var _active = widget.type?.active ?? true;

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
    return SheetForm(
      title: Text(widget.type == null ? l10n.workTypeAdd : l10n.workTypeEdit),
      content: SizedBox(
        width: 400,
        child: Form(
          key: _form,
          autovalidateMode: AutovalidateMode.onUserInteractionIfError,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: spaced([
                TextFormField(
                  controller: _de,
                  autofocus: widget.type == null,
                  decoration: InputDecoration(labelText: l10n.workTypeNameDe),
                  maxLength: 100,
                  buildCounter: counterNearLimit,
                  validator: (v) => (v ?? '').trim().isEmpty ? l10n.workNameRequired : null,
                ),
                DropdownButtonFormField<WorkCategory>(
                  initialValue: _category,
                  decoration: InputDecoration(labelText: l10n.workTypeCategory),
                  items: [
                    for (final c in WorkCategory.values)
                      DropdownMenuItem(value: c, child: Text(workCategoryText(l10n, c))),
                  ],
                  onChanged: (v) => setState(() => _category = v ?? _category),
                ),
                DropdownButtonFormField<WorkGroup?>(
                  initialValue: _group,
                  decoration: InputDecoration(labelText: l10n.workTypeGroup),
                  items: [
                    for (final g in [...WorkGroup.values, null])
                      DropdownMenuItem(value: g, child: Text(workGroupText(l10n, g))),
                  ],
                  onChanged: (v) => setState(() => _group = v),
                ),
                DropdownButtonFormField<WorkBranch?>(
                  initialValue: _branch,
                  decoration: InputDecoration(labelText: l10n.workTypeBranch),
                  items: [
                    for (final b in [null, ...WorkBranch.values])
                      DropdownMenuItem(value: b, child: Text(workBranchText(l10n, b))),
                  ],
                  onChanged: (v) => setState(() => _branch = v),
                ),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  title: Text(l10n.workTypeCountsArea),
                  subtitle: Text(l10n.workTypeCountsAreaHint),
                  value: _countsArea,
                  onChanged: (v) => setState(() => _countsArea = v),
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
                if (widget.type != null)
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
              'category': _category.name,
              'counts_area': _countsArea,
              'work_group': _group?.name,
              'branch': _branch?.name,
              if (widget.type != null) 'active': _active,
            });
          },
          child: Text(l10n.save),
        ),
      ],
    );
  }
}
