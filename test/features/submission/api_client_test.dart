import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:kelolakita_mobile/features/submission/services/api_client.dart';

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
  });
}
