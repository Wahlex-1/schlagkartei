import 'package:flutter/material.dart';

import '../api/api_exception.dart';
import '../auth/auth_controller.dart';
import '../l10n/gen/app_localizations.dart';

String errorText(AppLocalizations l10n, Object error) => switch (error) {
  NetworkException() => l10n.errorNetwork,
  // The server checked the input (too long, wrong format) before any code of
  // ours ran; its raw code helps nobody on the phone.
  ApiException(code: 'http_422') => l10n.errorInvalidInput,
  ApiException(code: 'module_off') => l10n.errorModuleOff,
  ApiException(:final code) => l10n.errorGeneric(code),
  _ => l10n.errorGeneric('$error'),
};

void showSnack(BuildContext context, String text) =>
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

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
