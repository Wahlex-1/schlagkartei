import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../api/admin_api.dart';
import '../../auth/auth_controller.dart';
import '../../core/time.dart';
import '../../l10n/gen/app_localizations.dart';
import '../messages.dart';
import '../widgets/app_page.dart';
import '../widgets/inset_group.dart';
import '../widgets/sheet.dart';
import 'users_screen.dart';

final _devicesProvider = FutureProvider.autoDispose.family<List<AdminDevice>, String>((
  ref,
  userId,
) async {
  final services = ref.watch(servicesProvider);
  return services == null ? const [] : services.admin.devices(userId);
});

/// Enrollment code and devices of one person (docs/SPEC.md §6).
class UserDetailScreen extends ConsumerStatefulWidget {
  const UserDetailScreen({required this.userId, super.key});

  final String userId;

  @override
  ConsumerState<UserDetailScreen> createState() => _UserDetailScreenState();
}

class _UserDetailScreenState extends ConsumerState<UserDetailScreen> {
  EnrollmentCode? _code;
  Timer? _ticker;

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  Future<void> _createCode() async {
    final l10n = AppLocalizations.of(context);
    try {
      final code = await ref.read(servicesProvider)!.admin.createEnrollmentCode(widget.userId);
      setState(() => _code = code);
      // Redraw once the code has expired, and refresh the device list meanwhile
      // so a successful enrollment shows up.
      _ticker?.cancel();
      _ticker = Timer.periodic(const Duration(seconds: 5), (_) {
        ref.invalidate(_devicesProvider(widget.userId));
        if (_code != null && DateTime.now().isAfter(_code!.expiresAt)) {
          _ticker?.cancel();
          setState(() {});
        }
      });
    } on Object catch (e) {
      if (mounted) showSnack(context, errorText(l10n, e));
    }
  }

  Future<void> _setCanLeadCrew(AdminUser user, bool value) async {
    final l10n = AppLocalizations.of(context);
    try {
      await ref.read(servicesProvider)!.admin.setCanLeadCrew(user, value);
      ref.invalidate(adminUsersProvider);
    } on Object catch (e) {
      if (mounted) showSnack(context, errorText(l10n, e));
    }
  }

