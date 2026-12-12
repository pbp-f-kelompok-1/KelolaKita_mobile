import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:kelolakita_mobile/features/account/account_api.dart';
import 'package:kelolakita_mobile/features/account/account_controller.dart';
import 'package:kelolakita_mobile/features/account/session_store.dart';
import 'package:kelolakita_mobile/features/submission/submission_evaluation.dart';
import 'package:kelolakita_mobile/features/submission/submission_page.dart';

class _MemorySessionStore implements SessionStore {
  final values = <String, String>{};

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async => values[key] = value;

  @override
  Future<void> delete(String key) async => values.remove(key);
}

const _submissionId = '36a6c132-7bee-42a4-97a3-84783e4f3f11';

/// Django palsu dengan satu pengajuan dan akun ber-role [role].
class _FakeDjango {
  _FakeDjango(this.role);

  final String role;
  final patches = <http.Request>[];
  var status = 'Menunggu';

  Future<http.Response> handle(http.Request request) async {
    switch (request.url.path) {
      case '/api/v1/accounts/csrf/':
        return http.Response(
          jsonEncode({'csrf_token': 'masked-csrf'}),
          200,
          headers: {'set-cookie': 'csrftoken=csrf-cookie; Path=/'},
        );
      case '/api/v1/accounts/login/':
        return http.Response(
          jsonEncode({
            'account': {
              'id': 7,
              'username': 'akun',
              'first_name': 'Akun',
              'last_name': 'Uji',
              'email': 'akun@example.com',
              'full_name': 'Akun Uji',
              'is_active': true,
              'profile': {
                'role': role,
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
            'set-cookie': 'csrftoken=csrf-cookie; Path=/, sessionid=sess; Max-Age=3600; HttpOnly; Path=/',
          },
        );
      case '/api/v1/pengajuan/':
        return http.Response(
          jsonEncode([
            {
              'id': _submissionId,
              'nama_barang': 'Kursi Kayu',
              'kategori_barang': 'Furnitur rumah',
              'kondisi_barang': 'Layak pakai',
              'kategori_penanganan': status,
              'foto_barang': <Object>[],
            },
          ]),
          200,
        );
      case '/api/v1/pengajuan/$_submissionId/':
        if (request.method == 'PATCH') {
          patches.add(request);
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          status = body['kategori_penanganan'] as String;
          return http.Response(jsonEncode(body), 200);
        }
    }
    return http.Response('{}', 200);
  }
}

Future<AccountController> _signedIn(_FakeDjango server) async {
  final controller = AccountController(
    AccountApi(
      baseUrl: 'http://localhost:8000',
      store: _MemorySessionStore(),
      client: MockClient(server.handle),
    ),
  );
  await controller.initialize();
  if (!await controller.login('akun', 'password')) {
    throw StateError('Test account failed to log in.');
  }
  return controller;
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 5; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  for (final role in ['user', 'partner']) {
    testWidgets('role $role does not see the Periksa button', (tester) async {
      final controller = await _signedIn(_FakeDjango(role));
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: SubmissionPage(accountController: controller)),
        ),
      );
      await _settle(tester);

      expect(find.text('Kursi Kayu'), findsOneWidget);
      expect(find.text('Periksa'), findsNothing);
    });
  }

  testWidgets('manager saves the evaluation and the list refreshes', (
    tester,
  ) async {
    final server = _FakeDjango('manager');
    final controller = await _signedIn(server);
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: SubmissionPage(accountController: controller)),
      ),
    );
    await _settle(tester);

    await tester.tap(find.text('Periksa'));
    await tester.pumpAndSettle();
    expect(find.byType(SubmissionEvaluation), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextField, 'Nama mitra atau lokasi penyaluran'),
      'Bank Sampah Depok',
    );
    await tester.enterText(
      find.widgetWithText(
        TextField,
        'Berikan alasan atau instruksi penanganan selanjutnya...',
      ),
      'Masih kokoh, salurkan ke mitra.',
    );
    await tester.ensureVisible(find.text('Simpan Hasil'));
    await tester.tap(find.text('Simpan Hasil'));
    await tester.pumpAndSettle();

    expect(find.byType(SubmissionEvaluation), findsNothing);
    expect(server.patches, hasLength(1));
    final patch = server.patches.single;
    expect(patch.headers['x-csrftoken'], 'fresh-csrf');
    expect(patch.headers['Cookie'], contains('sessionid=sess'));
    expect(jsonDecode(patch.body), {
      'kategori_penanganan': 'Reuse',
      'mitra_rekomendasi': 'Bank Sampah Depok',
      'rekomendasi_penanganan': 'Masih kokoh, salurkan ke mitra.',
    });
    // Daftar dimuat ulang dan menampilkan kategori baru.
    expect(find.text('Reuse'), findsOneWidget);
    expect(
      find.text('Hasil pemeriksaan "Kursi Kayu" disimpan.'),
      findsOneWidget,
    );
  });
}
