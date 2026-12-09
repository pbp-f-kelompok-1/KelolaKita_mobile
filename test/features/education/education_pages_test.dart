import 'dart:convert';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:kelolakita_mobile/features/account/account_api.dart';
import 'package:kelolakita_mobile/features/account/account_controller.dart';
import 'package:kelolakita_mobile/features/account/account_transport.dart';
import 'package:kelolakita_mobile/features/account/session_store.dart';
import 'package:kelolakita_mobile/features/education/article_list_page.dart';
import 'package:kelolakita_mobile/features/education/distribution_list_page.dart';
import 'package:kelolakita_mobile/features/education/education_api.dart';
import 'package:kelolakita_mobile/features/education/education_manage_page.dart';
import 'package:kelolakita_mobile/features/education/education_models.dart';
import 'package:kelolakita_mobile/features/education/education_page.dart';
import 'package:kelolakita_mobile/features/education/education_theme.dart';
import 'package:kelolakita_mobile/features/education/event_detail_page.dart';
import 'package:kelolakita_mobile/features/education/event_list_page.dart';
import 'package:kelolakita_mobile/features/education/forms/article_form_page.dart';
import 'package:kelolakita_mobile/features/education/forms/distribution_form_page.dart';
import 'package:kelolakita_mobile/features/education/forms/event_form_page.dart';
import 'package:kelolakita_mobile/features/education/partner_list_page.dart';
import 'package:kelolakita_mobile/features/education/widgets/education_widgets.dart';

final Uint8List _test1x1Png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==',
);

class _MemoryTileProvider extends TileProvider {
  _MemoryTileProvider();

  @override
  ImageProvider getImage(TileCoordinates coordinates, TileLayer options) =>
      MemoryImage(_test1x1Png);
}

class _MemorySessionStore implements SessionStore {
  final Map<String, String> values = {};

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async => values[key] = value;

  @override
  Future<void> delete(String key) async => values.remove(key);
}

ThemeData _testTheme() => ThemeData(
  colorScheme:
      ColorScheme.fromSeed(
        seedColor: EduColors.primaryButton,
        brightness: Brightness.dark,
      ).copyWith(
        primary: EduColors.primaryButton,
        onPrimary: EduColors.onAccent,
        surface: EduColors.page,
        onSurface: EduColors.text,
      ),
  scaffoldBackgroundColor: EduColors.page,
);

Widget _wrap(Widget child) => MaterialApp(theme: _testTheme(), home: child);

