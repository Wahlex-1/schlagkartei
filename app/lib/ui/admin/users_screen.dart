import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../api/admin_api.dart';
import '../../auth/auth_controller.dart';
import '../../core/languages.dart';
import '../../l10n/gen/app_localizations.dart';
import '../messages.dart';
import '../widgets/app_page.dart';
import '../widgets/inset_group.dart';
import '../widgets/sheet.dart';

/// Online-only, admin manages master data on the server (rule 4).
final adminUsersProvider = FutureProvider.autoDispose<List<AdminUser>>((ref) async {
  final services = ref.watch(servicesProvider);
  return services == null ? const [] : services.admin.users();
});

String roleLabel(AppLocalizations l10n, String role) => switch (role) {
  'admin' => l10n.roleAdmin,
  'staff' => l10n.roleStaff,
  _ => l10n.roleSeasonal,
};

class UsersScreen extends ConsumerWidget {
  const UsersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final users = ref.watch(adminUsersProvider);
    return AppPage(
      title: l10n.adminUsersTitle,
      backTo: '/settings',
      actions: [AddAction(tooltip: l10n.adminAddUser, onPressed: () => _create(context, ref))],
      body: users.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text(errorText(l10n, e))),
        data: (items) => RefreshIndicator(
          onRefresh: () => ref.refresh(adminUsersProvider.future),
          child: ListView(
            children: [
              InsetGroup(
                children: [
                  for (final u in items)
                    ListTile(
                      leading: const Icon(Icons.person_outline),
                      title: Text(u.displayName),
                      subtitle: Text(
                        [roleLabel(l10n, u.role), if (!u.active) l10n.adminInactive].join(' · '),
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => context.push('/admin/users/${u.id}'),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _create(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final result = await showAppSheet<(String, String, String)>(
      context,
      builder: (_) => const _CreateUserDialog(),
    );
    if (result == null) return;
    final (name, role, language) = result;
    try {
      final user = await ref
          .read(servicesProvider)!
          .admin
          .createUser(displayName: name, role: role, language: language);
      ref.invalidate(adminUsersProvider);
      if (context.mounted) await context.push('/admin/users/${user.id}');
    } on Object catch (e) {
      if (context.mounted) showSnack(context, errorText(l10n, e));
    }
  }
}

class _CreateUserDialog extends StatefulWidget {
  const _CreateUserDialog();

  @override
  State<_CreateUserDialog> createState() => _CreateUserDialogState();
}

class _CreateUserDialogState extends State<_CreateUserDialog> {
  final _name = TextEditingController();
  String _role = 'seasonal';
  String _language = 'de';
  var _missing = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SheetForm(
      title: Text(l10n.adminAddUser),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _name,
            autofocus: true,
            decoration: InputDecoration(
              labelText: l10n.adminDisplayName,
              errorText: _missing ? l10n.adminNameRequired : null,
            ),
            onChanged: (_) {
              if (_missing) setState(() => _missing = false);
            },
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _role,
            decoration: InputDecoration(labelText: l10n.adminRole),
            items: [
              for (final r in const ['seasonal', 'staff', 'admin'])
                DropdownMenuItem(value: r, child: Text(roleLabel(l10n, r))),
            ],
            onChanged: (v) => setState(() => _role = v ?? _role),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _language,
            decoration: InputDecoration(labelText: l10n.adminLanguage),
            // Language names are shown in their own language, not translated.
            items: [
              for (final MapEntry(key: code, value: name) in uiLanguages.entries)
                DropdownMenuItem(value: code, child: Text(name)),
            ],
            onChanged: (v) => setState(() => _language = v ?? _language),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l10n.cancel)),
        FilledButton(
          onPressed: () {
            final name = _name.text.trim();
            if (name.isEmpty) {
              setState(() => _missing = true);
            } else {
              Navigator.pop(context, (name, _role, _language));
            }
          },
          child: Text(l10n.save),
        ),
      ],
    );
  }
}
