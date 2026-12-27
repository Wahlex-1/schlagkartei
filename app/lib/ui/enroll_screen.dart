import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../api/api_exception.dart';
import '../app.dart';
import '../auth/auth_controller.dart';
import '../auth/enroll_link.dart';
import '../core/app_config.dart';
import '../l10n/gen/app_localizations.dart';
import 'messages.dart';
import 'text_input_dialog.dart';
import 'widgets/sheet.dart';

/// QR enrollment for all roles on mobile devices (docs/SPEC.md §6). With
/// [adding], another farm joins the device next to the open one (ADR-103).
class EnrollScreen extends ConsumerStatefulWidget {
  const EnrollScreen({this.adding = false, super.key});

  final bool adding;

  @override
  ConsumerState<EnrollScreen> createState() => _EnrollScreenState();
}

class _EnrollScreenState extends ConsumerState<EnrollScreen> {
  bool _busy = false;
  // The scanner keeps reporting the code while the question is open.
  bool _confirming = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    // A link opened before this screen was shown.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final pending = ref.read(pendingEnrollLinkProvider);
      if (pending != null) unawaited(_enroll(pending));
    });
  }

  Future<void> _enroll(EnrollLink link) async {
    if (_busy || _confirming) return;
    ref.read(pendingEnrollLinkProvider.notifier).set(null);
    if (!link.isFor(AppConfig.server)) {
      setState(() => _error = AppLocalizations.of(context).enrollOtherServer);
      return;
    }
    // A build for every farm takes any server, so a foreign code must not
    // sign the device in unnoticed (ADR-056).
    if (AppConfig.server == null) {
      _confirming = true;
      final ok = await _confirmServer(link);
      _confirming = false;
      if (!ok || !mounted) return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final l10n = AppLocalizations.of(context);
    try {
      await ref.read(authControllerProvider.notifier).enroll(link);
      // The new farm is open; the router may not have seen the change (ADR-103).
      if (widget.adding) ref.read(routerProvider).go('/overview');
    } on FarmAlreadyAdded catch (e) {
      setState(() => _error = l10n.farmAlreadyAdded(e.profile.label));
    } on FarmSwitchBlocked {
      setState(() => _error = l10n.farmSwitchBlocked);
    } on ApiException catch (e) {
      setState(
        () =>
            _error = e.code == 'invalid_enrollment_token' ? l10n.enrollFailed : errorText(l10n, e),
      );
    } on Object catch (e) {
      setState(() => _error = errorText(l10n, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<bool> _confirmServer(EnrollLink link) async {
    final l10n = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AppAlert(
        title: Text(l10n.enrollConfirmTitle),
        content: Text(l10n.enrollConfirmBody(link.serverLabel)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l10n.cancel)),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.enrollConfirmAction),
          ),
        ],
      ),
    );
    return ok ?? false;
  }

  void _onRaw(String? raw) {
    final link = EnrollLink.tryParse(raw, allowHttp: kDebugMode);
    if (link == null) {
      setState(() => _error = AppLocalizations.of(context).enrollInvalidCode);
      return;
    }
    unawaited(_enroll(link));
  }

  Future<void> _pasteLink() async {
    final l10n = AppLocalizations.of(context);
    final raw = await showTextInputDialog(
      context,
      title: l10n.enrollPasteLink,
      label: l10n.enrollLinkLabel,
      confirmLabel: l10n.enrollTitle,
    );
    if (raw != null) _onRaw(raw);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final auth = ref.watch(authControllerProvider);
    ref.listen(pendingEnrollLinkProvider, (_, link) {
      if (link != null) unawaited(_enroll(link));
    });

    return Scaffold(
      appBar: AppBar(
        // Also when opened by its address, with nothing below it.
        leading: widget.adding && !Navigator.canPop(context)
            ? BackButton(onPressed: () => context.go('/overview'))
            : null,
        title: Text(widget.adding ? l10n.farmAdd : l10n.enrollTitle),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (auth is SignedOut) SignOutBanner(reason: auth.reason),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              widget.adding ? l10n.farmAddHint : l10n.enrollHint,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          Expanded(
            child: _busy
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const CircularProgressIndicator(),
                        const SizedBox(height: 16),
                        Text(l10n.enrollInProgress),
                      ],
                    ),
                  )
                : Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: MobileScanner(
                        onDetect: (capture) => _onRaw(capture.barcodes.firstOrNull?.rawValue),
                        errorBuilder: (context, error) => Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Text(l10n.enrollCameraUnavailable, textAlign: TextAlign.center),
                          ),
                        ),
                      ),
                    ),
                  ),
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
            ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
              onPressed: _busy ? null : _pasteLink,
              icon: const Icon(Icons.link),
              label: Text(l10n.enrollPasteLink),
            ),
          ),
        ],
      ),
    );
  }
}
