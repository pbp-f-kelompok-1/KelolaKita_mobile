import 'dart:convert';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:kelolakita_mobile/features/account/account_api.dart';
import 'package:kelolakita_mobile/features/account/account_controller.dart';
import 'package:kelolakita_mobile/features/account/account_transport.dart';
import 'package:kelolakita_mobile/features/account/session_store.dart';
import 'package:kelolakita_mobile/features/education/article_detail_page.dart';
import 'package:kelolakita_mobile/features/education/article_list_page.dart';
import 'package:kelolakita_mobile/features/education/distribution_list_page.dart';
import 'package:kelolakita_mobile/features/education/education_api.dart';
import 'package:kelolakita_mobile/features/education/education_theme.dart';
import 'package:kelolakita_mobile/features/education/event_detail_page.dart';
import 'package:kelolakita_mobile/features/education/partner_list_page.dart';
import 'package:kelolakita_mobile/features/home/home_assets.dart';
import 'package:kelolakita_mobile/features/home/home_page.dart';
import 'package:kelolakita_mobile/features/home/widgets/home_closing_cta.dart';
import 'package:kelolakita_mobile/features/home/widgets/home_header.dart';
import 'package:kelolakita_mobile/features/home/widgets/home_hero_card.dart';
import 'package:kelolakita_mobile/features/home/widgets/home_highlights_section.dart';
import 'package:kelolakita_mobile/features/home/widgets/home_member_banner.dart';
import 'package:kelolakita_mobile/features/home/widgets/home_quick_actions.dart';
import 'package:kelolakita_mobile/features/home/widgets/home_shared_widgets.dart';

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

Widget _wrap(Widget child) => MaterialApp(
  theme: _testTheme(),
  home: Scaffold(body: child),
);

EducationApi _createHomeApi({bool Function()? shouldFailAll}) {
  const origin = 'https://example.test';
  final publicClient = MockClient((request) async {
    if (shouldFailAll != null && shouldFailAll()) {
      return http.Response(jsonEncode({'detail': 'Server gangguan'}), 500);
    }
    switch (request.url.path) {
      case '/api/education/distributions/':
        return http.Response(
          jsonEncode({
            'count': 12,
            'next': null,
            'previous': null,
            'stats': {
              'total_records': 12,
              'total_quantity': 1223,
              'total_destinations': 8,
            },
            'results': [
              {
                'id': 7,
                'item_name': 'Buku Pelajaran SMA',
                'description': 'Kondisi sangat baik untuk siswa.',
                'quantity': 24,
                'status': 'delivered',
                'status_label': 'Tersalurkan',
                'distributed_at': '2026-12-01',
                'destination_name': 'Panti Ananda',
                'destination_category': 'Panti Asuhan',
              },
            ],
          }),
          200,
        );
      case '/api/education/partners/':
        return http.Response(
          jsonEncode({
            'count': 52,
            'next': null,
            'previous': null,
            'results': [
              {
                'id': 'loc-1',
                'name': 'Panti Ananda',
                'category': 'panti_asuhan',
                'category_label': 'Panti Asuhan',
                'description': 'Menerima buku dan pakaian layak.',
                'address': 'Jl. Melati No. 5',
                'city': 'Depok',
                'latitude': -6.3645,
                'longitude': 106.8286,
              },
            ],
          }),
          200,
        );
      case '/api/education/articles/':
        return http.Response(
          jsonEncode({
            'count': 51,
            'next': null,
            'previous': null,
            'results': [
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
            ],
          }),
          200,
        );
      case '/api/education/articles/pilah-plastik/':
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
      case '/api/education/events/':
        return http.Response(
          jsonEncode({
            'count': 49,
            'next': null,
            'previous': null,
            'results': [
              {
                'id': 11,
                'title': 'Workshop Memilah Sampah',
                'description': 'Diskusi dan praktik pilah sampah.',
                'start_at': '2026-12-12T09:00:00+07:00',
                'end_at': '2026-12-12T11:00:00+07:00',
                'location_name': 'Panti Asuhan Bina Keluarga',
                'location_city': 'Depok',
                'location_latitude': -6.3645,
                'location_longitude': 106.8286,
              },
            ],
          }),
          200,
        );
      case '/api/education/events/11/':
        return http.Response(
          jsonEncode({
            'id': 11,
            'title': 'Workshop Memilah Sampah',
            'description': 'Diskusi dan praktik pilah sampah.',
            'start_at': '2026-12-12T09:00:00+07:00',
            'end_at': '2026-12-12T11:00:00+07:00',
            'location_name': 'Panti Asuhan Bina Keluarga',
            'location_address': 'Jl. Margonda No. 12',
            'location_city': 'Depok',
            'location_category': 'Panti Asuhan',
            'location_latitude': -6.3645,
            'location_longitude': 106.8286,
          }),
          200,
        );
      default:
        return http.Response('{}', 404);
    }
  });

  return EducationApi(
    baseUrl: origin,
    publicClient: publicClient,
    authClient: MockClient((_) async => http.Response('{}', 200)),
  );
}

