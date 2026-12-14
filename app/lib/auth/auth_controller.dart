import 'dart:async';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api/api_client.dart';
import '../api/api_exception.dart';
import '../data/database_files.dart';
import 'app_services.dart';
import 'enroll_link.dart';
import 'farm_profiles.dart';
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

/// The web keeps nothing; its refresh token is an httpOnly cookie (ADR-013).
final tokenStoreProvider = Provider<TokenStore>((ref) => MemoryTokenStore());

/// The keychain on mobile; tests replace it.
final secretStorageProvider = Provider<SecretStorage>((ref) => KeychainStorage());

/// Opens and deletes the local data of a farm; tests replace it.
class FarmData {
  const FarmData();

  Future<AppServices> open({
    required String profileId,
    required Session session,
    required TokenStore tokens,
    required RevokedHandler onRevoked,
    String? accessToken,
    int? expiresIn,
  }) => AppServices.create(
    profileId: profileId,
    session: session,
    tokens: tokens,
    onRevoked: onRevoked,
    accessToken: accessToken,
    expiresIn: expiresIn,
  );

  Future<void> deleteFarm(String profileId) => deleteFarmData(profileId);

  Future<void> deleteAll() => deleteAppData();
}

final farmDataProvider = Provider<FarmData>((ref) => const FarmData());

/// The farms this device is signed in to, and the open one (ADR-103).
final farmProfilesProvider = NotifierProvider<FarmProfilesNotifier, FarmProfiles>(
  FarmProfilesNotifier.new,
);

class FarmProfilesNotifier extends Notifier<FarmProfiles> {
  @override
  FarmProfiles build() => FarmProfiles.empty;

  void set(FarmProfiles profiles) => state = profiles;
}

/// A farm that was removed from this device while others stay, e.g. because
/// the farm management signed the device out there (ADR-103).
class RemovedFarm {
  const RemovedFarm(this.label, this.reason);

  final String label;
  final SignOutReason reason;
}

final removedFarmProvider = NotifierProvider<RemovedFarmNotifier, RemovedFarm?>(
  RemovedFarmNotifier.new,
);

class RemovedFarmNotifier extends Notifier<RemovedFarm?> {
  @override
  RemovedFarm? build() => null;

  void set(RemovedFarm? farm) => state = farm;
}

/// Work is running in the open farm; it must be finished before switching.
class FarmSwitchBlocked implements Exception {
  const FarmSwitchBlocked();
}

/// The code belongs to a farm that is already on this device.
class FarmAlreadyAdded implements Exception {
  const FarmAlreadyAdded(this.profile);

