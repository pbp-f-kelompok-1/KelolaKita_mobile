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

const _ids = {'rayna': 1, 'budi': 2};

/// Django palsu: daftar dan foto hanya milik pemilik sesi, anonim ditolak.
class _FakeDjango {
  final submissionRequests = <String>[];

  String? _owner(http.Request r) {
    final cookie = r.headers['Cookie'] ?? '';
    final match = RegExp(r'sessionid=sess-(\w+)').firstMatch(cookie);
    return match?.group(1);
  }

  Map<String, dynamic> _item(String owner) => {
    'id': 'id-$owner',
    'nama_barang': 'Barang $owner',
    'kategori_barang': 'Perabot',
    'kondisi_barang': 'Baik',
    'kategori_penanganan': 'Menunggu',
    'foto_barang': [
      {'id': _ids[owner], 'gambar': 'http://localhost:8000/media/$owner.png'},
    ],
  };

  Future<http.Response> handle(http.Request request) async {
    final path = request.url.path;
    final owner = _owner(request);
    switch (path) {
      case '/api/v1/accounts/csrf/':
        return http.Response(
          jsonEncode({'csrf_token': 'masked-csrf'}),
          200,
          headers: {'set-cookie': 'csrftoken=csrf-cookie; Path=/'},
        );
      case '/api/v1/accounts/login/':
        final name =
            (jsonDecode(request.body) as Map<String, dynamic>)['username']
                as String;
        return http.Response(
          jsonEncode({
            'account': {
              'id': _ids[name],
              'username': name,
              'first_name': name,
              'last_name': 'Uji',
              'email': '$name@example.com',
              'full_name': '$name Uji',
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
            'set-cookie':
                'csrftoken=csrf-cookie; Path=/, sessionid=sess-$name; Max-Age=3600; HttpOnly; Path=/',
          },
        );
      case '/api/v1/accounts/logout/':
        return http.Response('', 204);
      case '/api/v1/pengajuan/':
        submissionRequests.add(owner ?? 'anonim');
        if (owner == null) return http.Response('{}', 403);
        return http.Response(jsonEncode([_item(owner)]), 200);
    }
    final photo = RegExp(r'^/media/(\w+)\.png$').firstMatch(path);
    if (photo != null) {
      return photo.group(1) == owner
          ? http.Response.bytes(_png, 200)
          : http.Response('', 404);
    }
    return http.Response('{}', 200);
  }
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 5; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  testWidgets(
    'guest is asked to sign in, then only sees the own account items',
    (tester) async {
      final server = _FakeDjango();
      final controller = AccountController(
        AccountApi(
          baseUrl: 'http://localhost:8000',
          store: _MemorySessionStore(),
          client: MockClient(server.handle),
        ),
      );
      addTearDown(controller.dispose);
      await controller.initialize();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: SubmissionPage(accountController: controller)),
        ),
      );
      await _settle(tester);

      // Tamu: pesan masuk, bukan error koneksi, dan tidak ada request anonim.
      expect(
        find.text('Masuk untuk melihat pengajuan barang Anda.'),
        findsOneWidget,
      );
      expect(find.text('Retry'), findsNothing);
      expect(server.submissionRequests, isEmpty);

      // Masuk sebagai rayna: daftar dimuat otomatis, hanya miliknya.
      expect(await controller.login('rayna', 'x'), isTrue);
      await _settle(tester);
      expect(find.text('Barang rayna'), findsOneWidget);
      expect(find.text('Barang budi'), findsNothing);
      expect(
        tester.widget<Image>(find.byType(Image)).image,
        isA<MemoryImage>(),
      );

      // Keluar: data akun sebelumnya hilang dari layar.
      expect(await controller.logout(), isTrue);
      await _settle(tester);
      expect(find.text('Barang rayna'), findsNothing);
      expect(find.byType(Image), findsNothing);
      expect(
        find.text('Masuk untuk melihat pengajuan barang Anda.'),
        findsOneWidget,
      );

      // Akun lain: hanya data dan foto budi.
      expect(await controller.login('budi', 'x'), isTrue);
      await _settle(tester);
      expect(find.text('Barang budi'), findsOneWidget);
      expect(find.text('Barang rayna'), findsNothing);
      expect(
        tester.widget<Image>(find.byType(Image)).image,
        isA<MemoryImage>(),
      );
      expect(server.submissionRequests, ['rayna', 'budi']);
    },
  );
}
