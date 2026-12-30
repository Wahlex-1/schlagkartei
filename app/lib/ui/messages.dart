import 'dart:async';

import 'package:flutter/material.dart';

import '../api/api_exception.dart';
import '../auth/auth_controller.dart';
import '../l10n/gen/app_localizations.dart';
import 'widgets/sheet.dart';

String errorText(AppLocalizations l10n, Object error) => switch (error) {
  NetworkException() => l10n.errorNetwork,
  // The server checked the input (too long, wrong format) before any code of
  // ours ran; its raw code helps nobody on the phone.
  ApiException(code: 'http_422') => l10n.errorInvalidInput,
  ApiException(code: 'module_off') => l10n.errorModuleOff,
  ApiException(code: 'demo_locked') => l10n.errorDemoLocked,
  ApiException(code: 'demo_full') => l10n.errorDemoFull,
  ApiException(:final code) => l10n.errorGeneric(code),
  _ => l10n.errorGeneric('$error'),
};

void showSnack(BuildContext context, String text) =>
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

/// Why saving failed, while the sheet with the form stays open. The bar of
/// [showSnack] would lie unseen behind the sheet.
void showSheetError(BuildContext context, String text) => unawaited(
  showDialog<void>(
    context: context,
    builder: (context) => AppAlert(
      content: Text(text),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(MaterialLocalizations.of(context).okButtonLabel),
        ),
      ],
    ),
  ),
);

/// Banner on the sign-in screens explaining why the user was signed out.
class SignOutBanner extends StatelessWidget {
  const SignOutBanner({required this.reason, super.key});

  final SignOutReason? reason;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = switch (reason) {
      SignOutReason.revoked => l10n.deviceRevoked,
      SignOutReason.loggedOut => l10n.loggedOut,
      null => null,
    };
    if (text == null) return const SizedBox.shrink();
    return MaterialBanner(
      content: Text(text),
      leading: Icon(
        reason == SignOutReason.revoked ? Icons.block : Icons.logout,
        color: Theme.of(context).colorScheme.error,
      ),
      actions: const [SizedBox.shrink()],
    );
  }
}
