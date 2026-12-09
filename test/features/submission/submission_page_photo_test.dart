import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:kelolakita_mobile/features/account/account_api.dart';
import 'package:kelolakita_mobile/features/account/account_controller.dart';
import 'package:kelolakita_mobile/features/account/session_store.dart';
import 'package:kelolakita_mobile/features/submission/submission_page.dart';

// PNG 1x1 yang valid.
final _png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==',
);

class _MemorySessionStore implements SessionStore {
  final values = <String, String>{};

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async => values[key] = value;

  @override
  Future<void> delete(String key) async => values.remove(key);
}

bool _hasSession(http.Request r) =>
    (r.headers['Cookie'] ?? '').contains('sessionid=session-cookie');

http.Response _login() => http.Response(
  jsonEncode({
    'account': {
      'id': 42,
      'username': 'rayna',
      'first_name': 'Rayna',
      'last_name': 'Kayla',
      'email': 'rayna@example.com',
      'full_name': 'Rayna Kayla',
      'is_active': true,
      'profile': {
        'role': 'user',
        'phone_number': '',
        'address': 'Depok',
        'avatar_url': '',
        'updated_at': '2026-12-05T10:30:00+07:00',
      },
    },
    'csrf_token': 'fresh-csrf',
  }),
  200,
  headers: {
    'set-cookie': 'csrftoken=csrf-cookie; Path=/, sessionid=session-cookie; Max-Age=3600; HttpOnly; Path=/',
  },
);

void main() {
  testWidgets('shows the item photo fetched with the Django session', (
    tester,
  ) async {
    final requested = <String>[];
    final api = AccountApi(
      baseUrl: 'http://localhost:8000',
      store: _MemorySessionStore(),
      client: MockClient((request) async {
        final path = request.url.path;
        if (path == '/api/v1/accounts/csrf/') {
          return http.Response(
            jsonEncode({'csrf_token': 'masked-csrf'}),
            200,
            headers: {'set-cookie': 'csrftoken=csrf-cookie; Path=/'},
          );
        }
        if (path == '/api/v1/accounts/login/') return _login();
        requested.add(path);
        // Seperti Django: tanpa sesi daftar 403 dan foto 404.
        if (path == '/api/v1/pengajuan/') {
          if (!_hasSession(request)) return http.Response('{}', 403);
          return http.Response(
            jsonEncode([
              {
                'id': 'abc',
                'nama_barang': 'Meja belajar',
                'kategori_barang': 'Perabot',
                'kondisi_barang': 'Baik',
                'kategori_penanganan': 'Reuse',
                'foto_barang': [
                  {
                    'id': 1,
                    'gambar': 'http://localhost:8000/media/static/img/meja.png',
                  },
                ],
              },
            ]),
            200,
          );
        }
        if (path == '/media/static/img/meja.png') {
          if (!_hasSession(request)) return http.Response('', 404);
          return http.Response.bytes(_png, 200);
        }
        return http.Response('{}', 200);
      }),
    );
    final controller = AccountController(api);
    addTearDown(controller.dispose);
    await controller.initialize();
    expect(await controller.login('rayna', 'password'), isTrue);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: SubmissionPage(accountController: controller)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Meja belajar'), findsOneWidget);
    expect(requested, contains('/media/static/img/meja.png'));
    final image = tester.widget<Image>(find.byType(Image));
    expect(image.image, isA<MemoryImage>());
    expect(find.byIcon(Icons.inventory_2_outlined), findsNothing);
  });
}
