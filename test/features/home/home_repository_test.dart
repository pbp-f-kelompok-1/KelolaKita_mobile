import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:kelolakita_mobile/features/education/education_api.dart';
import 'package:kelolakita_mobile/features/home/home_assets.dart';
import 'package:kelolakita_mobile/features/home/home_models.dart';
import 'package:kelolakita_mobile/features/home/home_repository.dart';

void main() {
  const origin = 'https://example.test';

  test(
    'HomeRepository aggregates live public metrics and latest highlights',
    () async {
      final api = EducationApi(
        baseUrl: origin,
        publicClient: MockClient((request) async {
          switch (request.url.path) {
            case '/api/education/distributions/':
              return http.Response(
                jsonEncode({
                  'count': 12,
                  'stats': {
                    'total_records': 12,
                    'total_quantity': 1223,
                    'total_destinations': 8,
                  },
                  'results': [
                    {
                      'id': 5,
                      'item_name': 'Buku Pelajaran SMA',
                      'quantity': 24,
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
                jsonEncode({'count': 52, 'results': []}),
                200,
              );
            case '/api/education/articles/':
              return http.Response(
                jsonEncode({
                  'count': 51,
                  'results': [
                    {
                      'slug': 'pilah-sampah-dapur',
                      'title': 'Mengurangi Sampah Dapur',
                      'summary': 'Panduan praktis keluarga.',
                      'category': 'reduce',
                      'category_label': 'Pengurangan sampah',
                      'published_at': '2026-12-05T08:00:00Z',
                    },
                  ],
                }),
                200,
              );
            case '/api/education/events/':
              return http.Response(
                jsonEncode({
                  'count': 49,
                  'results': [
                    {
                      'id': 11,
                      'title': 'Workshop Memilah Sampah',
                      'start_at': '2026-12-12T09:00:00+07:00',
                      'location_name': 'Panti Asuhan Bina Keluarga',
                    },
                  ],
                }),
                200,
              );
            default:
              return http.Response('{}', 404);
          }
        }),
        authClient: MockClient((_) async => http.Response('{}', 200)),
      );
      final repo = HomeRepository(api: api);
      addTearDown(() {
        repo.close();
        api.close();
      });

      final res = await repo.load();
      expect(res.isConfigMissing, isFalse);
      expect(res.statsUnavailable, isFalse);
      expect(res.noticeMessage, isNull);
      expect(res.snapshot.stats.distributedItems, 1223);
      expect(res.snapshot.stats.activePartners, 52);
      expect(res.snapshot.stats.publishedArticles, 51);
      expect(res.snapshot.stats.upcomingEvents, 49);
      expect(res.snapshot.latestArticle?.title, 'Mengurangi Sampah Dapur');
      expect(res.snapshot.nextEvent?.title, 'Workshop Memilah Sampah');
      expect(res.snapshot.latestDistribution?.itemName, 'Buku Pelajaran SMA');
      expect(res.snapshot.hasAnyHighlight, isTrue);
    },
  );

  test('HomeRepository tolerates partial failures and ignores optional 404 endpoints', () async {
    final api = EducationApi(
      baseUrl: origin,
      publicClient: MockClient((request) async {
        if (request.url.path == '/api/education/partners/') {
          return http.Response('{}', 404);
        }
        if (request.url.path == '/api/education/events/') {
          return http.Response(jsonEncode({'detail': 'Server sibuk'}), 500);
        }
        if (request.url.path == '/api/education/articles/') {
          return http.Response(jsonEncode({'count': 7, 'results': []}), 200);
        }
        return http.Response(
          jsonEncode({
            'count': 1,
            'stats': {
              'total_records': 1,
              'total_quantity': 15,
              'total_destinations': 1,
            },
            'results': [],
          }),
          200,
        );
      }),
      authClient: MockClient((_) async => http.Response('{}', 200)),
    );
    final repo = HomeRepository(api: api);
    addTearDown(() {
      repo.close();
      api.close();
    });

    final res = await repo.load();
    expect(res.statsUnavailable, isFalse);
    expect(res.snapshot.stats.publishedArticles, 7);
    expect(res.snapshot.stats.distributedItems, 15);
    expect(res.snapshot.stats.activePartners, 0);
    expect(res.noticeMessage, contains('Sebagian ringkasan'));
  });

  test(
    'HomeRepository handles unconfigured API_BASE_URL cleanly without throwing',
    () async {
      final api = EducationApi(
        baseUrl: '',
        publicClient: MockClient((_) async => http.Response('{}', 200)),
        authClient: MockClient((_) async => http.Response('{}', 200)),
      );
      final repo = HomeRepository(api: api);
      addTearDown(() {
        repo.close();
        api.close();
      });

      final res = await repo.load();
      expect(res.isConfigMissing, isTrue);
      expect(res.statsUnavailable, isTrue);
      expect(res.noticeMessage, isNull);
      expect(res.snapshot.hasAnyHighlight, isFalse);
    },
  );

  test('Home 3R paths and quick actions avoid bottom-bar label collisions', () {
    const navBarLabels = {
      'Beranda',
      'Lokasi',
      'Ajukan',
      'Jadwal',
      'Edukasi',
      'Profil',
    };
    expect(kHomeQuickActions, hasLength(4));
    for (final action in kHomeQuickActions) {
      expect(navBarLabels.contains(action.label), isFalse);
      expect(action.iconAsset, startsWith('assets/images/'));
      expect(action.targetTabIndex, inInclusiveRange(0, HomeTabIndex.profil));
    }

    expect(kHome3rPaths.map((p) => p.title), ['Recycle', 'Reuse', 'Reduce']);
    for (final path in kHome3rPaths) {
      expect(path.bullets, isNotEmpty);
      expect(path.iconAsset, startsWith('assets/images/'));
    }
  });
}
