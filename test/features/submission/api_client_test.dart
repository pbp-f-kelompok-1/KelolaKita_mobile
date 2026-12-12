import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:kelolakita_mobile/features/account/account_transport.dart';
import 'package:kelolakita_mobile/features/account/session_store.dart';
import 'package:kelolakita_mobile/features/submission/services/api_client.dart';

import 'multipart_test_utils.dart';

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
        Uri.parse('https://example.test/api/v1/pengajuan/'),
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
        Uri.parse('https://example.test/api/v1/pengajuan/'),
      );
      expect(capturedRequest?.headers['authorization'], 'Token secret-key');
      expect(jsonDecode(capturedRequest!.body), payload);
    });

    test('session POST sends multipart with Django session and CSRF', () async {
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
        Uri.parse('https://example.test/api/v1/pengajuan/'),
      );
      expect(submissionRequest?.headers['x-csrftoken'], 'masked-csrf');
      expect(
        submissionRequest?.headers['cookie'],
        contains('sessionid=session-cookie'),
      );
      expect(submissionRequest?.headers.containsKey('authorization'), isFalse);
      expect(
        submissionRequest?.headers['content-type'],
        startsWith('multipart/form-data; boundary='),
      );
      expect(multipartFields(submissionRequest!), {'nama_barang': 'Buku'});
      expect(
        multipartParts(submissionRequest!).where((p) => p.filename != null),
        isEmpty,
      );
    });

    test('session POST with photo sends it as the foto file part', () async {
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
        data: {
          'nama_barang': 'Meja',
          'kategori_barang': 'Furnitur rumah',
          'catatan_tambahan': null,
        },
        imageBytes: Uint8List.fromList([0xff, 0xd8, 0x00, 0x7f, 0xff, 0xd9]),
        imageName: 'meja.jpg',
      );

      expect(response.statusCode, 201);
      expect(submissionRequest?.headers['x-csrftoken'], 'masked-csrf');
      expect(
        submissionRequest?.headers['cookie'],
        contains('sessionid=session-cookie'),
      );
      // Nilai null tidak dikirim: multipart tidak punya konsep null.
      expect(multipartFields(submissionRequest!), {
        'nama_barang': 'Meja',
        'kategori_barang': 'Furnitur rumah',
      });
      final files = multipartParts(submissionRequest!)
          .where((p) => p.filename != null)
          .toList();
      expect(files, hasLength(1));
      expect(files.single.name, 'foto');
      expect(files.single.filename, 'meja.jpg');
      expect(latin1.encode(files.single.body), [
        0xff,
        0xd8,
        0x00,
        0x7f,
        0xff,
        0xd9,
      ]);
    });

    test('session PATCH and DELETE address the selected submission', () async {
      final submissionRequests = <http.Request>[];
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
          submissionRequests.add(request);
          return request.method == 'PATCH'
              ? http.Response('{}', 200)
              : http.Response('', 204);
        }),
      );
      final client = ApiClient(baseUrl: 'https://example.test');
      addTearDown(transport.close);
      addTearDown(client.close);

      final patchResponse = await client.patchPenangananWithSession(
        transport: transport,
        id: '36a6c132-7bee-42a4-97a3-84783e4f3f11',
        data: {'nama_barang': 'Meja baru'},
      );
      final deleteResponse = await client.deletePenangananWithSession(
        transport: transport,
        id: '36a6c132-7bee-42a4-97a3-84783e4f3f11',
      );

      expect(patchResponse.statusCode, 200);
      expect(deleteResponse.statusCode, 204);
      expect(submissionRequests.map((request) => request.method), [
        'PATCH',
        'DELETE',
      ]);
      expect(
        submissionRequests.first.url.path,
        '/api/v1/pengajuan/36a6c132-7bee-42a4-97a3-84783e4f3f11/',
      );
      expect(submissionRequests.first.headers['x-csrftoken'], 'masked-csrf');
      expect(
        submissionRequests.first.headers['cookie'],
        contains('sessionid='),
      );
      expect(jsonDecode(submissionRequests.first.body), {
        'nama_barang': 'Meja baru',
      });
    });
  });
}
