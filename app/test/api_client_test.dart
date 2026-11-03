import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:schlagkartei/api/admin_api.dart';
import 'package:schlagkartei/api/api_client.dart';
import 'package:schlagkartei/api/api_exception.dart';
import 'package:schlagkartei/auth/session.dart';
import 'package:schlagkartei/auth/token_store.dart';

http.Response json(int status, Object body) =>
    http.Response(jsonEncode(body), status, headers: {'content-type': 'application/json'});

void main() {
  late MemoryTokenStore tokens;
  var revoked = 0;

  setUp(() async {
    tokens = MemoryTokenStore();
    revoked = 0;
    await tokens.write(
      StoredSession(
        session: Session(
          server: _server,
          deviceId: 'd1',
          user: const SessionUser(id: 'u1', displayName: 'U', role: Role.staff, language: 'de'),
        ),
        refreshToken: 'r1',
      ),
    );
  });

  ApiClient client(MockClientHandler handler) => ApiClient(
    server: _server,
    tokens: tokens,
    onRevoked: () async => revoked++,
    httpClient: MockClient(handler),
  );

  test('refreshes the access token when missing and stores the rotated refresh token', () async {
    final calls = <String>[];
    final api = client((request) async {
      calls.add(request.url.path);
      if (request.url.path == '/api/v1/auth/refresh') {
        expect(jsonDecode(request.body), {'refresh_token': 'r1'});
        return json(200, {'access_token': 'a2', 'expires_in': 900, 'refresh_token': 'r2'});
      }
      expect(request.headers['Authorization'], 'Bearer a2');
      return json(200, {'ok': true});
    });

    expect(await api.get('/api/v1/auth/me'), {'ok': true});
    expect(calls, ['/api/v1/auth/refresh', '/api/v1/auth/me']);
    expect((await tokens.read())!.refreshToken, 'r2');
  });

  test('admin deactivates and deletes a person', () async {
    final calls = <String>[];
    final admin = AdminApi(
      client((request) async {
        if (request.url.path == '/api/v1/auth/refresh') {
          return json(200, {'access_token': 'a2', 'expires_in': 900, 'refresh_token': 'r2'});
        }
        calls.add('${request.method} ${request.url.path} ${request.body}');
        if (request.method == 'DELETE') return http.Response('', 204);
        return json(200, {
          'id': 'p1',
          'display_name': 'Smoke Admin',
          'role': 'admin',
          'language': 'de',
          'active': false,
          'version': 4,
        });
      }),
    );
    const user = AdminUser(
      id: 'p1',
      displayName: 'Smoke Admin',
      role: 'admin',
      language: 'de',
      active: true,
      version: 3,
    );

    expect((await admin.setActive(user, false)).active, isFalse);
    await admin.deleteUser('p1');
    expect(calls, [
      'PATCH /api/v1/admin/users/p1 {"version":3,"active":false}',
      'DELETE /api/v1/admin/users/p1 ',
    ]);
  });

  test('retries once after token_expired', () async {
    var meCalls = 0;
    final api = client((request) async {
      if (request.url.path == '/api/v1/auth/refresh') {
        return json(200, {'access_token': 'fresh', 'expires_in': 900, 'refresh_token': 'r2'});
      }
      meCalls++;
      return request.headers['Authorization'] == 'Bearer fresh'
          ? json(200, {'ok': true})
          : json(401, {'code': 'token_expired'});
    })..setAccessToken('stale', 900);

    expect(await api.get('/api/v1/auth/me'), {'ok': true});
    expect(meCalls, 2);
  });

  test('device_revoked calls the wipe handler', () async {
    final api = client((_) async => json(401, {'code': 'device_revoked'}))
      ..setAccessToken('a', 900);

    await expectLater(api.get('/api/v1/sync/pull'), throwsA(isA<DeviceRevokedException>()));
    expect(revoked, 1);
  });

  test('device_revoked on refresh also wipes', () async {
    final api = client((_) async => json(401, {'code': 'device_revoked'}));

    await expectLater(api.get('/api/v1/auth/me'), throwsA(isA<DeviceRevokedException>()));
    expect(revoked, 1);
  });

  test('concurrent requests share one refresh', () async {
    var refreshes = 0;
    final api = client((request) async {
      if (request.url.path == '/api/v1/auth/refresh') {
        refreshes++;
        await Future<void>.delayed(const Duration(milliseconds: 20));
        return json(200, {'access_token': 'a', 'expires_in': 900, 'refresh_token': 'r$refreshes'});
      }
      return json(200, {'ok': true});
    });

    await Future.wait([api.get('/a'), api.get('/b'), api.get('/c')]);

    expect(refreshes, 1);
  });

  test('connection errors become NetworkException', () async {
    final api = client((_) async => throw http.ClientException('no route'))
      ..setAccessToken('a', 900);

    await expectLater(api.get('/x'), throwsA(isA<NetworkException>()));
    expect(revoked, 0);
  });

  test('server errors carry the code', () async {
    final api = client((_) async => json(409, {'code': 'version_conflict'}))
      ..setAccessToken('a', 900);

    await expectLater(
      api.patch('/x', body: {}),
      throwsA(isA<ApiException>().having((e) => e.code, 'code', 'version_conflict')),
    );
  });

  test('a language switch keeps the refresh token that rotated meanwhile', () async {
    await tokens.updateRefreshToken('r2');
    final stored = (await tokens.read())!;

    await tokens.updateSession(stored.session.withUser(stored.session.user.withLanguage('pl')));

    final after = (await tokens.read())!;
    expect(after.session.user.language, 'pl');
    expect(after.refreshToken, 'r2');
  });
}

final _server = Uri.parse('https://schlagkartei.test');
