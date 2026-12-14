import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:schlagkartei/api/api_client.dart';
import 'package:schlagkartei/auth/app_services.dart';
import 'package:schlagkartei/auth/auth_controller.dart';
import 'package:schlagkartei/auth/farm_profiles.dart';
import 'package:schlagkartei/auth/session.dart';
import 'package:schlagkartei/auth/token_store.dart';

/// Opens farms without a local database and notes what was deleted.
class _FakeFarmData extends FarmData {
  final opened = <String>[];
  final deleted = <String>[];
  var deletedAll = false;

  @override
  Future<AppServices> open({
    required String profileId,
    required Session session,
    required TokenStore tokens,
    required RevokedHandler onRevoked,
    String? accessToken,
    int? expiresIn,
  }) {
    opened.add(profileId);
    return AppServices.create(
      profileId: profileId,
      session: session,
      tokens: tokens,
      onRevoked: onRevoked,
      remoteOnly: true,
    );
  }

  @override
  Future<void> deleteFarm(String profileId) async => deleted.add(profileId);

  @override
  Future<void> deleteAll() async => deletedAll = true;
}

Session _session(String server, String name) => Session(
  server: Uri.parse(server),
  deviceId: 'd-$name',
  user: SessionUser(id: 'u-$name', displayName: name, role: Role.staff, language: 'de'),
);

/// Two farms on the device: the old one and a neighbour's, the neighbour open.
Future<MemorySecretStorage> _twoFarms() async {
  final storage = MemorySecretStorage();
  await SecureTokenStore(
    storage,
    legacyId,
  ).write(StoredSession(session: _session('https://hof.invalid', 'Anna'), refreshToken: 'r1'));
  await SecureTokenStore(storage, 'n1').write(
    StoredSession(session: _session('https://nachbar.invalid', 'Anna W.'), refreshToken: 'r2'),
  );
  await FarmProfileStore(storage).write(
    FarmProfiles(const [], null)
        .put(FarmProfile(id: legacyId, server: Uri.parse('https://hof.invalid'), userName: 'Anna'))
        .put(
          FarmProfile(
            id: 'n1',
            server: Uri.parse('https://nachbar.invalid'),
            userName: 'Anna W.',
            farmName: 'Weingut Nachbar',
          ),
        )
        .withActive('n1'),
  );
  return storage;
}

Future<AuthState> _settled(ProviderContainer c) async {
  for (var i = 0; i < 100 && c.read(authControllerProvider) is AuthLoading; i++) {
    await Future<void>.delayed(const Duration(milliseconds: 5));
  }
  return c.read(authControllerProvider);
}

String? _open(ProviderContainer c) => switch (c.read(authControllerProvider)) {
  SignedIn(:final services) => services.profileId,
  _ => null,
};

void main() {
  late MemorySecretStorage storage;
  late _FakeFarmData data;
  late ProviderContainer c;

  setUp(() async {
    storage = await _twoFarms();
    data = _FakeFarmData();
    c = ProviderContainer(
      overrides: [
        secretStorageProvider.overrideWithValue(storage),
        farmDataProvider.overrideWithValue(data),
      ],
    );
  });

  tearDown(() => c.dispose());

  test('opens the last open farm and switches to the other', () async {
    c.read(authControllerProvider);
    await _settled(c);
    expect(_open(c), 'n1');
    expect(c.read(farmProfilesProvider).active!.label, 'Weingut Nachbar');

    await c.read(authControllerProvider.notifier).switchTo(legacyId);

    expect(_open(c), legacyId);
    expect((await FarmProfileStore(storage).read()).activeId, legacyId);
    expect(data.deleted, isEmpty);
  });

  test('logout removes only the open farm; the other opens and stays signed in', () async {
    c.read(authControllerProvider);
    await _settled(c);

    await c.read(authControllerProvider.notifier).logout();
    await _settled(c);

    expect(data.deleted, ['n1']);
    expect(data.deletedAll, isFalse);
    expect(_open(c), legacyId);
    expect(await SecureTokenStore(storage, 'n1').read(), isNull);
    expect((await SecureTokenStore(storage, legacyId).read())!.refreshToken, 'r1');
    expect(c.read(removedFarmProvider)?.label, 'Weingut Nachbar');
    expect(c.read(removedFarmProvider)?.reason, SignOutReason.loggedOut);

    // The last farm: everything goes, as before ADR-103.
    await c.read(authControllerProvider.notifier).logout();
    expect(await _settled(c), isA<SignedOut>());
    expect(data.deletedAll, isTrue);
    expect(storage.values, isEmpty);
  });

  test('a farm that revoked the device is removed, the other opens', () async {
    c.read(authControllerProvider);
    await _settled(c);

    await c.read(authControllerProvider.notifier).handleRevoked();
    await _settled(c);

    expect(_open(c), legacyId);
    expect(c.read(removedFarmProvider)?.reason, SignOutReason.revoked);
    expect(c.read(farmProfilesProvider).all.map((p) => p.id), [legacyId]);
  });

  test('a farm whose session is gone from the keychain is skipped', () async {
    await SecureTokenStore(storage, 'n1').clear();
    c.read(authControllerProvider);
    await _settled(c);

    expect(_open(c), legacyId);
    expect(data.deleted, ['n1']);
    expect(
      (jsonDecode(storage.values['farm_profiles']!) as Map<String, dynamic>)['active'],
      legacyId,
    );
  });
}
