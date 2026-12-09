import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kelolakita_mobile/features/schedule/schedule_api.dart';
import 'package:kelolakita_mobile/features/schedule/schedule_models.dart';
import 'package:kelolakita_mobile/features/schedule/schedule_page.dart';
import 'package:kelolakita_mobile/main.dart';

import 'schedule_test_data.dart';

Future<void> _pumpPage(WidgetTester tester, FakeScheduleRepository repo) async {
  // Lebar sesuai frame Figma (390); tinggi dilebihkan agar seluruh isi
  // ListView yang lazy ikut dibangun dan bisa dicari tanpa menggulir.
  tester.view.physicalSize = const Size(390, 1800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(body: SchedulePage(repository: repo)),
    ),
  );
  await tester.pumpAndSettle();
}

Schedule _schedule(Map<String, dynamic> json) => Schedule.fromJson(json);

void main() {
  testWidgets('tab Jadwal tampil dan menjelaskan bila server belum diatur', (
    tester,
  ) async {
    await tester.pumpWidget(const KelolaKitaApp());
    await tester.tap(find.text('Jadwal'));
    await tester.pumpAndSettle();

    expect(find.text('Jadwal setoran'), findsOneWidget);
    expect(find.textContaining('API_BASE_URL'), findsOneWidget);
    expect(find.text('Coba lagi'), findsOneWidget);
  });

  testWidgets('daftar menampilkan jadwal berikutnya dan riwayat', (
    tester,
  ) async {
    final repo = FakeScheduleRepository(
      schedules: [
        _schedule(scheduleJson(id: 2, tanggal: '2026-11-25', sesi: 'siang')),
        _schedule(scheduleJson(id: 1, tanggal: '2026-11-21')),
        _schedule(
          scheduleJson(id: 3, tanggal: '2026-11-14', status: 'selesai'),
        ),
      ],
    );
    await _pumpPage(tester, repo);

    expect(find.text('Jadwal berikutnya'), findsOneWidget);
    expect(find.text('21 November'), findsOneWidget);
    expect(find.text('Sabtu · 08.00–11.30'), findsOneWidget);
    expect(find.text('1 barang siap disetor'), findsOneWidget);
    expect(find.text('Jadwal mendatang lainnya'), findsOneWidget);

    await tester.tap(find.text('Riwayat setoran'));
    await tester.pumpAndSettle();

    expect(find.text('Langkah kecil yang sudah selesai.'), findsOneWidget);
    expect(find.text('November 2026'), findsOneWidget);
    expect(find.text('14 Nov · Bank Sampah Melati'), findsOneWidget);

    await tester.tap(find.text('Lihat jadwal mendatang'));
    await tester.pumpAndSettle();
    expect(find.text('Jadwal berikutnya'), findsOneWidget);
  });

  testWidgets('tanpa sesi login halaman mengajak masuk', (tester) async {
    final repo = FakeScheduleRepository(
      listError: const ScheduleException(
        'Masuk ke akun KelolaKita untuk melihat dan membuat jadwal setoran.',
        code: 'authentication_required',
      ),
    );
    await _pumpPage(tester, repo);

    expect(find.text('Masuk dulu, yuk.'), findsOneWidget);
    expect(find.textContaining('Masuk ke akun KelolaKita'), findsOneWidget);
  });

  testWidgets('form membuat jadwal antar sendiri', (tester) async {
    final repo = FakeScheduleRepository();
    await _pumpPage(tester, repo);
    expect(find.text('Pilih waktu setoran.'), findsOneWidget);

    await tester.tap(find.text('Buat jadwal setoran'));
    await tester.pumpAndSettle();
    // Langkah 1: satu-satunya barang langsung terpilih.
    expect(find.text('Pilih barang'), findsOneWidget);
    expect(find.text('Dipilih · Recycle'), findsOneWidget);
    await tester.tap(find.text('Lanjut isi jadwal (1 barang)'));
    await tester.pumpAndSettle();

    // Langkah 2: tanggal pertama yang masih punya slot (21 Nov) dan sesi
    // yang tersedia (siang) dipilih otomatis.
    expect(find.text('Buat jadwal'), findsOneWidget);
    expect(find.text('Barang yang disetor'), findsOneWidget);
    expect(find.text('1 barang akan disetor'), findsOneWidget);
    expect(find.text('Botol plastik'), findsOneWidget);
    expect(find.text('1 Recycle'), findsOneWidget);
    expect(find.text('Sabtu, 21 November 2026'), findsOneWidget);
    expect(find.text('Siang · 13.00–16.30'), findsOneWidget);

    await tester.tap(find.text('Konfirmasi jadwal'));
    await tester.pumpAndSettle();
    expect(find.text('Alamat penjemputan wajib diisi.'), findsOneWidget);
    expect(repo.created, isEmpty);

    await tester.tap(find.text('Dijemput kurir'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Antar sendiri').last);
    await tester.pumpAndSettle();
    expect(find.text('Bank Sampah Melati'), findsOneWidget);

    await tester.enterText(find.byType(TextField).at(0), 'Budi');
    await tester.enterText(find.byType(TextField).at(1), '08123456789');
    await tester.tap(find.text('Konfirmasi jadwal'));
    await tester.pumpAndSettle();

    final draft = repo.created.single;
    expect(draft.method, 'titik');
    expect(draft.date, '2026-11-21');
    expect(draft.session, 'siang');
    expect(draft.locationId, locationJson['id']);
    expect(draft.toJson()['alamat_penjemputan'], '');
    expect(find.text('Jadwal setoran berhasil dikonfirmasi.'), findsOneWidget);
  });

  testWidgets('form menampilkan error server per field', (tester) async {
    final repo = FakeScheduleRepository()
      ..createError = const ScheduleException(
        'Periksa kembali isian jadwal.',
        code: 'validation_error',
        fieldErrors: {
          'nomor_hp': ['Gunakan format nomor HP Indonesia.'],
        },
      );
    await _pumpPage(tester, repo);
    await tester.tap(find.text('Buat jadwal setoran'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lanjut isi jadwal (1 barang)'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).at(0), 'Jl. Kenanga 1');
    await tester.enterText(find.byType(TextField).at(1), 'Budi');
    await tester.enterText(find.byType(TextField).at(2), '0712');
    await tester.tap(find.text('Konfirmasi jadwal'));
    await tester.pumpAndSettle();

    expect(find.text('Gunakan format nomor HP Indonesia.'), findsOneWidget);
    expect(find.text('Buat jadwal'), findsOneWidget);
  });

  testWidgets('detail membatalkan jadwal setelah konfirmasi', (tester) async {
    final repo = FakeScheduleRepository(schedules: [_schedule(scheduleJson())]);
    await _pumpPage(tester, repo);

    await tester.tap(find.text('Bank Sampah Melati'));
    await tester.pumpAndSettle();
    expect(find.text('Detail jadwal'), findsOneWidget);
    expect(find.text('JDW-0021 · Dikonfirmasi'), findsOneWidget);
    expect(find.text('Jadwal dikonfirmasi'), findsOneWidget);
    expect(find.text('Ubah jadwal'), findsOneWidget);

    await tester.tap(find.text('Batalkan jadwal'));
    await tester.pumpAndSettle();
    expect(find.text('Batalkan jadwal?'), findsOneWidget);
    await tester.tap(find.text('Kembali'));
    await tester.pumpAndSettle();
    expect(repo.cancelled, isEmpty);

    await tester.tap(find.text('Batalkan jadwal'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Batalkan jadwal').last);
    await tester.pumpAndSettle();

    expect(repo.cancelled, [21]);
    expect(find.text('Jadwal setoran'), findsOneWidget);
    expect(find.text('Pilih waktu setoran.'), findsOneWidget);
  });

  testWidgets('jadwal terkunci tidak bisa diubah atau dibatalkan', (
    tester,
  ) async {
    final repo = FakeScheduleRepository(
      schedules: [_schedule(scheduleJson(status: 'terkunci'))],
    );
    await _pumpPage(tester, repo);
    await tester.tap(find.text('Bank Sampah Melati'));
    await tester.pumpAndSettle();

    expect(find.text('JDW-0021 · Terkunci'), findsOneWidget);
    expect(find.text('Batalkan jadwal'), findsNothing);
    expect(find.text('Ubah jadwal'), findsNothing);
    expect(find.textContaining('kurang dari 12 jam'), findsOneWidget);
  });
}
