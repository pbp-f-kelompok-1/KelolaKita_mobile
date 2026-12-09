import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kelolakita_mobile/features/account/account_api.dart';
import 'package:kelolakita_mobile/features/account/account_controller.dart';
import 'package:kelolakita_mobile/features/account/account_profile.dart';
import 'package:kelolakita_mobile/features/schedule/schedule_api.dart';
import 'package:kelolakita_mobile/features/schedule/schedule_models.dart';
import 'package:kelolakita_mobile/features/schedule/schedule_page.dart';

import 'schedule_test_data.dart';

const _budi = AccountProfile(
  username: 'budi',
  firstName: 'Budi',
  lastName: 'Santoso',
  email: 'budi@example.com',
);

const _sari = AccountProfile(
  username: 'sari',
  firstName: 'Sari',
  lastName: 'Lestari',
  email: 'sari@example.com',
);

/// Akun palsu: hanya alur pulihkan/masuk/keluar yang dipakai tab Jadwal.
class _FakeAccountApi extends AccountApi {
  _FakeAccountApi({this.current}) : super(baseUrl: 'http://127.0.0.1:8765');

  AccountProfile? current;
  Completer<AccountProfile?>? pendingRestore;

  @override
  Future<AccountProfile?> restore() =>
      pendingRestore?.future ?? Future.value(current);

  @override
  Future<AccountProfile> login(
    String username,
    String password, {
    bool rememberMe = true,
  }) async => current = username == 'sari' ? _sari : _budi;

  @override
  Future<void> logout() async => current = null;

  @override
  Future<void> clearSession() async {}
}

Future<AccountController> _account(
  WidgetTester tester,
  _FakeAccountApi api,
) async {
  final controller = AccountController(api);
  addTearDown(controller.dispose);
  unawaited(controller.initialize());
  return controller;
}

Future<void> _pump(
  WidgetTester tester, {
  required FakeScheduleRepository repo,
  required AccountController account,
  VoidCallback? onOpenProfile,
  bool settle = true,
}) async {
  tester.view.physicalSize = const Size(390, 1800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: SchedulePage(
          repository: repo,
          accountController: account,
          onOpenProfile: onOpenProfile,
        ),
      ),
    ),
  );
  settle ? await tester.pumpAndSettle() : await tester.pump();
}

Schedule _schedule() => Schedule.fromJson(scheduleJson());

const _expiredError = ScheduleException(
  'Masuk ke akun KelolaKita untuk melihat dan membuat jadwal setoran.',
  code: 'authentication_required',
  statusCode: 403,
);

void main() {
  testWidgets('tamu melihat ajakan masuk tanpa meminta data jadwal', (
    tester,
  ) async {
    final repo = FakeScheduleRepository(schedules: [_schedule()]);
    var opened = 0;
    await _pump(
      tester,
      repo: repo,
      account: await _account(tester, _FakeAccountApi()),
      onOpenProfile: () => opened++,
    );

    expect(find.text('Masuk dulu, yuk.'), findsOneWidget);
    expect(find.text('Buat jadwal setoran'), findsNothing);
    expect(repo.listCalls, 0);

    await tester.tap(find.text('Buka profil'));
    expect(opened, 1);
  });

  testWidgets('menunggu pemulihan sesi sebelum memuat jadwal', (tester) async {
    final api = _FakeAccountApi()
      ..pendingRestore = Completer<AccountProfile?>();
    final repo = FakeScheduleRepository(schedules: [_schedule()]);
    final account = await _account(tester, api);
    // Belum settle karena indikator memuat masih berputar.
    await _pump(tester, repo: repo, account: account, settle: false);

    expect(find.text('Sebentar, kami ambil jadwal terbaru.'), findsOneWidget);
    expect(repo.listCalls, 0);

    api.pendingRestore!.complete(_budi);
    await tester.pumpAndSettle();

    expect(repo.listCalls, 1);
    expect(find.text('Jadwal berikutnya'), findsOneWidget);
  });

  testWidgets('keluar akun menyembunyikan jadwal milik akun sebelumnya', (
    tester,
  ) async {
    final repo = FakeScheduleRepository(schedules: [_schedule()]);
    final account = await _account(tester, _FakeAccountApi(current: _budi));
    await _pump(tester, repo: repo, account: account);

    expect(find.text('Jadwal berikutnya'), findsOneWidget);
    expect(repo.listCalls, 1);

    await account.logout();
    await tester.pumpAndSettle();

    expect(find.text('Jadwal berikutnya'), findsNothing);
    expect(find.text('Masuk dulu, yuk.'), findsOneWidget);
    expect(repo.listCalls, 1);

    await account.login('sari', 'rahasia');
    await tester.pumpAndSettle();

    expect(repo.listCalls, 2);
    expect(find.text('Jadwal berikutnya'), findsOneWidget);
  });

  testWidgets('sesi berakhir mengganti daftar dengan ajakan masuk kembali', (
    tester,
  ) async {
    final api = _FakeAccountApi(current: _budi);
    final repo = FakeScheduleRepository(schedules: [_schedule()]);
    final account = await _account(tester, api);
    await _pump(tester, repo: repo, account: account);
    expect(find.text('Jadwal berikutnya'), findsOneWidget);

    // Sama seperti transport saat Django membalas authentication_required.
    api.transport.onSessionExpired!.call();
    await tester.pumpAndSettle();

    expect(find.text('Sesi kamu berakhir.'), findsOneWidget);
    expect(find.text('Jadwal berikutnya'), findsNothing);
  });

  testWidgets('sesi berakhir saat membatalkan menutup detail', (tester) async {
    final api = _FakeAccountApi(current: _budi);
    final repo = FakeScheduleRepository(schedules: [_schedule()])
      ..cancelError = _expiredError;
    final account = await _account(tester, api);
    await _pump(tester, repo: repo, account: account);

    await tester.tap(find.text('Bank Sampah Melati'));
    await tester.pumpAndSettle();
    expect(find.text('Detail jadwal'), findsOneWidget);

    await tester.tap(find.text('Batalkan jadwal'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Batalkan jadwal').last);
    // Di aplikasi, transport juga mengabari controller.
    api.transport.onSessionExpired!.call();
    await tester.pumpAndSettle();

    expect(find.text('Detail jadwal'), findsNothing);
    expect(
      find.text('Sesi kamu berakhir. Masuk kembali untuk melanjutkan.'),
      findsOneWidget,
    );
    expect(find.text('Sesi kamu berakhir.'), findsOneWidget);
    expect(repo.cancelled, isEmpty);
  });
}
