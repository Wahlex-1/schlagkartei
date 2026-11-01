import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../api/admin_api.dart';
import '../../auth/auth_controller.dart';
import '../../core/time.dart';
import '../../l10n/gen/app_localizations.dart';
import '../messages.dart';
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

  Future<void> _revoke(AdminDevice device) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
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
    final code = _code;
    final expired = code != null && DateTime.now().isAfter(code.expiresAt);

    return Scaffold(
      appBar: AppBar(title: Text(user?.displayName ?? '')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (user != null) Text(roleLabel(l10n, user.role)),
          if (user != null && user.role == 'seasonal')
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: user.canLeadCrew,
              title: Text(l10n.adminCanLeadCrew),
              subtitle: Text(l10n.adminCanLeadCrewHint),
              onChanged: (v) => _setCanLeadCrew(user, v),
            ),
          const SizedBox(height: 16),
          if (code != null && !expired) ...[
            Center(
              child: QrImageView(data: code.url, size: 260, backgroundColor: Colors.white),
            ),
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
            const SizedBox(height: 16),
          ],
          if (expired) Text(l10n.adminCodeExpired, textAlign: TextAlign.center),
          FilledButton.icon(
            onPressed: (user?.active ?? false) ? _createCode : null,
            icon: const Icon(Icons.qr_code_2),
            label: Text(l10n.adminCreateCode),
          ),
          const SizedBox(height: 24),
          Text(l10n.adminDevices, style: Theme.of(context).textTheme.titleMedium),
          devices.when(
            loading: () => const LinearProgressIndicator(),
            error: (e, _) => Text(errorText(l10n, e)),
            data: (items) => items.isEmpty
                ? Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Text(l10n.adminNoDevices),
                  )
                : Column(
                    children: [
                      for (final d in items)
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(
                            d.revokedAt != null
                                ? Icons.block
                                : d.platform == 'web'
                                ? Icons.computer
                                : Icons.smartphone,
                          ),
                          title: Text(d.name),
                          subtitle: Text(
                            d.revokedAt != null
                                ? l10n.adminRevokedAt(AppTime.formatDateTime(d.revokedAt!, locale))
                                : d.lastSeenAt != null
                                ? l10n.adminLastSeen(AppTime.formatDateTime(d.lastSeenAt!, locale))
                                : l10n.adminNeverSeen,
                          ),
                          trailing: d.revokedAt == null
                              ? TextButton(
                                  onPressed: () => _revoke(d),
                                  child: Text(l10n.adminRevoke),
                                )
                              : null,
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}
