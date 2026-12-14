import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:schlagkartei/auth/farm_profiles.dart';
import 'package:schlagkartei/auth/session.dart';
import 'package:schlagkartei/auth/token_store.dart';

Session _session(String server, String name) => Session(
  server: Uri.parse(server),
  deviceId: 'd-$name',
  user: SessionUser(id: 'u-$name', displayName: name, role: Role.staff, language: 'de'),
);

void main() {
  test('the session of an older installation becomes the first farm, keys unchanged', () async {
    final storage = MemorySecretStorage();
    // As stored before ADR-103.
    storage.values['session'] = jsonEncode(_session('https://hof.example', 'Anna').toJson());
    storage.values['refresh_token'] = 'r1';

    final profiles = await FarmProfileStore(storage).read();

    expect(profiles.all.single.id, legacyId);
    expect(profiles.activeId, legacyId);
    expect(profiles.active!.label, 'hof.example');
    expect(profiles.active!.userName, 'Anna');
    final stored = await SecureTokenStore(storage, legacyId).read();
    expect(stored!.refreshToken, 'r1');
    // Stored as a list from now on.
    expect(storage.values['farm_profiles'], isNotNull);
  });

  test('a fresh device has no farm', () async {
    expect((await FarmProfileStore(MemorySecretStorage()).read()).all, isEmpty);
  });

  test('each farm keeps its own tokens; clearing one leaves the other', () async {
    final storage = MemorySecretStorage();
    final first = SecureTokenStore(storage, legacyId);
    final second = SecureTokenStore(storage, 'a1b2');
    await first.write(
      StoredSession(session: _session('https://hof.example', 'Anna'), refreshToken: 'r1'),
    );
    await second.write(
      StoredSession(session: _session('https://nachbar.example', 'Anna W.'), refreshToken: 'r2'),
    );
    await second.updateRefreshToken('r2b');

    expect((await first.read())!.refreshToken, 'r1');
    expect((await second.read())!.session.server.host, 'nachbar.example');
    expect((await second.read())!.refreshToken, 'r2b');

    await second.clear();
    expect(await second.read(), isNull);
    expect((await first.read())!.session.user.displayName, 'Anna');
  });

  test('profiles: same server found, name over host, removal and pending entries', () async {
    final storage = MemorySecretStorage();
    final store = FarmProfileStore(storage);
    var profiles = FarmProfiles.empty
        .put(FarmProfile(id: legacyId, server: Uri.parse('https://hof.example'), userName: 'A'))
        .put(FarmProfile(id: 'x', server: Uri.parse('https://nachbar.example:8443'), userName: 'B'))
        .withActive('x');
    profiles = profiles.update('x', (p) => p.copyWith(farmName: 'Weingut Nachbar', pending: 3));
    await store.write(profiles);

    final again = await store.read();
    expect(again.active!.label, 'Weingut Nachbar');
    expect(again.active!.pending, 3);
    expect(again.byServer(Uri.parse('https://nachbar.example:8443/enroll?t=1'))?.id, 'x');
    expect(again.byServer(Uri.parse('https://nachbar.example')), isNull);

    final left = again.remove('x');
    expect(left.activeId, isNull);
    expect(left.all.single.id, legacyId);
  });

  test('new farm ids differ', () {
    expect(newProfileId(), isNot(newProfileId()));
    expect(newProfileId(), isNot(legacyId));
  });
}
