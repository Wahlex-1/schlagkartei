import 'package:flutter_test/flutter_test.dart';
import 'package:schlagkartei/auth/enroll_link.dart';

void main() {
  const token = 'abcdefghijklmnopqrstuvwxyz012345';

  test('parses the link from the QR code', () {
    final link = EnrollLink.tryParse(
      'schlagkartei://enroll?server=https%3A%2F%2Fapi.example.de&token=$token',
    );

    expect(link, isNotNull);
    expect(link!.server, Uri.parse('https://api.example.de'));
    expect(link.token, token);
  });

  test('rejects other schemes, missing parts and short tokens', () {
    for (final raw in [
      null,
      '',
      'https://example.de',
      'schlagkartei://other?server=https://x.de&token=$token',
      'schlagkartei://enroll?token=$token',
      'schlagkartei://enroll?server=https://x.de&token=short',
      'schlagkartei://enroll?server=ftp://x.de&token=$token',
    ]) {
      expect(EnrollLink.tryParse(raw), isNull, reason: raw);
    }
  });

  test('plain http only when explicitly allowed', () {
    const raw = 'schlagkartei://enroll?server=http://192.168.1.10:8000&token=$token';

    expect(EnrollLink.tryParse(raw), isNull);
    expect(EnrollLink.tryParse(raw, allowHttp: true), isNotNull);
  });

  test('a build for one server only takes its codes', () {
    final link = EnrollLink.tryParse(
      'schlagkartei://enroll?server=https%3A%2F%2Fapi.example.de%2F&token=$token',
    )!;

    expect(link.isFor(null), isTrue);
    expect(link.isFor(Uri.parse('https://api.example.de')), isTrue);
    expect(link.isFor(Uri.parse('https://other.example.de')), isFalse);
    expect(link.isFor(Uri.parse('http://api.example.de')), isFalse);
  });

  test('shows the server by its host, with an unusual port', () {
    final plain = EnrollLink.tryParse(
      'schlagkartei://enroll?server=https://api.example.de&token=$token',
    );
    final port = EnrollLink.tryParse(
      'schlagkartei://enroll?server=http://192.168.1.10:8000&token=$token',
      allowHttp: true,
    );

    expect(plain!.serverLabel, 'api.example.de');
    expect(port!.serverLabel, '192.168.1.10:8000');
  });
}
