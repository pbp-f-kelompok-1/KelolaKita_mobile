import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:kelolakita_mobile/features/education/article_list_page.dart';
import 'package:kelolakita_mobile/features/education/distribution_list_page.dart';
import 'package:kelolakita_mobile/features/education/education_api.dart';
import 'package:kelolakita_mobile/features/education/education_manage_page.dart';
import 'package:kelolakita_mobile/features/education/education_models.dart';
import 'package:kelolakita_mobile/features/education/education_page.dart';
import 'package:kelolakita_mobile/features/education/education_theme.dart';
import 'package:kelolakita_mobile/features/education/event_list_page.dart';
import 'package:kelolakita_mobile/features/education/forms/article_form_page.dart';
import 'package:kelolakita_mobile/features/education/forms/distribution_form_page.dart';
import 'package:kelolakita_mobile/features/education/forms/event_form_page.dart';
import 'package:kelolakita_mobile/features/education/partner_list_page.dart';
import 'package:kelolakita_mobile/features/education/widgets/education_widgets.dart';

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
      return http.Response('<input name="csrfmiddlewaretoken" value="tok">', 200);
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
  testWidgets('EducationPage renders hero, stats, sections, products and recovers on retry', (
    tester,
  ) async {
    final api = _createMockApi(failPublicOnce: true);
    addTearDown(api.close);

    await tester.pumpWidget(_wrap(Scaffold(body: EducationPage(api: api))));
    await tester.pumpAndSettle();

    expect(find.text('Coba lagi'), findsOneWidget);
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();

    expect(find.text('Panduan Memilah Plastik'), findsOneWidget);
    expect(find.text('Baca panduan'), findsOneWidget);
    expect(find.byIcon(LucideIcons.bookOpen), findsWidgets);
    expect(find.byIcon(LucideIcons.calendarDays), findsOneWidget);
    expect(find.byIcon(LucideIcons.package), findsWidgets);
    expect(find.byIcon(LucideIcons.usersRound), findsWidgets);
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
  });

  testWidgets('ArticleListPage filters by category, paginates, and opens ArticleDetailPage', (
    tester,
  ) async {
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
  });

  testWidgets('EventListPage opens EventDetailPage with address metadata', (
    tester,
  ) async {
    final api = _createMockApi();
    addTearDown(api.close);

    await tester.pumpWidget(_wrap(EventListPage(api: api)));
    await tester.pumpAndSettle();

    expect(find.text('Lokakarya Daur Ulang'), findsOneWidget);
    await tester.tap(find.text('Lokakarya Daur Ulang'));
    await tester.pumpAndSettle();

    expect(find.text('Jl. Margonda No. 12'), findsOneWidget);
    expect(find.text('Depok'), findsOneWidget);
  });

  testWidgets('DistributionListPage renders 3 summary stats and ledger entries', (
    tester,
  ) async {
    final api = _createMockApi();
    addTearDown(api.close);

    await tester.pumpWidget(_wrap(DistributionListPage(api: api)));
    await tester.pumpAndSettle();

    expect(find.text('5'), findsOneWidget);
    expect(find.text('42'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
    expect(find.text('Buku Pelajaran SMA'), findsOneWidget);
  });

  testWidgets('PartnerListPage filters by category and opens detail bottom sheet', (
    tester,
  ) async {
    final api = _createMockApi();
    addTearDown(api.close);

    await tester.pumpWidget(_wrap(PartnerListPage(api: api)));
    await tester.pumpAndSettle();

    expect(find.text('Panti Ananda'), findsOneWidget);
    expect(find.text('Komunitas Aksi Hijau'), findsOneWidget);
    expect(find.byIcon(LucideIcons.houseHeart), findsOneWidget);
    expect(find.byIcon(LucideIcons.sprout), findsOneWidget);

    await tester.tap(find.text('Komunitas').first);
    await tester.pumpAndSettle();
    expect(find.text('Komunitas Aksi Hijau'), findsOneWidget);
    expect(find.text('Panti Ananda'), findsNothing);

    await tester.tap(find.text('Komunitas Aksi Hijau'));
    await tester.pumpAndSettle();
    expect(find.text('Komunitas penggerak reduce.'), findsOneWidget);
    expect(find.text('Jl. Kenanga No. 8'), findsWidgets);
    expect(find.text('0813000222'), findsOneWidget);
  });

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

    await tester.tap(find.text('Hapus'));
    await tester.pumpAndSettle();
    expect(find.text('Hapus data?'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Hapus'));
    await tester.pumpAndSettle();
    expect(deleted, isTrue);

    await tester.tap(find.text('Agenda'));
    await tester.pumpAndSettle();
    expect(find.text('Agenda Bersih Taman'), findsOneWidget);

    await tester.tap(find.text('Penyaluran'));
    await tester.pumpAndSettle();
    expect(find.text('Tas Kain'), findsOneWidget);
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
    expect(eduPartnerIcon('komunitas', 'Komunitas Warga'), LucideIcons.usersRound);
  });

  testWidgets('EducationPage and ArticleListPage adapt across mobile and tablet without middot slop', (
    tester,
  ) async {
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
    expect(
      find.descendant(
        of: find.byType(EduResponsiveGrid),
        matching: find.byType(Wrap),
      ),
      findsOneWidget,
    );
  });

  testWidgets('EducationManagePage rolls back optimistic delete when API fails', (
    tester,
  ) async {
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
  });
}
