import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../api/api_exception.dart';
import '../auth/auth_controller.dart';
import '../l10n/gen/app_localizations.dart';
import 'login_screen.dart';
import 'messages.dart';
import 'widgets/form_parts.dart';

/// Minimum length of a web password, same as the server (app/api/v1/admin.py).
const _passwordMinLength = 12;

/// First farm manager of a new server, through the one-time link that infra/install.sh
/// shows (ADR-092). After it the app continues with the farm setup (ADR-061).
class SetupScreen extends ConsumerStatefulWidget {
  const SetupScreen({super.key, this.code});

  /// From the link; without it (cloud-init) the code is typed in.
  final String? code;

  @override
  ConsumerState<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends ConsumerState<SetupScreen> {
  final _form = GlobalKey<FormState>();
  late final _code = TextEditingController(text: widget.code ?? '');
  final _username = TextEditingController();
  final _name = TextEditingController();
  final _password = TextEditingController();
  final _repeat = TextEditingController();
  bool _busy = false;
  bool _shown = false;
  String? _error;
  // Null while the server has not answered.
  bool? _open;

  @override
  void initState() {
    super.initState();
    ref
        .read(authControllerProvider.notifier)
        .setupOpen()
        .then(
          (open) {
            if (mounted) setState(() => _open = open);
          },
          onError: (Object _) {
            if (mounted) setState(() => _open = true);
          },
        );
  }

  @override
  void dispose() {
    for (final c in [_code, _username, _name, _password, _repeat]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    final l10n = AppLocalizations.of(context);
    if (!checkForm(context, _form)) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref
          .read(authControllerProvider.notifier)
          .setupAdmin(
            code: _code.text.trim(),
            username: _username.text.trim(),
            displayName: _name.text.trim(),
            password: _password.text,
          );
    } on ApiException catch (e) {
      setState(
        () => _error = switch (e.code) {
          'setup_code_invalid' => l10n.setupCodeInvalid,
          'setup_locked' => l10n.setupLocked,
          'setup_closed' => l10n.setupClosed,
          'username_taken' => l10n.setupUsernameTaken,
          _ => errorText(l10n, e),
        },
      );
    } on Object catch (e) {
      setState(() => _error = errorText(l10n, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.appTitle)),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: switch (_open) {
              null => const CircularProgressIndicator(),
              false => Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(l10n.setupClosed, style: theme.textTheme.titleMedium),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: () => context.go('/login'),
                    child: Text(l10n.setupToLogin),
                  ),
                ],
              ),
              true => Form(
                key: _form,
                autovalidateMode: AutovalidateMode.onUserInteractionIfError,
                child: AutofillGroup(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(l10n.setupTitle, style: theme.textTheme.headlineSmall),
                      const SizedBox(height: 8),
                      Text(l10n.setupIntro),
                      const SizedBox(height: 24),
                      if (widget.code == null) ...[
                        TextFormField(
                          controller: _code,
                          decoration: InputDecoration(
                            labelText: l10n.setupCode,
                            helperText: l10n.setupCodeHint,
                            helperMaxLines: 3,
                          ),
                          validator: (v) => (v ?? '').trim().isEmpty ? l10n.setupRequired : null,
                        ),
                        const SizedBox(height: 12),
                      ],
                      TextFormField(
                        controller: _name,
                        autofillHints: const [AutofillHints.name],
                        decoration: InputDecoration(labelText: l10n.setupDisplayName),
                        validator: (v) => (v ?? '').trim().isEmpty ? l10n.setupRequired : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _username,
                        autofillHints: const [AutofillHints.newUsername],
                        decoration: InputDecoration(
                          labelText: l10n.loginUsername,
                          helperText: l10n.setupUsernameHint,
                        ),
                        validator: (v) => RegExp(r'^[A-Za-z0-9._-]+$').hasMatch((v ?? '').trim())
                            ? null
                            : l10n.setupUsernameHint,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _password,
                        obscureText: !_shown,
                        autofillHints: const [AutofillHints.newPassword],
                        decoration: InputDecoration(
                          labelText: l10n.loginPassword,
                          helperText: l10n.setupPasswordShort(_passwordMinLength),
                          suffixIcon: ShowPassword(
                            shown: _shown,
                            onChanged: (v) => setState(() => _shown = v),
                          ),
                        ),
                        validator: (v) => (v ?? '').length < _passwordMinLength
                            ? l10n.setupPasswordShort(_passwordMinLength)
                            : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _repeat,
                        obscureText: !_shown,
                        decoration: InputDecoration(labelText: l10n.setupPasswordRepeat),
                        validator: (v) => v != _password.text ? l10n.setupPasswordMismatch : null,
                        onFieldSubmitted: (_) => _submit(),
                      ),
                      if (_error != null) ...[
                        const SizedBox(height: 12),
                        Text(_error!, style: TextStyle(color: theme.colorScheme.error)),
                      ],
                      const SizedBox(height: 24),
                      FilledButton(
                        onPressed: _busy ? null : _submit,
                        child: Text(l10n.setupButton),
                      ),
                    ],
                  ),
                ),
              ),
            },
          ),
        ),
      ),
    );
  }
}