  Future<bool> _confirm(String text, String action) async =>
      await showDialog<bool>(
        context: context,
        builder: (context) => AppAlert(
          destructive: true,
          content: Text(text),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(AppLocalizations.of(context).cancel),
            ),
            FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(action)),
          ],
        ),
      ) ??
      false;

  Future<void> _setActive(AdminUser user, bool value) async {
    final l10n = AppLocalizations.of(context);
    if (!value &&
        !await _confirm(l10n.adminDeactivateConfirm(user.displayName), l10n.adminDeactivate)) {
      return;
    }
    try {
      await ref.read(servicesProvider)!.admin.setActive(user, value);
      ref
        ..invalidate(adminUsersProvider)
        ..invalidate(_devicesProvider(widget.userId));
    } on Object catch (e) {
      if (mounted) showSnack(context, errorText(l10n, e));
    }
  }

  Future<void> _delete(AdminUser user) async {
    final l10n = AppLocalizations.of(context);
    if (!await _confirm(l10n.adminDeleteConfirm(user.displayName), l10n.adminDeleteButton)) {
      return;
    }
    try {
      await ref.read(servicesProvider)!.admin.deleteUser(user.id);
      ref.invalidate(adminUsersProvider);
      if (!mounted) return;
      showSnack(context, l10n.adminDeleted);
      Navigator.pop(context);
    } on Object catch (e) {
      if (mounted) showSnack(context, errorText(l10n, e));
    }
  }

  Future<void> _revoke(AdminDevice device) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AppAlert(
        destructive: true,
        content: Text(l10n.adminRevokeConfirm(device.name)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l10n.cancel)),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.adminRevoke),
          ),
        ],
      ),
    );
    if (!(confirmed ?? false)) return;
    try {
      await ref.read(servicesProvider)!.admin.revokeDevice(device.id);
      ref.invalidate(_devicesProvider(widget.userId));
    } on Object catch (e) {
      if (mounted) showSnack(context, errorText(l10n, e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final user = ref
        .watch(adminUsersProvider)
        .value
        ?.where((u) => u.id == widget.userId)
        .firstOrNull;
    final devices = ref.watch(_devicesProvider(widget.userId));
    // Nobody locks themselves out.
    final isSelf = ref.watch(servicesProvider)?.session.user.id == widget.userId;
    final code = _code;
    final expired = code != null && DateTime.now().isAfter(code.expiresAt);

    return AppPage(
      title: user?.displayName ?? '',
      large: false,
      backTo: '/admin',
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: 8),
        children: [
          if (user != null)
            InsetGroup(
              children: [
                ListTile(title: Text(roleLabel(l10n, user.role))),
                if (!isSelf)
                  SwitchListTile.adaptive(
                    value: user.active,
                    title: Text(l10n.adminActive),
                    subtitle: Text(l10n.adminActiveHint),
                    onChanged: (v) => _setActive(user, v),
                  ),
                if (user.role == 'seasonal')
                  SwitchListTile.adaptive(
                    value: user.canLeadCrew,
                    title: Text(l10n.adminCanLeadCrew),
                    subtitle: Text(l10n.adminCanLeadCrewHint),
                    onChanged: (v) => _setCanLeadCrew(user, v),
                  ),
              ],
            ),
          InsetGroup(
            dividerIndent: 16,
            children: [
              if (code != null && !expired)
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      QrImageView(data: code.url, size: 260, backgroundColor: Colors.white),
                      const SizedBox(height: 8),
                      Text(l10n.adminCodeHint, textAlign: TextAlign.center),
                      Text(
                        l10n.adminCodeValidUntil(AppTime.formatTime(code.expiresAt, locale)),
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      // For devices without camera access, e.g. the iOS simulator.
                      SelectableText(
                        code.url,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              if (expired) ListTile(title: Text(l10n.adminCodeExpired)),
              InsetRow(
                icon: Icons.qr_code_2,
                title: l10n.adminCreateCode,
                onTap: (user?.active ?? false) ? _createCode : null,
              ),
            ],
          ),
          InsetGroup(
            header: l10n.adminDevices,
            children: [
              devices.when(
                loading: () => const LinearProgressIndicator(),
                error: (e, _) => ListTile(title: Text(errorText(l10n, e))),
                data: (items) => items.isEmpty
                    ? ListTile(title: Text(l10n.adminNoDevices))
                    : Column(
                        children: [
                          for (final (i, d) in items.indexed) ...[
                            if (i > 0) const Divider(indent: 56, height: 0.5),
                            ListTile(
                              leading: Icon(
                                d.revokedAt != null
                                    ? Icons.block
                                    : d.platform == 'web' || d.platform == 'macos'
                                    ? Icons.computer
                                    : Icons.smartphone,
                              ),
                              title: Text(d.name),
                              subtitle: Text(
                                [
                                  if (d.revokedAt != null)
                                    l10n.adminRevokedAt(
                                      AppTime.formatDateTime(d.revokedAt!, locale),
                                    )
                                  else if (d.lastSeenAt != null)
                                    l10n.adminLastSeen(
                                      AppTime.formatDateTime(d.lastSeenAt!, locale),
                                    )
                                  else
                                    l10n.adminNeverSeen,
                                  if (d.revokedAt == null && d.tokenReusedAt != null)
                                    '⚠ ${l10n.adminDeviceTokenReused(AppTime.formatDateTime(d.tokenReusedAt!, locale))}',
                                ].join('\n'),
                              ),
                              trailing: d.revokedAt == null
                                  ? TextButton(
                                      onPressed: () => _revoke(d),
                                      child: Text(l10n.adminRevoke),
                                    )
                                  : null,
                            ),
                          ],
                        ],
                      ),
              ),
            ],
          ),
          if (user != null && !isSelf)
            InsetGroup(
              children: [
                InsetRow(
                  icon: Icons.delete_outline,
                  title: l10n.adminDelete,
                  destructive: true,
                  chevron: false,
                  onTap: () => _delete(user),
                ),
              ],
            ),
          SizedBox(height: 16 + MediaQuery.paddingOf(context).bottom),
        ],
      ),
    );
  }
}
