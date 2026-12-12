import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:kelolakita_mobile/features/account/account_api.dart';
import 'package:kelolakita_mobile/features/account/account_controller.dart';
import 'package:kelolakita_mobile/features/account/session_store.dart';
import 'package:kelolakita_mobile/features/submission/submission_confirm.dart';
import 'package:kelolakita_mobile/features/submission/submission_success.dart';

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

Map<String, dynamic> _accountResponse() => {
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
};

Future<AccountController> _authenticatedController({
  required int submissionStatus,
  required void Function(http.Request request) onSubmission,
}) async {
  final api = AccountApi(
    baseUrl: 'http://localhost:8000',
    store: _MemorySessionStore(),
    client: MockClient((request) async {
      if (request.url.path == '/api/v1/accounts/csrf/') {
        return http.Response(
          jsonEncode({'csrf_token': 'masked-csrf'}),
          200,
          headers: {'set-cookie': 'csrftoken=csrf-cookie; Path=/'},
        );
      }
      if (request.url.path == '/api/v1/accounts/login/') {
        return http.Response(
          jsonEncode({..._accountResponse(), 'csrf_token': 'fresh-csrf'}),
          200,
          headers: {
            'set-cookie': 'csrftoken=csrf-cookie; Path=/, sessionid=session-cookie; Max-Age=3600; HttpOnly; Path=/',
          },
        );
      }
      if (request.url.path == '/api/v1/pengajuan/') {
        onSubmission(request);
        return http.Response(
          submissionStatus == 201
              ? jsonEncode({'id': 10, 'nama_barang': 'Buku'})
              : jsonEncode({'detail': 'Layanan sedang bermasalah.'}),
          submissionStatus,
        );
      }
      return http.Response('{}', 200);
    }),
  );
  final controller = AccountController(api);
  await controller.initialize();
  final loggedIn = await controller.login('rayna', 'password');
  if (!loggedIn) throw StateError('Test account failed to log in.');
  return controller;
}

Future<AccountController> _guestController({
  void Function(http.Request request)? onRequest,
}) async {
  final controller = AccountController(
    AccountApi(
      baseUrl: 'http://localhost:8000',
      store: _MemorySessionStore(),
      client: MockClient((request) async {
        onRequest?.call(request);
        return http.Response('{}', 500);
      }),
    ),
  );
  await controller.initialize();
  return controller;
}

void main() {
  testWidgets('requires login before sending for a guest session', (
    tester,
  ) async {
    var submissionSent = false;
    final controller = await _guestController(
      onRequest: (request) {
        if (request.url.path == '/api/v1/pengajuan/') submissionSent = true;
      },
    );
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: SubmissionConfirm(
          itemName: 'Buku',
          category: 'Pakaian',
          condition: 'Layak pakai',
          description: 'Kondisi baik',
          accountController: controller,
        ),
      ),
    );
    await tester.tap(find.text('Kirim pengajuan'));
    await tester.pumpAndSettle();

    expect(find.text('Masuk'), findsWidgets);
    expect(submissionSent, isFalse);
  });

  testWidgets('submits with the Django session and opens success on 2xx', (
    tester,
  ) async {
    http.Request? submissionRequest;
    final controller = await _authenticatedController(
      submissionStatus: 201,
      onSubmission: (request) => submissionRequest = request,
    );
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: SubmissionConfirm(
          itemName: 'Buku',
          category: 'Pakaian',
          condition: 'Layak pakai',
          description: 'Kondisi baik',
          accountController: controller,
        ),
      ),
    );
    await tester.tap(find.text('Kirim pengajuan'));
    await tester.pumpAndSettle();

    expect(find.byType(SubmissionSuccess), findsOneWidget);
    expect(submissionRequest?.headers['x-csrftoken'], 'fresh-csrf');
    expect(
      submissionRequest?.headers['cookie'],
      contains('sessionid=session-cookie'),
    );
    expect(submissionRequest?.headers.containsKey('authorization'), isFalse);
    expect(multipartFields(submissionRequest!), {
      'nama_barang': 'Buku',
      'kategori_barang': 'Pakaian',
      'kondisi_barang': 'Layak pakai',
      'catatan_tambahan': 'Kondisi baik',
    });
  });

  testWidgets('empty optional notes show a neutral label, not sample text', (
    tester,
  ) async {
    http.Request? submissionRequest;
    final controller = await _authenticatedController(
      submissionStatus: 201,
      onSubmission: (request) => submissionRequest = request,
    );
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: SubmissionConfirm(
          itemName: 'Buku',
          category: 'Pakaian',
          condition: 'Layak pakai',
          description: '',
          accountController: controller,
        ),
      ),
    );

    expect(find.text('Tidak ada catatan tambahan.'), findsOneWidget);
    expect(find.textContaining('Meja kayu kokoh'), findsNothing);

    await tester.tap(find.text('Kirim pengajuan'));
    await tester.pumpAndSettle();

    expect(find.byType(SubmissionSuccess), findsOneWidget);
    expect(multipartFields(submissionRequest!)['catatan_tambahan'], '');
  });

  testWidgets('shows an error and stays on confirmation when request fails', (
    tester,
  ) async {
    final controller = await _authenticatedController(
      submissionStatus: 500,
      onSubmission: (_) {},
    );
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: SubmissionConfirm(
          itemName: 'Buku',
          category: 'Pakaian',
          condition: 'Layak pakai',
          description: 'Kondisi baik',
          accountController: controller,
        ),
      ),
    );
    await tester.tap(find.text('Kirim pengajuan'));
    await tester.pumpAndSettle();

    expect(find.byType(SubmissionSuccess), findsNothing);
    expect(find.text('Layanan sedang bermasalah.'), findsOneWidget);
  });

  testWidgets('revalidates the session after a 401 and does not succeed', (
    tester,
  ) async {
    final controller = await _authenticatedController(
      submissionStatus: 401,
      onSubmission: (_) {},
    );
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: SubmissionConfirm(
          itemName: 'Buku',
          category: 'Pakaian',
          condition: 'Layak pakai',
          description: 'Kondisi baik',
          accountController: controller,
        ),
      ),
    );
    await tester.tap(find.text('Kirim pengajuan'));
    await tester.pumpAndSettle();

    expect(find.byType(SubmissionSuccess), findsNothing);
    expect(controller.authStatus, AuthStatus.unavailable);
    expect(
      find.textContaining('Sesi akun belum dapat diverifikasi'),
      findsOneWidget,
    );
  });
}