void main() {
  testWidgets(
    'HomePage renders hero, 3d asset icons, live impact metrics, 3R paths, and highlights cleanly',
    (tester) async {
      final api = _createHomeApi();
      addTearDown(api.close);

      await tester.pumpWidget(_wrap(HomePage(api: api)));
      await tester.pumpAndSettle();

      expect(find.text('KelolaKita'), findsOneWidget);
      expect(
        find.text('Kelola barang dan sampah lebih terarah'),
        findsOneWidget,
      );
      expect(find.text('1223'), findsOneWidget);
      expect(find.text('52'), findsOneWidget);
      expect(find.text('51'), findsOneWidget);
      expect(find.text('49'), findsOneWidget);

      expect(find.text('Recycle'), findsOneWidget);
      expect(find.text('Reuse'), findsOneWidget);
      expect(find.text('Reduce'), findsOneWidget);

      expect(find.text('Panduan Memilah Plastik'), findsOneWidget);
      expect(find.text('Workshop Memilah Sampah'), findsOneWidget);
      expect(find.text('Buku Pelajaran SMA'), findsOneWidget);

      expect(find.textContaining('·'), findsNothing);
      expect(find.textContaining('•'), findsNothing);

      final assetPaths = tester
          .widgetList<Image>(find.byType(Image))
          .map((image) => image.image)
          .whereType<AssetImage>()
          .map((asset) => asset.assetName)
          .toSet();

      expect(
        assetPaths,
        containsAll([
          HomeAssets.brandLeafIcon,
          HomeAssets.heroArtwork,
          HomeAssets.submitIcon,
          HomeAssets.locationIcon,
          HomeAssets.scheduleIcon,
          HomeAssets.eduArticleIcon,
          HomeAssets.distributionIcon,
          HomeAssets.partnerIcon,
          HomeAssets.agendaIcon,
          HomeAssets.recycleIcon,
          HomeAssets.reuseIcon,
          HomeAssets.reduceIcon,
        ]),
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'HomePage displays inline retry notice on failure and recovers cleanly',
    (tester) async {
      var fail = true;
      final api = _createHomeApi(shouldFailAll: () => fail);
      addTearDown(api.close);

      await tester.pumpWidget(_wrap(HomePage(api: api)));
      await tester.pumpAndSettle();

      expect(find.byType(HomeInlineNotice), findsOneWidget);
      expect(find.text('—'), findsNWidgets(4));

      fail = false;
      final retryButton = find.descendant(
        of: find.byType(HomeInlineNotice),
        matching: find.text('Muat ulang'),
      );
      await tester.ensureVisible(retryButton);
      await tester.tap(retryButton);
      await tester.pumpAndSettle();

      expect(find.byType(HomeInlineNotice), findsNothing);
      expect(find.text('1223'), findsOneWidget);
      expect(find.text('52'), findsOneWidget);
      expect(find.text('51'), findsOneWidget);
      expect(find.text('49'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'HomePage triggers cross-tab navigation callbacks for quick actions and CTAs',
    (tester) async {
      final api = _createHomeApi();
      addTearDown(api.close);
      final tappedTabs = <int>[];

      await tester.pumpWidget(
        _wrap(
          HomePage(
            api: api,
            onOpenProfile: () => tappedTabs.add(HomeTabIndex.profil),
            onSelectTab: tappedTabs.add,
          ),
        ),
      );
      await tester.pumpAndSettle();

      Future<void> tapAndCheck(Finder finder, int expectedTab) async {
        await tester.ensureVisible(finder);
        await tester.tap(finder);
        await tester.pumpAndSettle();
        expect(tappedTabs.last, expectedTab);
      }

      await tapAndCheck(
        find.descendant(
          of: find.byType(HomeQuickActions),
          matching: find.text('Ajukan barang'),
        ),
        HomeTabIndex.ajukan,
      );
      await tapAndCheck(
        find.descendant(
          of: find.byType(HomeQuickActions),
          matching: find.text('Titik setoran'),
        ),
        HomeTabIndex.lokasi,
      );
      await tapAndCheck(
        find.descendant(
          of: find.byType(HomeQuickActions),
          matching: find.text('Jadwal setor'),
        ),
        HomeTabIndex.jadwal,
      );
      await tapAndCheck(
        find.descendant(
          of: find.byType(HomeQuickActions),
          matching: find.text('Edukasi 3R'),
        ),
        HomeTabIndex.edukasi,
      );
      await tapAndCheck(
        find.descendant(
          of: find.byType(HomeHeader),
          matching: find.byTooltip('Profil'),
        ),
        HomeTabIndex.profil,
      );
      await tapAndCheck(
        find.descendant(
          of: find.byType(HomeHeroCard),
          matching: find.text('Mulai pengajuan'),
        ),
        HomeTabIndex.ajukan,
      );
      await tapAndCheck(
        find.descendant(
          of: find.byType(HomeHeroCard),
          matching: find.text('Lihat titik setoran'),
        ),
        HomeTabIndex.lokasi,
      );
      await tapAndCheck(
        find.descendant(
          of: find.byType(HomeClosingCta),
          matching: find.text('Atur jadwal setor'),
        ),
        HomeTabIndex.jadwal,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'HomePage opens Education detail and list routes from highlights and stats',
    (tester) async {
      final api = _createHomeApi();
      addTearDown(api.close);

      await tester.pumpWidget(
        _wrap(HomePage(api: api, mapTileProvider: _MemoryTileProvider())),
      );
      await tester.pumpAndSettle();

      Future<void> openAndReturn(Finder trigger, Type expectedPage) async {
        await tester.ensureVisible(trigger);
        await tester.tap(trigger);
        await tester.pumpAndSettle();
        expect(find.byType(expectedPage), findsOneWidget);
        await tester.pageBack();
        await tester.pumpAndSettle();
      }

      await openAndReturn(
        find.descendant(
          of: find.byType(HomeHighlightsSection),
          matching: find.text('Panduan Memilah Plastik'),
        ),
        ArticleDetailPage,
      );
      await openAndReturn(
        find.descendant(
          of: find.byType(HomeHighlightsSection),
          matching: find.text('Workshop Memilah Sampah'),
        ),
        EventDetailPage,
      );
      await openAndReturn(
        find.text('Barang tersalurkan'),
        DistributionListPage,
      );
      await openAndReturn(find.text('Mitra aktif'), PartnerListPage);
      await openAndReturn(find.text('Panduan terbit'), ArticleListPage);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'HomePage updates header greeting and member banner across AccountController lifecycle',
    (tester) async {
      const origin = 'https://example.test';
      final store = _MemorySessionStore();
      final transport = AccountTransport(
        baseUrl: origin,
        store: store,
        client: MockClient((request) async {
          final path = request.url.path;
          if (path == '/api/v1/accounts/csrf/') {
            return http.Response(jsonEncode({'csrf_token': 'tok-1'}), 200);
          }
          if (path == '/api/v1/accounts/login/') {
            return http.Response(
              jsonEncode({
                'account': {
                  'id': 9,
                  'username': 'devan',
                  'first_name': 'Devan',
                  'last_name': 'Pratama',
                  'email': 'devan@example.com',
                  'full_name': 'Devan Pratama',
                  'is_active': true,
                  'profile': {
                    'role': 'manager',
                    'phone_number': '',
                    'address': '',
                    'avatar_url': '',
                    'updated_at': '2026-12-08T10:00:00+07:00',
                  },
                },
                'csrf_token': 'tok-2',
              }),
              200,
            );
          }
          if (path == '/api/v1/accounts/logout/') {
            return http.Response('', 204);
          }
          return http.Response('{}', 200);
        }),
      );

      final account = AccountController(AccountApi(transport: transport));
      addTearDown(account.dispose);

      final api = _createHomeApi();
      addTearDown(api.close);

      final tappedTabs = <int>[];
      await tester.pumpWidget(
        _wrap(
          HomePage(
            api: api,
            accountController: account,
            onOpenProfile: () => tappedTabs.add(HomeTabIndex.profil),
            onSelectTab: tappedTabs.add,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byTooltip('Profil'), findsOneWidget);
      expect(find.byType(HomeMemberBanner), findsNothing);

      final loggedIn = await account.login('devan', 'pass12345');
      expect(loggedIn, isTrue);
      await tester.pumpAndSettle();

      expect(find.text('Masuk akun'), findsNothing);
      expect(find.text('Halo, Devan'), findsOneWidget);
      expect(find.byType(HomeMemberBanner), findsOneWidget);
      expect(find.text('Pengelola'), findsOneWidget);
      expect(find.text('Devan Pratama'), findsOneWidget);

      await tester.ensureVisible(find.text('Cek jadwal'));
      await tester.tap(find.text('Cek jadwal'));
      await tester.pumpAndSettle();
      expect(tappedTabs.last, HomeTabIndex.jadwal);

      expect(find.text('Akun saya'), findsNothing);
      await tester.ensureVisible(find.byTooltip('Profil'));
      await tester.tap(find.byTooltip('Profil'));
      await tester.pumpAndSettle();
      expect(tappedTabs.last, HomeTabIndex.profil);

      await account.logout();
      await tester.pumpAndSettle();

      expect(find.byTooltip('Profil'), findsOneWidget);
      expect(find.byType(HomeMemberBanner), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Beranda adapts cleanly across 320px scaled, mobile, tablet, desktop, and 1728px fullscreen',
    (tester) async {
      const origin = 'https://example.test';
      final store = _MemorySessionStore();
      final transport = AccountTransport(
        baseUrl: origin,
        store: store,
        client: MockClient((request) async {
          if (request.url.path == '/api/v1/accounts/csrf/') {
            return http.Response(jsonEncode({'csrf_token': 'tok-1'}), 200);
          }
          if (request.url.path == '/api/v1/accounts/login/') {
            return http.Response(
              jsonEncode({
                'account': {
                  'id': 9,
                  'username': 'devan',
                  'first_name': 'Devan',
                  'last_name': 'Pratama',
                  'email': 'devan@example.com',
                  'full_name': 'Devan Pratama',
                  'is_active': true,
                  'profile': {
                    'role': 'partner',
                    'phone_number': '',
                    'address': '',
                    'avatar_url': '',
                    'updated_at': '2026-12-08T10:00:00+07:00',
                  },
                },
                'csrf_token': 'tok-2',
              }),
              200,
            );
          }
          return http.Response('{}', 200);
        }),
      );
      final account = AccountController(AccountApi(transport: transport));
      addTearDown(account.dispose);
      await account.login('devan', 'pass12345');

      final api = _createHomeApi();
      addTearDown(api.close);

      const viewports = [
        (size: Size(320, 568), scale: 1.25),
        (size: Size(320, 568), scale: 2.0),
        (size: Size(390, 844), scale: 1.0),
        (size: Size(600, 900), scale: 1.0),
        (size: Size(1024, 768), scale: 1.0),
        (size: Size(1280, 800), scale: 1.0),
        (size: Size(1728, 1080), scale: 1.0),
      ];

      addTearDown(tester.view.reset);

      for (final vp in viewports) {
        tester.view.devicePixelRatio = 1.0;
        tester.view.physicalSize = vp.size;

        await tester.pumpWidget(
          _wrap(
            Builder(
              builder: (context) => MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(textScaler: TextScaler.linear(vp.scale)),
                child: HomePage(
                  key: ValueKey(
                    '${vp.size.width}x${vp.size.height}_${vp.scale}',
                  ),
                  api: api,
                  accountController: account,
                  mapTileProvider: _MemoryTileProvider(),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          tester.takeException(),
          isNull,
          reason: 'Initial render failed at ${vp.size} scale ${vp.scale}',
        );

        await tester.ensureVisible(
          find.text('Siap mengelola barang dengan lebih terarah?'),
        );
        await tester.pumpAndSettle();
        expect(
          find.text('Siap mengelola barang dengan lebih terarah?'),
          findsOneWidget,
        );
        expect(
          tester.takeException(),
          isNull,
          reason: 'Scrolled render failed at ${vp.size} scale ${vp.scale}',
        );

        if (vp.size.width >= 1280) {
          final recyclePos = tester.getTopLeft(find.text('Recycle'));
          final reusePos = tester.getTopLeft(find.text('Reuse'));
          final reducePos = tester.getTopLeft(find.text('Reduce'));
          expect(recyclePos.dy, closeTo(reusePos.dy, 24));
          expect(reusePos.dy, closeTo(reducePos.dy, 24));
          expect(reusePos.dx, greaterThan(recyclePos.dx + 200));
          expect(reducePos.dx, greaterThan(reusePos.dx + 200));
        }

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
      }
    },
  );
}