  final FarmProfile profile;
}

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
  // Set while switching farms; a revocation meanwhile removes the farm afterwards.
  bool _switching = false;
  bool _revokedWhileSwitching = false;

  TokenStore get _tokens => ref.read(tokenStoreProvider);

  FarmData get _data => ref.read(farmDataProvider);

  FarmProfileStore get _store => FarmProfileStore(ref.read(secretStorageProvider));

  FarmProfiles get _profiles => ref.read(farmProfilesProvider);

  Future<void> _saveProfiles(FarmProfiles profiles) async {
    ref.read(farmProfilesProvider.notifier).set(profiles);
    await _store.write(profiles);
  }

  /// The tokens of one farm (ADR-103); the web has only its cookie.
  TokenStore _tokensFor(String profileId) =>
      kIsWeb ? _tokens : SecureTokenStore(ref.read(secretStorageProvider), profileId);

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
    final profiles = await _store.read();
    ref.read(farmProfilesProvider.notifier).set(profiles);
    return _openFirst(profiles.activeId);
  }

  /// Opens the farm, or the next one if its session is gone from the keychain.
  Future<AuthState> _openFirst(String? preferred) async {
    var profiles = _profiles;
    final order = [
      ...profiles.all.where((p) => p.id == preferred),
      ...profiles.all.reversed.where((p) => p.id != preferred),
    ];
    for (final profile in order) {
      final tokens = _tokensFor(profile.id);
      final stored = await tokens.read();
      if (stored == null) {
        profiles = profiles.remove(profile.id);
        await _data.deleteFarm(profile.id);
        continue;
      }
      final services = await _data.open(
        profileId: profile.id,
        session: stored.session,
        tokens: tokens,
        onRevoked: handleRevoked,
      );
      await _saveProfiles(profiles.withActive(profile.id));
      unawaited(_followServer(services));
      return SignedIn(services);
    }
    await _saveProfiles(profiles.withActive(null));
    return const SignedOut();
  }

  /// The admin may have changed the language or farm name meanwhile, or the person
  /// their plot naming on another device; offline nothing happens.
  Future<void> _followServer(AppServices services) async {
    try {
      final json = await services.api.get('/api/v1/auth/me') as Map<String, dynamic>;
      if (!kIsWeb) {
        final farmName = json['farm_name'] as String?;
        final userName = json['display_name'] as String;
        final profile = _profiles.all.where((p) => p.id == services.profileId).firstOrNull;
        if (profile != null && (profile.farmName != farmName || profile.userName != userName)) {
          await _saveProfiles(
            _profiles.update(profile.id, (p) => p.copyWith(farmName: farmName, userName: userName)),
          );
        }
      }
      final language = json['language'] as String;
      if (language != services.session.user.language) await _applyLanguage(services, language);
      final byField = json['plot_naming'] == 'field';
      if (byField != services.session.user.plotsByField) {
        await _applyUser(services, services.session.user.withPlotsByField(byField));
      }
    } on Object catch (e) {
      debugPrint('server check failed: $e');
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
      await _tokensFor(services.profileId).updateSession(services.session);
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
      await _tokensFor(services.profileId).updateSession(services.session);
      // A new state object rebuilds the app with the new locale.
      state = SignedIn(services);
    }
  }

  /// Web: the httpOnly refresh cookie decides whether we are signed in.
  Future<AuthState> _restoreWeb() async {
    final api = _anonymousApi(webServer);
    try {
      final json = await api.postAnonymous('/api/v1/auth/refresh') as Map<String, dynamic>;
      return SignedIn(await _servicesFromTokenResponse(webServer, json, legacyId));
    } on ApiException {
      return const SignedOut();
    } finally {
      api.close();
    }
  }

  /// Same origin as the web app (the api serves the web build).
  static Uri get webServer => Uri.parse(Uri.base.origin);

  /// Signs the device in to a farm. With another farm open, this adds the farm
  /// and opens it; the other farm stays signed in (ADR-103).
  Future<void> enroll(EnrollLink link) async {
    if (_profiles.byServer(link.server) case final existing?) throw FarmAlreadyAdded(existing);
    final current = state;
    if (current is SignedIn) await _ensureCanLeave(current.services);
    final id = _profiles.all.isEmpty ? legacyId : newProfileId();
    final tokens = _tokensFor(id);
    // Not the open farm's handler: a revoked answer here must not wipe that one.
    final api = ApiClient(server: link.server, tokens: tokens, onRevoked: () async {});
    try {
      final json = await api.postAnonymous(
        '/api/v1/auth/enroll',
        body: {
          'token': link.token,
          'device_name': await _deviceName(),
          'platform': defaultTargetPlatform == TargetPlatform.iOS ? 'ios' : 'android',
        },
      ) as Map<String, dynamic>;
      final session = _sessionOf(link.server, json);
      await tokens.write(
        StoredSession(session: session, refreshToken: json['refresh_token'] as String),
      );
      if (state case final SignedIn open) await _leave(open.services);
      final services = await _servicesFromTokenResponse(link.server, json, id);
      await _saveProfiles(
        _profiles
            .put(FarmProfile(id: id, server: link.server, userName: session.user.displayName))
            .withActive(id),
      );
      state = SignedIn(services);
      unawaited(_followServer(services));
    } finally {
      api.close();
    }
  }

  /// Opens another farm of this device (ADR-103). Unsent entries of the farm
  /// left are sent first if the network allows; otherwise when it is opened again.
  Future<void> switchTo(String profileId) async {
    final current = state;
    if (current is! SignedIn || current.services.profileId == profileId || _switching) return;
    await _ensureCanLeave(current.services);
    _switching = true;
    _revokedWhileSwitching = false;
    try {
      await _leave(current.services);
      if (_revokedWhileSwitching) {
        await _forget(current.services.profileId, SignOutReason.revoked);
      }
      state = await _openFirst(profileId);
    } finally {
      _switching = false;
    }
  }

  Future<void> _ensureCanLeave(AppServices services) async {
    if (await services.liveWork?.load() != null) throw const FarmSwitchBlocked();
  }

  /// Sends what it can and notes what is left, then closes the farm.
  Future<void> _leave(AppServices services) async {
    try {
      await services.sync?.run();
    } on Object catch (e) {
      debugPrint('sync before leaving the farm failed: $e');
    }
    final pending = await services.db?.pendingCount() ?? 0;
    await _saveProfiles(_profiles.update(services.profileId, (p) => p.copyWith(pending: pending)));
    // The screens let go of the database first, else closing it waits for them.
    state = const AuthLoading();
    await services.dispose();
  }

  /// Removes a closed farm from the device: tokens, database, photos.
  Future<void> _forget(String profileId, SignOutReason reason) async {
    final profile = _profiles.all.where((p) => p.id == profileId).firstOrNull;
    await _tokensFor(profileId).clear();
    await _data.deleteFarm(profileId);
    await _saveProfiles(_profiles.remove(profileId));
    if (profile != null && _profiles.all.isNotEmpty) {
      ref.read(removedFarmProvider.notifier).set(RemovedFarm(profile.label, reason));
    }
  }

  Future<void> login(String username, String password) async {
    final api = _anonymousApi(webServer);
    try {
      final json = await api.postAnonymous(
        '/api/v1/auth/login',
        body: {'username': username, 'password': password},
      ) as Map<String, dynamic>;
      state = SignedIn(await _servicesFromTokenResponse(webServer, json, legacyId));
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
      state = SignedIn(await _servicesFromTokenResponse(webServer, json, legacyId));
    } finally {
      api.close();
    }
  }

  /// Logout deletes the open farm's local data (docs/SPEC.md §6); other farms
  /// on the device stay and the most recent one opens (ADR-103). The caller asks
  /// for confirmation first if the outbox still has unsent entries.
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
  Future<void> handleRevoked() async {
    if (_switching) {
      _revokedWhileSwitching = true;
      return;
    }
    await _wipe(SignOutReason.revoked);
  }

  Future<void> _wipe(SignOutReason reason) async {
    if (_wiping) return;
    _wiping = true;
    try {
      final current = state;
      if (kIsWeb || current is! SignedIn) {
        state = SignedOut(reason);
        if (current is SignedIn) await current.services.dispose();
        await _data.deleteAll();
        await _tokens.clear();
        return;
      }
      final id = current.services.profileId;
      state = const AuthLoading();
      await current.services.dispose();
      await _forget(id, reason);
      if (_profiles.all.isEmpty) {
        await _data.deleteAll();
        await _store.clear();
        state = SignedOut(reason);
      } else {
        state = await _openFirst(null);
      }
    } finally {
      _wiping = false;
    }
  }

  ApiClient _anonymousApi(Uri server) =>
      ApiClient(server: server, tokens: _tokens, onRevoked: handleRevoked);

  static Session _sessionOf(Uri server, Map<String, dynamic> json) => Session(
    server: server,
    deviceId: json['device_id'] as String,
    user: SessionUser.fromJson(json['user'] as Map<String, dynamic>),
  );

  Future<AppServices> _servicesFromTokenResponse(
    Uri server,
    Map<String, dynamic> json,
    String profileId,
  ) {
    return _data.open(
      profileId: profileId,
      session: _sessionOf(server, json),
      tokens: _tokensFor(profileId),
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
