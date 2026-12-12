import 'dart:async';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api/api_client.dart';
import '../api/api_exception.dart';
import '../data/database_files.dart';
import 'app_services.dart';
import 'enroll_link.dart';
import 'session.dart';
import 'token_store.dart';

sealed class AuthState {
  const AuthState();
}

class AuthLoading extends AuthState {
  const AuthLoading();
}

enum SignOutReason { loggedOut, revoked }

class SignedOut extends AuthState {
  const SignedOut([this.reason]);

  final SignOutReason? reason;
}

class SignedIn extends AuthState {
  const SignedIn(this.services);

  final AppServices services;

  Session get session => services.session;
}

final tokenStoreProvider = Provider<TokenStore>(
  (ref) => kIsWeb ? MemoryTokenStore() : SecureTokenStore(),
);

final authControllerProvider = NotifierProvider<AuthController, AuthState>(AuthController.new);

/// Services of the current session, or null when signed out.
final servicesProvider = Provider<AppServices?>((ref) {
  final state = ref.watch(authControllerProvider);
  return state is SignedIn ? state.services : null;
});

/// The signed-in person; follows a language switch, which keeps the services.
final currentUserProvider = Provider<SessionUser?>((ref) {
  final state = ref.watch(authControllerProvider);
  return state is SignedIn ? state.session.user : null;
});

class AuthController extends Notifier<AuthState> {
  bool _wiping = false;

  TokenStore get _tokens => ref.read(tokenStoreProvider);

  @override
  AuthState build() {
    unawaited(_restore());
    return const AuthLoading();
  }

  Future<void> _restore() async {
    try {
      state = kIsWeb ? await _restoreWeb() : await _restoreMobile();
    } on Object catch (e) {
      debugPrint('restore session failed: $e');
      state = const SignedOut();
    }
  }

  /// Mobile: start from the stored session without network (rule 1).
  Future<AuthState> _restoreMobile() async {
    final stored = await _tokens.read();
    if (stored == null) return const SignedOut();
    final services = await AppServices.create(
      session: stored.session,
      tokens: _tokens,
      onRevoked: handleRevoked,
    );
    unawaited(_followServerLanguage(services));
    return SignedIn(services);
  }

  /// The admin may have changed the language meanwhile, or the person their plot
  /// naming on another device; offline nothing happens.
  Future<void> _followServerLanguage(AppServices services) async {
    try {
      final json = await services.api.get('/api/v1/auth/me') as Map<String, dynamic>;
      final language = json['language'] as String;
      if (language != services.session.user.language) await _applyLanguage(services, language);
      final byField = json['plot_naming'] == 'field';
      if (byField != services.session.user.plotsByField) {
        await _applyUser(services, services.session.user.withPlotsByField(byField));
      }
    } on Object catch (e) {
      debugPrint('language check failed: $e');
    }
  }

  /// Names plots after their Gewanne or by unit name; needs the network (ADR-052).
  Future<void> setPlotsByField(bool byField) async {
    final current = state;
    if (current is! SignedIn) return;
    final json = await current.services.api.put(
      '/api/v1/auth/me/plot-naming',
      body: {'plot_naming': byField ? 'field' : 'unit'},
    ) as Map<String, dynamic>;
    await _applyUser(
      current.services,
      current.services.session.user.withPlotsByField(json['plot_naming'] == 'field'),
    );
  }

  Future<void> _applyUser(AppServices services, SessionUser user) async {
    if (state case SignedIn(services: final s) when identical(s, services)) {
      services.session = services.session.withUser(user);
      await _tokens.updateSession(services.session);
      state = SignedIn(services);
    }
  }

  /// Switches the person's own UI language; needs the network (ADR-040).
  Future<void> setLanguage(String language) async {
    final current = state;
    if (current is! SignedIn) return;
    final json = await current.services.api.put(
      '/api/v1/auth/me/language',
      body: {'language': language},
    ) as Map<String, dynamic>;
    await _applyLanguage(current.services, json['language'] as String);
  }

  Future<void> _applyLanguage(AppServices services, String language) async {
    if (state case SignedIn(services: final s) when identical(s, services)) {
      services.session = services.session.withUser(services.session.user.withLanguage(language));
      await _tokens.updateSession(services.session);
      // A new state object rebuilds the app with the new locale.
      state = SignedIn(services);
    }
  }

