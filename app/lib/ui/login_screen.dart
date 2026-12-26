import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../api/api_exception.dart';
import '../auth/auth_controller.dart';
import '../l10n/gen/app_localizations.dart';
import 'messages.dart';

/// Web login with username and password for admin and staff (docs/SPEC.md §6).
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _username = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  String? _error;
  bool _submitted = false;
  bool _shown = false;
  // A new server without farm manager: point to the setup link (ADR-092).
  bool _setupOpen = false;

  @override
  void initState() {
    super.initState();
    ref.read(authControllerProvider.notifier).setupOpen().then((open) {
      if (mounted && open) setState(() => _setupOpen = true);
    }, onError: (Object _) {});
  }

  @override
  void dispose() {
    _username.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final l10n = AppLocalizations.of(context);
    setState(() {
      _submitted = true;
      _error = null;
    });
    if (_username.text.trim().isEmpty || _password.text.isEmpty) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(authControllerProvider.notifier).login(_username.text.trim(), _password.text);
    } on ApiException catch (e) {
      setState(
        () => _error = switch (e.code) {
          'invalid_credentials' => l10n.loginFailed,
          'login_locked' => l10n.loginLocked,
          _ => errorText(l10n, e),
        },
      );
    } on Object catch (e) {
      setState(() => _error = errorText(l10n, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// The note about an empty field goes as soon as it is filled in.
  void _clearNote() {
    if (_submitted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final auth = ref.watch(authControllerProvider);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(),
      body: Column(
        children: [
          if (auth is SignedOut) SignOutBanner(reason: auth.reason),
          Expanded(
            // Scrolls, so the button stays reachable above the keyboard.
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 360),
                  child: AutofillGroup(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Logo, name and the server the sign-in goes to (web), so it is
                        // clear where one is before typing the password.
                        Center(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(18),
                            child: Image.asset('assets/images/logo.png', width: 72, height: 72),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          l10n.appTitle,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (kIsWeb)
                          Text(
                            Uri.base.host,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        const SizedBox(height: 28),
                        Text(l10n.loginTitle, style: theme.textTheme.titleLarge),
                        if (_setupOpen) ...[
                          const SizedBox(height: 16),
                          Card(
                            child: ListTile(
                              leading: const Icon(Icons.key_outlined),
                              title: Text(l10n.setupLoginHint),
                              trailing: const Icon(Icons.chevron_right),
                              onTap: () => context.go('/setup'),
                            ),
                          ),
                        ],
                        const SizedBox(height: 24),
                        TextField(
                          controller: _username,
                          autofillHints: const [AutofillHints.username],
                          autocorrect: false,
                          textInputAction: TextInputAction.next,
                          decoration: InputDecoration(
                            labelText: l10n.loginUsername,
                            errorText: _submitted && _username.text.trim().isEmpty
                                ? l10n.loginUsernameMissing
                                : null,
                          ),
                          onChanged: (_) => _clearNote(),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _password,
                          obscureText: !_shown,
                          autofillHints: const [AutofillHints.password],
                          decoration: InputDecoration(
                            labelText: l10n.loginPassword,
                            errorText: _submitted && _password.text.isEmpty
                                ? l10n.loginPasswordMissing
                                : null,
                            suffixIcon: ShowPassword(
                              shown: _shown,
                              onChanged: (v) => setState(() => _shown = v),
                            ),
                          ),
                          onChanged: (_) => _clearNote(),
                          onSubmitted: (_) => _submit(),
                        ),
                        if (_error != null) ...[
                          const SizedBox(height: 12),
                          Text(
                            _error!,
                            style: TextStyle(color: Theme.of(context).colorScheme.error),
                          ),
                        ],
                        const SizedBox(height: 24),
                        FilledButton(
                          onPressed: _busy ? null : _submit,
                          child: Text(l10n.loginButton),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The eye in a password field.
class ShowPassword extends StatelessWidget {
  const ShowPassword({required this.shown, required this.onChanged, super.key});

  final bool shown;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return IconButton(
      tooltip: shown ? l10n.passwordHide : l10n.passwordShow,
      icon: Icon(shown ? Icons.visibility_off_outlined : Icons.visibility_outlined),
      onPressed: () => onChanged(!shown),
    );
  }
}