EducationApi _createMockApi({
  bool failPublicOnce = false,
  bool failDelete = false,
  VoidCallback? onArticleDeleted,
  VoidCallback? onArticleCreated,
}) {
  var publicFailUsed = false;

  final publicClient = MockClient((request) async {
    final path = request.url.path;
    if (failPublicOnce && !publicFailUsed) {
      publicFailUsed = true;
      return http.Response(jsonEncode({'detail': 'Server sibuk'}), 500);
    }
    if (path == '/api/education/articles/') {
      final page = request.url.queryParameters['page'];
      final category = request.url.queryParameters['category'] ?? '';
      if (page == '2') {
        return http.Response(
          jsonEncode({
            'count': 3,
            'next': null,
            'previous': null,
            'results': [
              {
                'slug': 'artikel-halaman-2',
                'title': 'Artikel Halaman Dua',
                'summary': 'Ringkasan halaman dua',
                'category': 'kebiasaan',
                'category_label': 'Kebiasaan',
                'read_minutes': 2,
                'cover_url': '',
              },
            ],
          }),
          200,
        );
      }
      final rows = [
        {
          'slug': 'pilah-plastik',
          'title': 'Panduan Memilah Plastik',
          'summary': 'Langkah praktis memilah plastik di rumah.',
          'category': 'reduce',
          'category_label': 'Pengurangan sampah',
          'published_at': '2026-11-20T09:00:00Z',
          'read_minutes': 4,
          'cover_url': '',
        },
        {
          'slug': 'rawat-pakaian',
          'title': 'Merawat Pakaian Layak Pakai',
          'summary': 'Menjaga pakaian agar bertahan lebih lama.',
          'category': 'reuse',
          'category_label': 'Guna ulang',
          'published_at': '2026-11-19T09:00:00Z',
          'read_minutes': 3,
          'cover_url': '',
        },
      ].where((r) => category.isEmpty || r['category'] == category).toList();

      return http.Response(
        jsonEncode({
          'count': 3,
          'next': category.isEmpty
              ? 'https://example.test/api/education/articles/?page=2'
              : null,
          'previous': null,
          'results': rows,
        }),
        200,
      );
    }
    if (path == '/api/education/articles/pilah-plastik/') {
      return http.Response(
        jsonEncode({
          'slug': 'pilah-plastik',
          'title': 'Panduan Memilah Plastik',
          'summary': 'Langkah praktis memilah plastik di rumah.',
          'body': 'Bersihkan kemasan plastik.\n\nSetorkan ke bank sampah.',
          'category': 'reduce',
          'category_label': 'Pengurangan sampah',
          'published_at': '2026-11-20T09:00:00Z',
          'read_minutes': 4,
          'cover_url': '',
        }),
        200,
      );
    }
    if (path == '/api/education/events/') {
      return http.Response(
        jsonEncode({
          'count': 1,
          'next': null,
          'previous': null,
          'results': [
            {
              'id': 11,
              'title': 'Lokakarya Daur Ulang',
              'description': 'Diskusi dan praktik pilah sampah.',
              'start_at': '2026-12-12T09:00:00+07:00',
              'end_at': '2026-12-12T11:00:00+07:00',
              'location_name': 'Komunitas Aksi Hijau',
              'location_city': 'Depok',
              'location_latitude': -6.3645,
              'location_longitude': 106.8286,
            },
          ],
        }),
        200,
      );
    }
    if (path == '/api/education/events/11/') {
      return http.Response(
        jsonEncode({
          'id': 11,
          'title': 'Lokakarya Daur Ulang',
          'description': 'Diskusi dan praktik pilah sampah.',
          'start_at': '2026-12-12T09:00:00+07:00',
          'end_at': '2026-12-12T11:00:00+07:00',
          'location_name': 'Komunitas Aksi Hijau',
          'location_address': 'Jl. Margonda No. 12',
          'location_city': 'Depok',
          'location_category': 'Komunitas',
          'location_latitude': -6.3645,
          'location_longitude': 106.8286,
        }),
        200,
      );
    }
    if (path == '/api/education/distributions/') {
      return http.Response(
        jsonEncode({
          'count': 1,
          'next': null,
          'previous': null,
          'stats': {
            'total_records': 5,
            'total_quantity': 42,
            'total_destinations': 3,
          },
          'results': [
            {
              'id': 7,
              'item_name': 'Buku Pelajaran SMA',
              'description': 'Kondisi sangat baik',
              'quantity': 12,
              'distributed_at': '2026-11-18',
              'destination_name': 'Panti Ananda',
              'destination_category': 'Panti Asuhan',
            },
          ],
        }),
        200,
      );
    }
    if (path == '/api/education/partners/') {
      final category = request.url.queryParameters['category'] ?? '';
      final partners = [
        {
          'id': 'loc-1',
          'name': 'Panti Ananda',
          'category': 'panti_asuhan',
          'category_label': 'Panti Asuhan',
          'description': 'Menerima buku dan pakaian layak.',
          'address': 'Jl. Melati No. 5',
          'city': 'Jakarta Selatan',
          'province': 'DKI Jakarta',
          'open_hours': '08.00-16.00',
          'contact_person': '0812000111',
        },
        {
          'id': 'loc-2',
          'name': 'Komunitas Aksi Hijau',
          'category': 'komunitas',
          'category_label': 'Komunitas',
          'description': 'Komunitas penggerak reduce.',
          'address': 'Jl. Kenanga No. 8',
          'city': 'Depok',
          'province': 'Jawa Barat',
          'open_hours': '09.00-17.00',
          'contact_person': '0813000222',
        },
      ].where((p) => category.isEmpty || p['category'] == category).toList();
      return http.Response(
        jsonEncode({'count': partners.length, 'results': partners}),
        200,
      );
    }
    return http.Response('{}', 404);
  });

  final authClient = MockClient((request) async {
    final path = request.url.path;
    if (path == '/accounts/login/' && request.method == 'GET') {
      return http.Response(
        '<input name="csrfmiddlewaretoken" value="tok">',
        200,
      );
    }
    if (path == '/api/education/staff/locations/') {
      return http.Response(
        jsonEncode([
          {
            'id': 'loc-1',
            'name': 'Panti Ananda',
            'category': 'panti_asuhan',
            'category_label': 'Panti Asuhan',
            'is_active': true,
            'address': 'Jl. Melati No. 5',
            'city': 'Jakarta Selatan',
            'province': 'DKI Jakarta',
            'latitude': -6.4025,
            'longitude': 106.7942,
          },
          {
            'id': 'loc-2',
            'name': 'Bank Sampah Berkah',
            'category': 'bank_sampah',
            'category_label': 'Bank Sampah',
            'is_active': true,
            'address': 'Jl. Depok Raya No. 10',
            'city': 'Depok',
            'province': 'Jawa Barat',
            'latitude': -6.3910,
            'longitude': 106.8210,
          },
        ]),
        200,
      );
    }
    if (path == '/api/education/manage/articles/' && request.method == 'GET') {
      return http.Response(
        jsonEncode({
          'count': 1,
          'results': [
            {
              'id': 1,
              'slug': 'draf-artikel',
              'title': 'Draf Panduan Baru',
              'summary': 'Ringkasan draf',
              'body': 'Isi draf',
              'category': 'panduan',
              'category_label': 'Panduan',
              'is_published': false,
              'read_minutes': 2,
              'cover_url': '',
            },
          ],
        }),
        200,
      );
    }
    if (path == '/api/education/manage/articles/' && request.method == 'POST') {
      onArticleCreated?.call();
      return http.Response(
        jsonEncode({
          'id': 2,
          'slug': 'artikel-terkirim',
          'title': 'Artikel Terkirim',
          'summary': 'Ringkasan',
          'body': 'Isi',
          'category': 'panduan',
          'category_label': 'Panduan',
          'is_published': true,
          'read_minutes': 1,
          'cover_url': '',
        }),
        201,
      );
    }
    if (path == '/api/education/manage/articles/1/' &&
        request.method == 'DELETE') {
      if (failDelete) {
        return http.Response(
          jsonEncode({'detail': 'Gagal hapus dari server'}),
          500,
        );
      }
      onArticleDeleted?.call();
      return http.Response('', 204);
    }
    if (path == '/api/education/manage/events/') {
      return http.Response(
        jsonEncode({
          'count': 1,
          'results': [
            {
              'id': 20,
              'title': 'Agenda Bersih Taman',
              'description': 'Bawa sarung tangan',
              'start_at': '2026-12-20T08:00:00+07:00',
              'location': 'loc-1',
              'location_name': 'Panti Ananda',
              'is_published': true,
            },
          ],
        }),
        200,
      );
    }
    if (path == '/api/education/manage/distributions/') {
      return http.Response(
        jsonEncode({
          'count': 1,
          'results': [
            {
              'id': 30,
              'item_name': 'Tas Kain',
              'quantity': 15,
              'destination': 'loc-1',
              'destination_name': 'Panti Ananda',
              'destination_category': 'Panti Asuhan',
              'status': 'planned',
              'status_label': 'Direncanakan',
              'distributed_at': null,
            },
          ],
        }),
        200,
      );
    }
    return http.Response('{}', 200);
  });

  return EducationApi(
    baseUrl: 'https://example.test',
    publicClient: publicClient,
    authClient: authClient,
  );
}