  /// Web: the httpOnly refresh cookie decides whether we are signed in.
  Future<AuthState> _restoreWeb() async {
    final api = _anonymousApi(webServer);
    try {
      final json = await api.postAnonymous('/api/v1/auth/refresh') as Map<String, dynamic>;
      return SignedIn(await _servicesFromTokenResponse(webServer, json));
    } on ApiException {
      return const SignedOut();
    } finally {
      api.close();
    }
  }

  /// Same origin as the web app (the api serves the web build).
  static Uri get webServer => Uri.parse(Uri.base.origin);

  Future<void> enroll(EnrollLink link) async {
    final api = _anonymousApi(link.server);
    try {
      final json = await api.postAnonymous(
        '/api/v1/auth/enroll',
        body: {
          'token': link.token,
          'device_name': await _deviceName(),
          'platform': defaultTargetPlatform == TargetPlatform.iOS ? 'ios' : 'android',
        },
      ) as Map<String, dynamic>;
      final services = await _servicesFromTokenResponse(link.server, json);
      await _tokens.write(
        StoredSession(session: services.session, refreshToken: json['refresh_token'] as String),
      );
      state = SignedIn(services);
    } finally {
      api.close();
    }
  }

  Future<void> login(String username, String password) async {
    final api = _anonymousApi(webServer);
    try {
      final json = await api.postAnonymous(
        '/api/v1/auth/login',
        body: {'username': username, 'password': password},
      ) as Map<String, dynamic>;
      state = SignedIn(await _servicesFromTokenResponse(webServer, json));
    } finally {
      api.close();
    }
  }

  /// Web: true while the server has no farm manager yet; then the login page points to
  /// the setup link from infra/install.sh (ADR-092).
  Future<bool> setupOpen() async {
    final api = _anonymousApi(webServer);
    try {
      final json = await api.getAnonymous('/api/v1/setup/status') as Map<String, dynamic>;
      return json['open'] == true;
    } finally {
      api.close();
    }
  }

  /// Web: creates the first farm manager with the one-time setup code and signs in.
  Future<void> setupAdmin({
    required String code,
    required String username,
    required String displayName,
    required String password,
  }) async {
    final api = _anonymousApi(webServer);
    try {
      final json = await api.postAnonymous(
        '/api/v1/setup/admin',
        body: {
          'code': code,
          'username': username,
          'display_name': displayName,
          'password': password,
        },
      ) as Map<String, dynamic>;
      state = SignedIn(await _servicesFromTokenResponse(webServer, json));
    } finally {
      api.close();
    }
  }

  /// Logout deletes all local data (docs/SPEC.md §6). The caller asks for
  /// confirmation first if the outbox still has unsent entries.
  Future<void> logout() async {
    final current = state;
    if (current is SignedIn) {
      try {
        await current.services.api.post('/api/v1/auth/logout');
      } on Object catch (e) {
        // Offline: wipe anyway; the admin can still revoke the device.
        debugPrint('logout request failed: $e');
      }
    }
    await _wipe(SignOutReason.loggedOut);
  }

  /// Called by the ApiClient when the server answers `device_revoked`.
  Future<void> handleRevoked() => _wipe(SignOutReason.revoked);

  Future<void> _wipe(SignOutReason reason) async {
    if (_wiping) return;
    _wiping = true;
    try {
      final current = state;
      state = SignedOut(reason);
      if (current is SignedIn) await current.services.dispose();
      await deleteAppData();
      await _tokens.clear();
    } finally {
      _wiping = false;
    }
  }

  ApiClient _anonymousApi(Uri server) =>
      ApiClient(server: server, tokens: _tokens, onRevoked: handleRevoked);

  Future<AppServices> _servicesFromTokenResponse(Uri server, Map<String, dynamic> json) {
    final session = Session(
      server: server,
      deviceId: json['device_id'] as String,
      user: SessionUser.fromJson(json['user'] as Map<String, dynamic>),
    );
    return AppServices.create(
      session: session,
      tokens: _tokens,
      onRevoked: handleRevoked,
      accessToken: json['access_token'] as String,
      expiresIn: json['expires_in'] as int,
    );
  }

  static Future<String> _deviceName() async {
    final info = DeviceInfoPlugin();
    try {
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        final ios = await info.iosInfo;
        return ios.name;
      }
      final android = await info.androidInfo;
      return '${android.manufacturer} ${android.model}';
    } on Object {
      return defaultTargetPlatform.name;
    }
  }
}
