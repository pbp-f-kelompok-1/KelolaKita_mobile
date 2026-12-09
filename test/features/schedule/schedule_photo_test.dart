import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kelolakita_mobile/features/schedule/schedule_models.dart';
import 'package:kelolakita_mobile/features/schedule/schedule_page.dart';

import 'schedule_test_data.dart';

const _photo = 'https://kelolakita.test/media/static/img/botol.gif';

const _withPhoto = {...itemJson, 'foto_url': _photo};
const _bookWithoutPhoto = {
  'id': '33333333-3333-3333-3333-333333333333',
  'nama_barang': 'Buku pelajaran',
  'kategori_barang': 'Kertas',
  'kondisi_barang': 'Layak pakai',
  'kategori_penanganan': 'Reuse',
  'foto_url': null,
};

Finder _networkImage(String url) => find.byWidgetPredicate(
  (widget) =>
      widget is Image &&
      widget.image is NetworkImage &&
      (widget.image as NetworkImage).url == url,
);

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

void main() {
  group('ScheduleItem.photoUrl', () {
    test('dibaca dari foto_url', () {
      final item = ScheduleItem.fromJson(_withPhoto);
      expect(item.photoUrl, _photo);
      expect(item.imageUrl, _photo);
    });

    test('null atau tidak dikirim server lama berarti tanpa foto', () {
      expect(ScheduleItem.fromJson(_bookWithoutPhoto).photoUrl, isNull);
      expect(ScheduleItem.fromJson(itemJson).photoUrl, isNull);
      expect(ScheduleItem.fromJson(itemJson).imageUrl, isNull);
    });

    test('tipe selain teks melanggar kontrak', () {
      expect(
        () => ScheduleItem.fromJson({...itemJson, 'foto_url': 5}),
        throwsFormatException,
      );
    });
  });

  group('normalizeScheduleImageUrl', () {
    const base = 'https://kelolakita.test';

    test('kosong atau hanya spasi menjadi null', () {
      expect(normalizeScheduleImageUrl(null, apiBase: base), isNull);
      expect(normalizeScheduleImageUrl('  ', apiBase: base), isNull);
    });

    test('path relatif dilengkapi origin API', () {
      expect(
        normalizeScheduleImageUrl('/media/a.gif', apiBase: base),
        'https://kelolakita.test/media/a.gif',
      );
      // Tanpa API_BASE_URL path relatif tidak bisa dimuat.
      expect(normalizeScheduleImageUrl('/media/a.gif', apiBase: ''), isNull);
    });

    test('http ke host API dinaikkan ke https', () {
      expect(
        normalizeScheduleImageUrl(
          'http://kelolakita.test/media/a.gif',
          apiBase: base,
        ),
        'https://kelolakita.test/media/a.gif',
      );
    });

    test('URL lain dibiarkan', () {
      expect(
        normalizeScheduleImageUrl(
          'http://127.0.0.1:8000/media/a.gif',
          apiBase: 'http://127.0.0.1:8000',
        ),
        'http://127.0.0.1:8000/media/a.gif',
      );
      expect(
        normalizeScheduleImageUrl('http://cdn.test/a.gif', apiBase: base),
        'http://cdn.test/a.gif',
      );
    });
  });

  testWidgets('halaman pilih barang menampilkan foto bila ada', (tester) async {
    final repo = FakeScheduleRepository(
      options: ScheduleOptions.fromJson(
        optionsJson(barang: const [_withPhoto, _bookWithoutPhoto]),
      ),
    );
    await _pumpPage(tester, repo);
    await tester.tap(find.text('Buat jadwal setoran'));
    await tester.pumpAndSettle();

    // Hanya barang berfoto yang memakai gambar; yang lain tetap berikon.
    expect(_networkImage(_photo), findsOneWidget);
    expect(find.byType(Image), findsOneWidget);
    expect(find.text('Botol plastik'), findsOneWidget);
    expect(find.text('Buku pelajaran'), findsOneWidget);
  });

  testWidgets('ringkasan di form memakai foto barang pertama', (tester) async {
    final repo = FakeScheduleRepository(
      options: ScheduleOptions.fromJson(
        optionsJson(barang: const [_withPhoto, _bookWithoutPhoto]),
      ),
    );
    await _pumpPage(tester, repo);
    await tester.tap(find.text('Buat jadwal setoran'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Botol plastik'));
    await tester.tap(find.text('Buku pelajaran'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lanjut isi jadwal (2 barang)'));
    await tester.pumpAndSettle();

    expect(find.text('2 barang akan disetor'), findsOneWidget);
    // Satu kartu ringkasan, jadi satu gambar saja.
    expect(_networkImage(_photo), findsOneWidget);
    expect(find.byType(Image), findsOneWidget);
  });

  testWidgets('detail jadwal menampilkan foto tiap barang', (tester) async {
    final repo = FakeScheduleRepository(
      schedules: [
        Schedule.fromJson(
          scheduleJson(barang: const [_withPhoto, _bookWithoutPhoto]),
        ),
      ],
    );
    await _pumpPage(tester, repo);
    await tester.tap(find.text('Bank Sampah Melati'));
    await tester.pumpAndSettle();

    expect(find.text('Detail jadwal'), findsOneWidget);
    expect(_networkImage(_photo), findsOneWidget);
    expect(find.byType(Image), findsOneWidget);
  });

  testWidgets('foto gagal dimuat tetap menampilkan baris barang', (
    tester,
  ) async {
    // Di lingkungan test semua permintaan jaringan gagal (HTTP 400).
    final repo = FakeScheduleRepository(
      options: ScheduleOptions.fromJson(
        optionsJson(barang: const [_withPhoto]),
      ),
    );
    await _pumpPage(tester, repo);
    await tester.tap(find.text('Buat jadwal setoran'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Botol plastik'), findsOneWidget);
    expect(find.text('Lanjut isi jadwal (1 barang)'), findsOneWidget);
  });
}
