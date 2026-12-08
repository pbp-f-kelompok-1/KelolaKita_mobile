import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kelolakita_mobile/features/schedule/schedule_models.dart';
import 'package:kelolakita_mobile/features/schedule/schedule_page.dart';

import 'schedule_test_data.dart';

const _bookJson = {
  'id': '33333333-3333-3333-3333-333333333333',
  'nama_barang': 'Buku pelajaran',
  'kategori_barang': 'Kertas',
  'kondisi_barang': 'Layak pakai',
  'kategori_penanganan': 'Reuse',
};

Future<void> _pumpPage(WidgetTester tester, FakeScheduleRepository repo) async {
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

FakeScheduleRepository _twoItems({List<Schedule> schedules = const []}) =>
    FakeScheduleRepository(
      schedules: List.of(schedules),
      options: ScheduleOptions.fromJson(
        optionsJson(barang: const [itemJson, _bookJson]),
      ),
    );

void main() {
  testWidgets('barang dipilih dulu sebelum form jadwal', (tester) async {
    final repo = _twoItems();
    await _pumpPage(tester, repo);

    await tester.tap(find.text('Buat jadwal setoran'));
    await tester.pumpAndSettle();

    expect(find.text('Pilih barang'), findsOneWidget);
    expect(
      find.text('Langkah 1 dari 2 · Barang yang disetor.'),
      findsOneWidget,
    );
    expect(find.text('Buat jadwal'), findsNothing);

    // Lebih dari satu barang: belum ada yang dipilih otomatis.
    await tester.tap(find.text('Lanjut isi jadwal'));
    await tester.pumpAndSettle();
    expect(
      find.text('Pilih minimal satu barang untuk dijadwalkan.'),
      findsOneWidget,
    );
    expect(find.text('Buat jadwal'), findsNothing);

    await tester.tap(find.text('Buku pelajaran'));
    await tester.pumpAndSettle();
    expect(find.text('Dipilih · Reuse'), findsOneWidget);
    await tester.tap(find.text('Lanjut isi jadwal (1 barang)'));
    await tester.pumpAndSettle();

    expect(find.text('Buat jadwal'), findsOneWidget);
    expect(
      find.text('Langkah 2 dari 2 · Lokasi dan waktu setoran.'),
      findsOneWidget,
    );
    expect(find.text('Barang yang disetor (1)'), findsOneWidget);
    expect(find.text('Buku pelajaran'), findsOneWidget);
    expect(find.text('Botol plastik'), findsNothing);

    // Kembali ke langkah 1 tanpa kehilangan pilihan.
    await tester.tap(find.text('Ubah pilihan barang'));
    await tester.pumpAndSettle();
    expect(find.text('Pilih barang'), findsOneWidget);
    await tester.tap(find.text('Botol plastik'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lanjut isi jadwal (2 barang)'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).at(0), 'Jl. Kenanga 1');
    await tester.enterText(find.byType(TextField).at(1), 'Budi');
    await tester.enterText(find.byType(TextField).at(2), '08123456789');
    await tester.tap(find.text('Konfirmasi jadwal'));
    await tester.pumpAndSettle();

    // Urutan mengikuti daftar barang, bukan urutan ketukan.
    expect(repo.created.single.itemIds, [itemJson['id'], _bookJson['id']]);
    expect(find.text('Jadwal setoran'), findsOneWidget);
    expect(find.text('Pilih barang'), findsNothing);
    expect(find.text('Jadwal setoran berhasil dikonfirmasi.'), findsOneWidget);
  });

  testWidgets('tanpa barang siap disetor tombol lanjut nonaktif', (
    tester,
  ) async {
    final repo = FakeScheduleRepository(
      options: ScheduleOptions.fromJson(optionsJson(barang: const [])),
    );
    await _pumpPage(tester, repo);

    await tester.tap(find.text('Buat jadwal setoran'));
    await tester.pumpAndSettle();

    expect(find.text('Belum ada barang siap disetor'), findsOneWidget);
    await tester.tap(find.text('Lanjut isi jadwal'));
    await tester.pumpAndSettle();
    expect(find.text('Buat jadwal'), findsNothing);
  });

  testWidgets('ubah jadwal memulai dari barang yang sudah dijadwalkan', (
    tester,
  ) async {
    final repo = _twoItems(schedules: [Schedule.fromJson(scheduleJson())]);
    await _pumpPage(tester, repo);

    await tester.tap(find.text('Bank Sampah Melati'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ubah jadwal'));
    await tester.pumpAndSettle();

    expect(find.text('Ubah barang'), findsOneWidget);
    expect(find.text('Dipilih · Recycle'), findsOneWidget);
    expect(find.text('Ketuk untuk memilih · Reuse'), findsOneWidget);

    await tester.tap(find.text('Lanjut isi jadwal (1 barang)'));
    await tester.pumpAndSettle();
    expect(find.text('Ubah jadwal'), findsOneWidget);
    expect(find.text('Simpan perubahan'), findsOneWidget);
  });
}