void main() {
  testWidgets(
    'EducationPage renders hero, stats, sections, products and recovers on retry',
    (tester) async {
      final api = _createMockApi(failPublicOnce: true);
      addTearDown(api.close);

      await tester.pumpWidget(_wrap(Scaffold(body: EducationPage(api: api))));
      await tester.pumpAndSettle();

      expect(find.text('Coba lagi'), findsOneWidget);
      await tester.tap(find.text('Coba lagi'));
      await tester.pumpAndSettle();

      expect(find.text('Panduan Memilah Plastik'), findsOneWidget);
      expect(find.text('Baca panduan'), findsOneWidget);
      expect(find.text('Artikel'), findsOneWidget);
      expect(find.text('Agenda'), findsOneWidget);
      expect(find.text('Penyaluran'), findsOneWidget);
      expect(find.text('Mitra'), findsOneWidget);
      expect(find.byType(Image), findsWidgets);
      await tester.scrollUntilVisible(
        find.text('Merawat Pakaian Layak Pakai'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Merawat Pakaian Layak Pakai'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Produk guna ulang'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Produk guna ulang'), findsOneWidget);
      expect(find.text('Tas belanja kain'), findsOneWidget);
    },
  );

  testWidgets(
    'ArticleListPage filters by category, paginates, and opens ArticleDetailPage',
    (tester) async {
      final api = _createMockApi();
      addTearDown(api.close);

      await tester.pumpWidget(_wrap(ArticleListPage(api: api)));
      await tester.pumpAndSettle();

      final appBar = tester.widget<AppBar>(find.byType(AppBar));
      expect(appBar.centerTitle, isFalse);
      expect(appBar.titleTextStyle?.fontWeight, FontWeight.w700);

      expect(find.text('Panduan Memilah Plastik'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Muat lebih banyak'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Muat lebih banyak'));
      await tester.pumpAndSettle();
      expect(find.text('Artikel Halaman Dua'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.widgetWithText(ChoiceChip, 'Guna ulang'),
        -250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.widgetWithText(ChoiceChip, 'Guna ulang'));
      await tester.pumpAndSettle();
      expect(find.text('Merawat Pakaian Layak Pakai'), findsOneWidget);
      expect(find.text('Panduan Memilah Plastik'), findsNothing);

      await tester.ensureVisible(find.widgetWithText(ChoiceChip, 'Semua'));
      await tester.tap(find.widgetWithText(ChoiceChip, 'Semua'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Panduan Memilah Plastik'));
      await tester.tap(find.text('Panduan Memilah Plastik'));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Bersihkan kemasan plastik.'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Bersihkan kemasan plastik.'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Setorkan ke bank sampah.'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Setorkan ke bank sampah.'), findsOneWidget);
    },
  );

  testWidgets(
    'EventListPage opens EventDetailPage with address metadata and map preview',
    (tester) async {
      final api = _createMockApi();
      addTearDown(api.close);

      await tester.pumpWidget(
        _wrap(EventListPage(api: api, mapTileProvider: _MemoryTileProvider())),
      );
      await tester.pumpAndSettle();

      expect(find.text('Lokakarya Daur Ulang'), findsOneWidget);
      await tester.tap(find.text('Lokakarya Daur Ulang'));
      await tester.pumpAndSettle();

      expect(find.text('Jl. Margonda No. 12'), findsOneWidget);
      expect(find.text('Depok'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.byTooltip('Pusatkan peta'),
        250,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.ensureVisible(find.byTooltip('Pusatkan peta'));
      await tester.pumpAndSettle();
      expect(find.text('Pratinjau Lokasi'), findsOneWidget);
      expect(find.byType(FlutterMap), findsOneWidget);
      expect(find.byType(MarkerLayer), findsOneWidget);
      expect(find.byTooltip('Perbesar peta'), findsOneWidget);
      expect(find.byTooltip('Perkecil peta'), findsOneWidget);
      expect(find.byTooltip('Pusatkan peta'), findsOneWidget);

      await tester.tap(find.byTooltip('Perbesar peta'));
      await tester.tap(find.byTooltip('Perkecil peta'));
      await tester.tap(find.byTooltip('Pusatkan peta'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'EventDetailPage shows fallback when location coordinates are absent',
    (tester) async {
      final api = EducationApi(
        baseUrl: 'https://example.test',
        publicClient: MockClient((request) async {
          return http.Response(
            jsonEncode({
              'id': 99,
              'title': 'Agenda Tanpa Koordinat',
              'description': 'Deskripsi agenda',
              'start_at': '2026-12-12T09:00:00+07:00',
              'location_name': 'Balai Warga',
              'location_address': 'Jl. Mawar No. 1',
              'location_city': 'Bekasi',
              'location_latitude': null,
              'location_longitude': null,
            }),
            200,
          );
        }),
        authClient: MockClient((_) async => http.Response('{}', 200)),
      );
      addTearDown(api.close);

      await tester.pumpWidget(
        _wrap(
          EventDetailPage(
            api: api,
            event: EducationEvent(
              id: 99,
              title: 'Agenda Tanpa Koordinat',
              startAt: DateTime(2026, 12, 12, 9),
              locationName: 'Balai Warga',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Pratinjau Lokasi'), findsOneWidget);
      expect(
        find.text('Koordinat peta belum tersedia untuk lokasi ini.'),
        findsOneWidget,
      );
      expect(find.byType(FlutterMap), findsNothing);
    },
  );

  testWidgets(
    'DistributionListPage renders 3 summary stats and ledger entries',
    (tester) async {
      final api = _createMockApi();
      addTearDown(api.close);

      await tester.pumpWidget(_wrap(DistributionListPage(api: api)));
      await tester.pumpAndSettle();

      expect(find.text('5'), findsOneWidget);
      expect(find.text('42'), findsOneWidget);
      expect(find.text('3'), findsOneWidget);
      expect(find.text('Buku Pelajaran SMA'), findsOneWidget);
    },
  );

  testWidgets(
    'PartnerListPage filters by category and opens detail bottom sheet',
    (tester) async {
      final api = _createMockApi();
      addTearDown(api.close);

      await tester.pumpWidget(_wrap(PartnerListPage(api: api)));
      await tester.pumpAndSettle();

      expect(find.text('Panti Ananda'), findsOneWidget);
      expect(find.text('Komunitas Aksi Hijau'), findsOneWidget);
      expect(find.byType(Edu3dIconBox), findsNWidgets(2));

      await tester.tap(find.text('Komunitas').first);
      await tester.pumpAndSettle();
      expect(find.text('Komunitas Aksi Hijau'), findsOneWidget);
      expect(find.text('Panti Ananda'), findsNothing);

      await tester.tap(find.text('Komunitas Aksi Hijau'));
      await tester.pumpAndSettle();
      expect(find.text('Komunitas penggerak reduce.'), findsOneWidget);
      expect(find.text('Jl. Kenanga No. 8'), findsWidgets);
      expect(find.text('0813000222'), findsOneWidget);
    },
  );

  testWidgets('EducationManagePage shows 3 tabs and confirms delete', (
    tester,
  ) async {
    var deleted = false;
    final api = _createMockApi(onArticleDeleted: () => deleted = true);
    addTearDown(api.close);

    await tester.pumpWidget(_wrap(EducationManagePage(api: api)));
    await tester.pumpAndSettle();

    expect(find.text('Draf Panduan Baru'), findsOneWidget);
    expect(find.text('Draf'), findsOneWidget);
    expect(find.text('Ringkasan draf'), findsOneWidget);

    await tester.tap(find.text('Hapus'));
    await tester.pumpAndSettle();
    expect(find.text('Hapus data?'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Hapus'));
    await tester.pumpAndSettle();
    expect(deleted, isTrue);

    await tester.tap(find.text('Agenda'));
    await tester.pumpAndSettle();
    expect(find.text('Agenda Bersih Taman'), findsOneWidget);
    expect(find.text('Bawa sarung tangan'), findsOneWidget);

    await tester.tap(find.text('Penyaluran'));
    await tester.pumpAndSettle();
    expect(find.text('Tas Kain'), findsOneWidget);
    expect(find.text('15 barang ke Panti Ananda'), findsOneWidget);
    expect(find.text('Belum ada keterangan penyaluran.'), findsOneWidget);
  });

  testWidgets('ArticleFormPage validates required fields and submits payload', (
    tester,
  ) async {
    var articleCreated = false;
    final api = _createMockApi(onArticleCreated: () => articleCreated = true);
    addTearDown(api.close);

    await tester.pumpWidget(
      _wrap(
        Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => ArticleFormPage(api: api),
                  ),
                ),
                child: const Text('Buka'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Buka'));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Simpan artikel'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Simpan artikel'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Judul artikel wajib diisi.'),
      -300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Judul artikel wajib diisi.'), findsOneWidget);
    expect(articleCreated, isFalse);

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Panduan Uji');
    await tester.enterText(fields.at(1), 'Ringkasan uji');
    await tester.enterText(fields.at(2), 'Isi panduan uji.');
    await tester.scrollUntilVisible(
      find.text('Simpan artikel'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Simpan artikel'));
    await tester.pumpAndSettle();
    expect(articleCreated, isTrue);
  });

  testWidgets('EventFormPage rejects endAt earlier than startAt', (
    tester,
  ) async {
    final api = _createMockApi();
    addTearDown(api.close);

    await tester.pumpWidget(
      _wrap(
        EventFormPage(
          api: api,
          mapTileProvider: _MemoryTileProvider(),
          event: EducationEvent(
            id: 1,
            title: 'Agenda Uji',
            startAt: DateTime(2026, 12, 20, 12),
            endAt: DateTime(2026, 12, 20, 10),
            locationId: 'loc-1',
            locationName: 'Panti Ananda',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Simpan perubahan'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Simpan perubahan'));
    await tester.pumpAndSettle();
    expect(
      find.text('Waktu selesai tidak boleh lebih awal daripada waktu mulai.'),
      findsOneWidget,
    );
  });

  testWidgets('DistributionFormPage requires date when status is delivered', (
    tester,
  ) async {
    final api = _createMockApi();
    addTearDown(api.close);

    await tester.pumpWidget(
      _wrap(
        DistributionFormPage(
          api: api,
          entry: const EducationDistribution(
            id: 2,
            itemName: 'Buku',
            quantity: 3,
            destinationId: 'loc-1',
            destinationName: 'Panti Ananda',
            status: 'delivered',
            distributedAt: null,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Simpan perubahan'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Simpan perubahan'));
    await tester.pumpAndSettle();
    expect(
      find.text('Tanggal penyaluran wajib diisi untuk status Tersalurkan.'),
      findsOneWidget,
    );
  });

  test('contextual icon helpers map distributions and partners accurately', () {
    expect(
      eduDistributionIcon('Pakaian layak pakai untuk Keluarga Kecil'),
      LucideIcons.shirt,
    );
    expect(eduDistributionIcon('Buku bacaan SMA'), LucideIcons.bookOpen);
    expect(eduDistributionIcon('Mainan edukatif'), LucideIcons.puzzle);
    expect(eduDistributionIcon('Barang lainnya'), LucideIcons.packageCheck);

    expect(
      eduPartnerIcon('panti_asuhan', 'Panti Asuhan Kasih Ibu'),
      LucideIcons.houseHeart,
    );
    expect(
      eduPartnerIcon('komunitas', 'Komunitas Bank Sampah Warga'),
      LucideIcons.recycle,
    );
    expect(
      eduPartnerIcon('komunitas', 'Komunitas Aksi Hijau'),
      LucideIcons.sprout,
    );
    expect(
      eduPartnerIcon('komunitas', 'Komunitas Bumi Berseri'),
      LucideIcons.trees,
    );
    expect(
      eduPartnerIcon('komunitas', 'Komunitas Warga'),
      LucideIcons.usersRound,
    );

    expect(
      eduDistributionIconAsset('Pakaian layak pakai untuk Keluarga Kecil'),
      'assets/images/education/icons/dist_pakaian.png',
    );
    expect(
      eduDistributionIconAsset('Perlengkapan sekolah anak'),
      'assets/images/education/icons/dist_buku.png',
    );
    expect(
      eduDistributionIconAsset('Mainan edukatif anak'),
      'assets/images/education/icons/dist_mainan.png',
    );
    expect(
      eduDistributionIconAsset('Perlengkapan kebersihan warga'),
      'assets/images/education/icons/dist_rumah.png',
    );
    expect(
      eduDistributionIconAsset('Tas kain guna ulang'),
      'assets/images/education/icons/dist_paket.png',
    );

    expect(
      eduPartnerIconAsset('panti_asuhan', 'Panti Asuhan Kasih Ibu'),
      'assets/images/education/icons/partner_panti.png',
    );
    expect(
      eduPartnerIconAsset('komunitas', 'Komunitas Bank Sampah Warga'),
      'assets/images/education/icons/partner_bank_sampah.png',
    );
    expect(
      eduPartnerIconAsset('komunitas', 'Komunitas Aksi Hijau'),
      'assets/images/education/icons/partner_hijau.png',
    );
    expect(
      eduPartnerIconAsset('komunitas', 'Komunitas Warga'),
      'assets/images/education/icons/partner_komunitas.png',
    );
  });

  testWidgets(
    'EducationPage and ArticleListPage adapt across mobile and tablet without middot slop',
    (tester) async {
      tester.view.devicePixelRatio = 1.0;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.reset);

      final api = _createMockApi();
      addTearDown(api.close);

      await tester.pumpWidget(_wrap(Scaffold(body: EducationPage(api: api))));
      await tester.pumpAndSettle();

      expect(find.textContaining('·'), findsNothing);
      expect(find.textContaining('•'), findsNothing);
      expect(find.textContaining('menit baca'), findsNothing);

      tester.view.physicalSize = const Size(1024, 768);
      await tester.pumpAndSettle();

      expect(
        find.descendant(
          of: find.byType(EduResponsiveGrid),
          matching: find.byType(Wrap),
        ),
        findsWidgets,
      );

      await tester.pumpWidget(_wrap(ArticleListPage(api: api)));
      await tester.pumpAndSettle();

      expect(find.textContaining('·'), findsNothing);
      expect(find.textContaining('•'), findsNothing);
      expect(find.textContaining('mnt'), findsNothing);
      expect(find.byType(CustomScrollView), findsOneWidget);
      final firstPos = tester.getTopLeft(find.text('Panduan Memilah Plastik'));
      final secondPos = tester.getTopLeft(
        find.text('Merawat Pakaian Layak Pakai'),
      );
      expect(firstPos.dy, closeTo(secondPos.dy, 24));
      expect((secondPos.dx - firstPos.dx).abs(), greaterThan(200));
    },
  );

  testWidgets(
    'EducationManagePage rolls back optimistic delete when API fails',
    (tester) async {
      final api = _createMockApi(failDelete: true);
      addTearDown(api.close);

      await tester.pumpWidget(_wrap(EducationManagePage(api: api)));
      await tester.pumpAndSettle();

      expect(find.text('Draf Panduan Baru'), findsOneWidget);
      await tester.tap(find.text('Hapus'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Hapus'));
      await tester.pumpAndSettle();

      expect(find.text('Draf Panduan Baru'), findsOneWidget);
      expect(find.text('Gagal hapus dari server'), findsOneWidget);
    },
  );

  testWidgets(
    'EducationPage shares AccountController session on Kelola and Keluar',
    (tester) async {
      var serverAuth = true;
      var serverStaff = true;
      var serverUsername = 'usertesting';
      final store = _MemorySessionStore();
      const origin = 'https://example.test';

      final transport = AccountTransport(
        baseUrl: origin,
        store: store,
        client: MockClient((request) async {
          final path = request.url.path;
          if (path == '/api/v1/accounts/csrf/') {
            return http.Response(jsonEncode({'csrf_token': 'tok-1'}), 200);
          }
          if (path == '/api/v1/accounts/login/') {
            serverAuth = true;
            serverUsername = 'usertesting';
            serverStaff = true;
            return http.Response(
              jsonEncode({
                'account': {
                  'id': 7,
                  'username': 'usertesting',
                  'first_name': 'User',
                  'last_name': 'Testing',
                  'email': 'u@example.com',
                  'full_name': 'User Testing',
                  'is_active': true,
                  'profile': {
                    'role': 'user',
                    'phone_number': '',
                    'address': '',
                    'avatar_url': '',
                    'updated_at': '2026-12-07T10:00:00+07:00',
                  },
                },
                'csrf_token': 'tok-2',
              }),
              200,
            );
          }
          if (path == '/api/v1/accounts/logout/') {
            serverAuth = false;
            serverStaff = false;
            serverUsername = '';
            return http.Response('', 204);
          }
          if (path == '/api/education/staff/status/') {
            return http.Response(
              jsonEncode({
                'authenticated': serverAuth,
                'is_staff': serverStaff,
                'username': serverUsername,
              }),
              200,
            );
          }
          if (path.startsWith('/api/education/manage/')) {
            return http.Response(jsonEncode({'count': 0, 'results': []}), 200);
          }
          return http.Response('{}', 200);
        }),
      );

      final account = AccountController(AccountApi(transport: transport));
      addTearDown(account.dispose);

      final api = EducationApi(
        baseUrl: origin,
        publicClient: MockClient((request) async {
          final p = request.url.path;
          if (p == '/api/education/articles/' ||
              p == '/api/education/events/') {
            return http.Response(jsonEncode({'count': 0, 'results': []}), 200);
          }
          if (p == '/api/education/distributions/') {
            return http.Response(jsonEncode({'count': 0, 'results': []}), 200);
          }
          if (p == '/api/education/partners/') {
            return http.Response(jsonEncode({'count': 0, 'results': []}), 200);
          }
          return http.Response('{}', 404);
        }),
        accountTransport: transport,
      );
      addTearDown(api.close);

      // 1. Staff logged in via AccountController -> Kelola opens directly without login sheet.
      await account.login('usertesting', '12345678TESTING');
      expect(account.hasVerifiedSession, isTrue);

      await tester.pumpWidget(
        _wrap(
          Scaffold(
            body: EducationPage(api: api, accountController: account),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Kelola'));
      await tester.pumpAndSettle();
      expect(find.text('Masuk pengelola edukasi'), findsNothing);
      expect(find.text('Pusat Edukasi'), findsOneWidget);

      // Tapping Keluar logs out the shared AccountController too.
      await tester.tap(find.text('Keluar'));
      await tester.pumpAndSettle();
      expect(account.authStatus, AuthStatus.guest);

      // 2. Non-staff logged in -> shows non-staff SnackBar, no login sheet.
      await account.login('rayna', 'secret');
      serverAuth = true;
      serverStaff = false;
      serverUsername = 'rayna';

      await tester.tap(find.text('Kelola'));
      await tester.pumpAndSettle();
      expect(find.text('Masuk pengelola edukasi'), findsNothing);
      expect(
        find.textContaining('Akun @rayna bukan pengelola aktif'),
        findsOneWidget,
      );

      // 3. Guest -> shows login sheet, logs in via AccountController, opens Pusat Edukasi.
      await account.logout();
      serverAuth = false;
      serverStaff = false;
      serverUsername = '';

      await tester.tap(find.text('Kelola'));
      await tester.pumpAndSettle();
      expect(find.text('Masuk pengelola edukasi'), findsOneWidget);

      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'usertesting');
      await tester.enterText(fields.at(1), '12345678TESTING');
      await tester.tap(find.text('Masuk sebagai pengelola'));
      await tester.pumpAndSettle();

      expect(find.text('Pusat Edukasi'), findsOneWidget);
      expect(account.hasVerifiedSession, isTrue);
    },
  );

  testWidgets(
    'Forms render media upload previews and EventFormPage renders Modul Lokasi map preview',
    (tester) async {
      final api = _createMockApi();
      addTearDown(api.close);

      // 1. ArticleFormPage image preview & pick
      await tester.pumpWidget(
        _wrap(
          ArticleFormPage(
            api: api,
            onPickImage: () async => PickedEducationImage(
              filename: 'sampul.png',
              bytes: _test1x1Png,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Gambar Pendukung Artikel'), findsOneWidget);
      expect(find.text('Bawaan'), findsOneWidget);
      await tester.ensureVisible(find.text('Unggah foto'));
      await tester.tap(find.text('Unggah foto'));
      await tester.pumpAndSettle();
      expect(find.text('Foto baru'), findsOneWidget);
      expect(find.text('Gunakan gambar bawaan'), findsOneWidget);

      // 2. EventFormPage photo upload + Modul Lokasi FlutterMap synced with Lokasi dropdown
      await tester.pumpWidget(
        _wrap(
          EventFormPage(
            api: api,
            mapTileProvider: _MemoryTileProvider(),
            onPickImage: () async => PickedEducationImage(
              filename: 'agenda.png',
              bytes: _test1x1Png,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Unggah Foto Agenda'), findsOneWidget);
      expect(find.text('Pratinjau Lokasi (Modul Lokasi)'), findsOneWidget);
      expect(find.byType(FlutterMap), findsOneWidget);
      expect(find.byType(MarkerLayer), findsOneWidget);
      expect(find.text('Jl. Melati No. 5'), findsOneWidget);

      await tester.ensureVisible(find.byType(DropdownButtonFormField<String>));
      await tester.tap(find.byType(DropdownButtonFormField<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Bank Sampah Berkah (Bank Sampah)').last);
      await tester.pumpAndSettle();
      expect(find.text('Jl. Depok Raya No. 10'), findsOneWidget);

      // 3. DistributionFormPage item photo preview & pick
      await tester.pumpWidget(
        _wrap(
          DistributionFormPage(
            api: api,
            onPickImage: () async => PickedEducationImage(
              filename: 'barang.png',
              bytes: _test1x1Png,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Gambar Pendukung Barang'), findsOneWidget);
      expect(find.text('Bawaan'), findsOneWidget);
      await tester.ensureVisible(find.text('Unggah foto'));
      await tester.tap(find.text('Unggah foto'));
      await tester.pumpAndSettle();
      expect(find.text('Foto baru'), findsOneWidget);
    },
  );

  testWidgets(
    'Education pages adapt cleanly across 320px scaled, 390px, 600px, and 1024px viewports',
    (tester) async {
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final api = _createMockApi();
      addTearDown(api.close);

      final manageApi = EducationApi(
        baseUrl: 'https://example.test',
        publicClient: MockClient((request) async {
          if (request.url.path == '/api/education/partners/') {
            return http.Response(
              jsonEncode({
                'count': 1,
                'results': [
                  {
                    'id': 'loc-long',
                    'name': 'Komunitas Peduli Sampah Nusantara',
                    'category': 'komunitas',
                    'category_label': 'Komunitas',
                    'description': 'Pusat edukasi dan pilah warga.',
                    'address': 'Jl. Pendidikan No. 100, Kelurahan Bakti Jaya',
                    'city': 'Depok',
                    'province': 'Jawa Barat',
                    'open_hours': 'Senin–Sabtu 08.00–17.00 WIB (tutup hari libur nasional)',
                    'contact_person': '0813000222',
                  },
                ],
              }),
              200,
            );
          }
          return http.Response('{}', 200);
        }),
        authClient: MockClient((request) async {
          if (request.url.path == '/api/education/manage/articles/') {
            return http.Response(
              jsonEncode({
                'count': 2,
                'results': [
                  {
                    'id': 1,
                    'slug': 'artikel-satu',
                    'title': 'Artikel Kelola Satu',
                    'summary': 'Ringkasan satu',
                    'body': 'Isi satu',
                    'category': 'panduan',
                    'category_label': 'Panduan',
                    'is_published': true,
                  },
                  {
                    'id': 2,
                    'slug': 'artikel-dua',
                    'title': 'Artikel Kelola Dua',
                    'summary': 'Ringkasan dua',
                    'body': 'Isi dua',
                    'category': 'reuse',
                    'category_label': 'Guna ulang',
                    'is_published': false,
                  },
                ],
              }),
              200,
            );
          }
          return http.Response(jsonEncode({'count': 0, 'results': []}), 200);
        }),
      );
      addTearDown(manageApi.close);

      Widget wrapViewport(Widget child, {double textScale = 1.0}) => _wrap(
        Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(textScale)),
            child: child,
          ),
        ),
      );

      // 1. Compact phone (320x568) with 1.25x text scale: no overflow across pages
      tester.view.physicalSize = const Size(320, 568);

      await tester.pumpWidget(
        wrapViewport(Scaffold(body: EducationPage(api: api)), textScale: 1.25),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.scrollUntilVisible(
        find.text('Penyaluran'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(
        tester.getTopLeft(find.text('Penyaluran')).dy,
        greaterThan(tester.getTopLeft(find.text('Artikel')).dy + 20),
      );
      await tester.scrollUntilVisible(
        find.text('Produk guna ulang'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(
        wrapViewport(DistributionListPage(api: api), textScale: 1.25),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.scrollUntilVisible(
        find.text('Tujuan berbeda'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(
        tester.getTopLeft(find.text('Tujuan berbeda')).dy,
        greaterThan(tester.getTopLeft(find.text('Jumlah catatan')).dy + 20),
      );

      await tester.pumpWidget(
        wrapViewport(PartnerListPage(api: manageApi), textScale: 1.25),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(
        wrapViewport(
          EventDetailPage(
            api: api,
            mapTileProvider: _MemoryTileProvider(),
            event: EducationEvent(
              id: 11,
              title: 'Lokakarya Daur Ulang',
              startAt: DateTime(2026, 12, 12, 9),
              locationName: 'Komunitas Aksi Hijau',
              locationLatitude: -6.3645,
              locationLongitude: 106.8286,
            ),
          ),
          textScale: 1.25,
        ),
      );
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Pratinjau Lokasi'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(
        wrapViewport(EducationManagePage(api: manageApi), textScale: 1.25),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // 2. Standard phone (390x844): quick-nav is 4-across & distribution stats 3-across
      tester.view.physicalSize = const Size(390, 844);

      await tester.pumpWidget(
        wrapViewport(Scaffold(body: EducationPage(api: api))),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.scrollUntilVisible(
        find.text('Penyaluran'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(
        tester.getTopLeft(find.text('Penyaluran')).dy,
        closeTo(tester.getTopLeft(find.text('Artikel')).dy, 4),
      );

      await tester.pumpWidget(wrapViewport(DistributionListPage(api: api)));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(
        tester.getTopLeft(find.text('Tujuan berbeda')).dy,
        closeTo(tester.getTopLeft(find.text('Jumlah catatan')).dy, 4),
      );

      // 3. Breakpoint edge (600x900): sliver cards stay 1-column inside padded width
      tester.view.physicalSize = const Size(600, 900);

      await tester.pumpWidget(wrapViewport(ArticleListPage(api: api)));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(
        tester.getTopLeft(find.text('Merawat Pakaian Layak Pakai')).dy,
        greaterThan(
          tester.getTopLeft(find.text('Panduan Memilah Plastik')).dy + 40,
        ),
      );

      await tester.pumpWidget(
        wrapViewport(EducationManagePage(api: manageApi)),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(
        tester.getTopLeft(find.text('Artikel Kelola Dua')).dy,
        greaterThan(
          tester.getTopLeft(find.text('Artikel Kelola Satu')).dy + 40,
        ),
      );

      // 4. Tablet (1024x768): sliver cards arrange 2-across side-by-side
      tester.view.physicalSize = const Size(1024, 768);

      await tester.pumpWidget(
        wrapViewport(EducationManagePage(api: manageApi)),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final m1 = tester.getTopLeft(find.text('Artikel Kelola Satu'));
      final m2 = tester.getTopLeft(find.text('Artikel Kelola Dua'));
      expect(m1.dy, closeTo(m2.dy, 24));
      expect((m2.dx - m1.dx).abs(), greaterThan(200));
    },
  );

  testWidgets(
    'Education pages expand fluidly across desktop and fullscreen viewports (1280px & 1728px)',
    (tester) async {
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final api = _createMockApi();
      addTearDown(api.close);

      final wideManageApi = EducationApi(
        baseUrl: 'https://example.test',
        publicClient: MockClient((_) async => http.Response('{}', 200)),
        authClient: MockClient((request) async {
          if (request.url.path == '/api/education/manage/articles/') {
            return http.Response(
              jsonEncode({
                'count': 4,
                'results': [
                  for (int i = 1; i <= 4; i++)
                    {
                      'id': i,
                      'slug': 'artikel-$i',
                      'title': 'Artikel Desktop $i',
                      'summary': 'Ringkasan artikel $i',
                      'body': 'Isi artikel $i',
                      'category': 'panduan',
                      'category_label': 'Panduan',
                      'is_published': true,
                    },
                ],
              }),
              200,
            );
          }
          return http.Response(jsonEncode({'count': 0, 'results': []}), 200);
        }),
      );
      addTearDown(wideManageApi.close);

      // 1. Desktop (1280x800): ArticleListPage toolbar inline & EventDetailPage side-by-side
      tester.view.physicalSize = const Size(1280, 800);

      await tester.pumpWidget(_wrap(ArticleListPage(api: api)));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(
        tester.getCenter(find.widgetWithText(ChoiceChip, 'Semua')).dy,
        closeTo(tester.getCenter(find.byType(TextField)).dy, 12),
      );

      await tester.pumpWidget(
        _wrap(
          EventDetailPage(
            api: api,
            mapTileProvider: _MemoryTileProvider(),
            event: EducationEvent(
              id: 11,
              title: 'Lokakarya Daur Ulang',
              startAt: DateTime(2026, 12, 12, 9),
              locationName: 'Komunitas Aksi Hijau',
              locationLatitude: -6.3645,
              locationLongitude: 106.8286,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(
        tester.getTopLeft(find.text('Pratinjau Lokasi')).dx,
        greaterThan(tester.getTopLeft(find.text('Waktu pelaksanaan')).dx + 200),
      );

      // 2. Fullscreen macOS/desktop (1728x1080): fluid width, compact toolbar CTA, 4-column manage row
      tester.view.physicalSize = const Size(1728, 1080);

      await tester.pumpWidget(_wrap(Scaffold(body: EducationPage(api: api))));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final kelolaRect = tester.getRect(
        find.ancestor(
          of: find.text('Kelola'),
          matching: find.byType(OutlinedButton),
        ),
      );
      expect(kelolaRect.right, greaterThan(1500));

      await tester.pumpWidget(_wrap(EducationManagePage(api: wideManageApi)));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final addRect = tester.getRect(
        find.ancestor(
          of: find.text('Tulis artikel'),
          matching: find.byType(FilledButton),
        ),
      );
      expect(addRect.width, lessThan(400));

      final p1 = tester.getTopLeft(find.text('Artikel Desktop 1'));
      final p2 = tester.getTopLeft(find.text('Artikel Desktop 2'));
      final p3 = tester.getTopLeft(find.text('Artikel Desktop 3'));
      final p4 = tester.getTopLeft(find.text('Artikel Desktop 4'));
      expect(p1.dy, closeTo(p2.dy, 24));
      expect(p1.dy, closeTo(p3.dy, 24));
      expect(p1.dy, closeTo(p4.dy, 24));
      expect(p2.dx, greaterThan(p1.dx + 200));
      expect(p3.dx, greaterThan(p2.dx + 200));
      expect(p4.dx, greaterThan(p3.dx + 200));
    },
  );
}
