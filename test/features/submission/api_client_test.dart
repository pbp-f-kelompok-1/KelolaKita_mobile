import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:kelolakita_mobile/features/account/account_transport.dart';
import 'package:kelolakita_mobile/features/account/session_store.dart';
import 'package:kelolakita_mobile/features/submission/services/api_client.dart';

class _MemorySessionStore implements SessionStore {
  final values = <String, String>{};

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async => values[key] = value;

  @override
  Future<void> delete(String key) async => values.remove(key);
}

void main() {
  group('ApiClient', () {
    test('GET penanganan calls the public endpoint without auth', () async {
      http.Request? capturedRequest;
      final client = ApiClient(
        baseUrl: 'https://example.test',
        client: MockClient((request) async {
          capturedRequest = request;
          return http.Response('{}', 200);
        }),
      );

      await client.getPenanganan();

      expect(capturedRequest?.method, 'GET');
      expect(
        capturedRequest?.url,
        Uri.parse('https://example.test/api/v1/penanganan/'),
      );
      expect(capturedRequest?.headers.containsKey('authorization'), isFalse);
    });

    test('POST penanganan sends JSON with token authentication', () async {
      http.Request? capturedRequest;
      final payload = {'barang': 'Buku'};
      final client = ApiClient(
        baseUrl: 'https://example.test',
        client: MockClient((request) async {
          capturedRequest = request;
          return http.Response('{}', 201);
        }),
      );

      await client.postPenanganan(token: 'secret-key', data: payload);

      expect(capturedRequest?.method, 'POST');
      expect(
        capturedRequest?.url,
        Uri.parse('https://example.test/api/v1/penanganan/'),
      );
      expect(capturedRequest?.headers['authorization'], 'Token secret-key');
      expect(jsonDecode(capturedRequest!.body), payload);
    });

    test('session POST sends Django session cookie and CSRF header', () async {
      http.Request? submissionRequest;
      final transport = AccountTransport(
        baseUrl: 'https://example.test',
        store: _MemorySessionStore(),
        client: MockClient((request) async {
          if (request.url.path == '/api/v1/accounts/csrf/') {
            return http.Response(
              jsonEncode({'csrf_token': 'masked-csrf'}),
              200,
              headers: {
                'set-cookie': 'csrftoken=csrf-cookie; Path=/, sessionid=session-cookie; Max-Age=3600; HttpOnly; Path=/',
              },
            );
          }
          submissionRequest = request;
          return http.Response('{}', 201);
        }),
      );
      final client = ApiClient(baseUrl: 'https://example.test');
      addTearDown(transport.close);
      addTearDown(client.close);

      final response = await client.postPenangananWithSession(
        transport: transport,
        data: {'nama_barang': 'Buku'},
      );

      expect(response.statusCode, 201);
      expect(submissionRequest?.method, 'POST');
      expect(
        submissionRequest?.url,
        Uri.parse('https://example.test/api/v1/penanganan/'),
      );
      expect(submissionRequest?.headers['x-csrftoken'], 'masked-csrf');
      expect(
        submissionRequest?.headers['cookie'],
        contains('sessionid=session-cookie'),
      );
      expect(submissionRequest?.headers.containsKey('authorization'), isFalse);
      expect(jsonDecode(submissionRequest!.body), {'nama_barang': 'Buku'});
    });
  });
}
