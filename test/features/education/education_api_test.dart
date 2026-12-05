import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:kelolakita_mobile/features/education/education_api.dart';
import 'package:kelolakita_mobile/features/education/education_models.dart';

void main() {
  const origin = 'https://rafa-darussalam-kelolakita.pws.cs.ui.ac.id';

  group('Education models', () {
    test('models parse nullable or minimal payloads safely', () {
      final article = EducationArticle.fromJson({
        'slug': 'tes-artikel',
        'title': 'Tes Artikel',
        'summary': 'Ringkasan',
        'category_label': 'Panduan',
      });
      expect(article.readMinutes, 1);
      expect(article.category, 'panduan');

      final event = EducationEvent.fromJson({
        'id': 3,
        'title': 'Agenda Bersih',
        'start_at': '2026-12-20T09:00:00+07:00',
        'location_name': 'Komunitas A',
      });
      expect(event.id, 3);
      expect(event.endAt, isNull);

      final partner = EducationPartner.fromJson({
        'id': 'p1',
        'name': 'Panti Harapan',
        'category': 'panti_asuhan',
        'category_label': 'Panti Asuhan',
      });
      expect(partner.cityLabel, '');
      expect(kReusableProducts.length, 4);
    });
  });

  group('EducationApi URL & public endpoints', () {
    test('normalizeUrl upgrades same-host HTTP to HTTPS and resolves relative paths', () {
      final api = EducationApi(
        baseUrl: origin,
        publicClient: MockClient((_) async => http.Response('{}', 200)),
        authClient: MockClient((_) async => http.Response('{}', 200)),
      );
      addTearDown(api.close);

      expect(
        api.normalizeUrl(
          'http://rafa-darussalam-kelolakita.pws.cs.ui.ac.id/static/cover.webp',
        ),
        'https://rafa-darussalam-kelolakita.pws.cs.ui.ac.id/static/cover.webp',
      );
      expect(
        api.normalizeUrl('/media/education/articles/test.jpg'),
        'https://rafa-darussalam-kelolakita.pws.cs.ui.ac.id/media/education/articles/test.jpg',
      );
      expect(
        api.normalizeUrl('http://external.example.com/pic.jpg'),
        'http://external.example.com/pic.jpg',
      );
      expect(
        api.staticAssetUrl('images/education/products/tote-bag-kain.jpg'),
        'https://rafa-darussalam-kelolakita.pws.cs.ui.ac.id/static/images/education/products/tote-bag-kain.jpg',
      );
    });

    test('fetchArticles forwards query/category and normalizes cover and next URL', () async {
      late Uri capturedUri;
      final publicClient = MockClient((request) async {
        capturedUri = request.url;
        return http.Response(
          jsonEncode({
            'count': 2,
            'next':
                'http://rafa-darussalam-kelolakita.pws.cs.ui.ac.id/api/education/articles/?page=2',
            'previous': null,
            'results': [
              {
                'slug': 'kurangi-plastik',
                'title': 'Kurangi Plastik',
                'summary': 'Ringkasan singkat',
                'category': 'reduce',
                'category_label': 'Pengurangan sampah',
                'published_at': '2026-11-20T09:00:00Z',
                'read_minutes': 3,
                'cover_url':
                    'http://rafa-darussalam-kelolakita.pws.cs.ui.ac.id/static/a.webp',
              },
            ],
          }),
          200,
        );
      });
      final api = EducationApi(
        baseUrl: origin,
        publicClient: publicClient,
        authClient: MockClient((_) async => http.Response('{}', 200)),
      );
      addTearDown(api.close);

      final result = await api.fetchArticles(query: 'plastik', category: 'reduce');
      expect(capturedUri.queryParameters['q'], 'plastik');
      expect(capturedUri.queryParameters['category'], 'reduce');
      expect(
        result.next,
        'https://rafa-darussalam-kelolakita.pws.cs.ui.ac.id/api/education/articles/?page=2',
      );
      expect(
        result.results.single.coverUrl,
        'https://rafa-darussalam-kelolakita.pws.cs.ui.ac.id/static/a.webp',
      );
      expect(result.results.single.category, 'reduce');
    });

    test('fetchDistributions parses stats and falls back when stats absent', () async {
      final apiWithStats = EducationApi(
        baseUrl: origin,
        publicClient: MockClient((_) async {
          return http.Response(
            jsonEncode({
              'count': 2,
              'next': null,
              'previous': null,
              'stats': {
                'total_records': 12,
                'total_quantity': 85,
                'total_destinations': 4,
              },
              'results': [
                {
                  'id': 5,
                  'item_name': 'Buku bacaan',
                  'description': 'Layak baca',
                  'quantity': 10,
                  'distributed_at': '2026-11-18',
                  'destination_name': 'Panti Harapan',
                  'destination_category': 'Panti Asuhan',
                },
              ],
            }),
            200,
          );
        }),
        authClient: MockClient((_) async => http.Response('{}', 200)),
      );
      addTearDown(apiWithStats.close);

      final withStats = await apiWithStats.fetchDistributions();
      expect(withStats.stats.totalRecords, 12);
      expect(withStats.stats.totalQuantity, 85);
      expect(withStats.stats.totalDestinations, 4);
      expect(withStats.page.results.single.destinationCategory, 'Panti Asuhan');

      final apiNoStats = EducationApi(
        baseUrl: origin,
        publicClient: MockClient((_) async {
          return http.Response(
            jsonEncode({
              'count': 1,
              'next': null,
              'previous': null,
              'results': [
                {
                  'id': 6,
                  'item_name': 'Tas kain',
                  'quantity': 7,
                  'distributed_at': '2026-11-19',
                  'destination_name': 'Komunitas Hijau',
                },
              ],
            }),
            200,
          );
        }),
        authClient: MockClient((_) async => http.Response('{}', 200)),
      );
      addTearDown(apiNoStats.close);

      final fallback = await apiNoStats.fetchDistributions();
      expect(fallback.stats.totalRecords, 1);
      expect(fallback.stats.totalQuantity, 7);
      expect(fallback.stats.totalDestinations, 1);
    });

    test('fetchEventDetail and fetchPartners parse full metadata and throw EducationApiException on error', () async {
      final api = EducationApi(
        baseUrl: origin,
        publicClient: MockClient((request) async {
          if (request.url.path == '/api/education/events/18/') {
            return http.Response(
              jsonEncode({
                'id': 18,
                'title': 'Lokakarya Guna Ulang',
                'description': 'Membawa tas kain',
                'start_at': '2026-12-10T09:00:00+07:00',
                'end_at': '2026-12-10T11:30:00+07:00',
                'location_name': 'Komunitas Hijau',
                'location_address': 'Jl. Melati 10',
                'location_city': 'Depok',
                'location_category': 'Komunitas',
              }),
              200,
            );
          }
          if (request.url.path == '/api/education/partners/') {
            return http.Response(
              jsonEncode({
                'count': 1,
                'results': [
                  {
                    'id': 'loc-1',
                    'name': 'Panti Ananda',
                    'category': 'panti_asuhan',
                    'category_label': 'Panti Asuhan',
                    'address': 'Jl. Mawar 1',
                    'city': 'Jakarta Selatan',
                    'province': 'DKI Jakarta',
                    'open_hours': '08.00-16.00',
                    'contact_person': '0812345',
                  },
                ],
              }),
              200,
            );
          }
          return http.Response(jsonEncode({'detail': 'Not found'}), 404);
        }),
        authClient: MockClient((_) async => http.Response('{}', 200)),
      );
      addTearDown(api.close);

      final event = await api.fetchEventDetail(18);
      expect(event.locationAddress, 'Jl. Melati 10');
      expect(event.locationCity, 'Depok');

      final partners = await api.fetchPartners(category: 'panti_asuhan');
      expect(partners.results.single.cityLabel, 'Jakarta Selatan, DKI Jakarta');

      await expectLater(
        () => api.fetchArticleDetail('missing'),
        throwsA(
          isA<EducationApiException>().having((e) => e.statusCode, 'statusCode', 404),
        ),
      );
    });

    test('falls back to cached public JSON when offline and throws after clearCache', () async {
      var failOffline = false;
      final api = EducationApi(
        baseUrl: origin,
        publicClient: MockClient((request) async {
          if (failOffline) {
            throw http.ClientException('Network down');
          }
          return http.Response(
            jsonEncode({
              'count': 1,
              'next': null,
              'previous': null,
              'results': [
                {
                  'slug': 'artikel-cache',
                  'title': 'Artikel Cache Offline',
                  'summary': 'Ringkasan cache',
                  'category': 'panduan',
                  'category_label': 'Panduan',
                },
              ],
            }),
            200,
          );
        }),
        authClient: MockClient((_) async => http.Response('{}', 200)),
      );
      addTearDown(api.close);

      final initial = await api.fetchArticles();
      expect(initial.results.single.title, 'Artikel Cache Offline');

      failOffline = true;
      final cached = await api.fetchArticles();
      expect(cached.results.single.title, 'Artikel Cache Offline');

      api.clearCache();
      await expectLater(
        () => api.fetchArticles(),
        throwsA(isA<EducationApiException>()),
      );
    });
  });

  group('EducationApi staff auth & CRUD', () {
    test('staffLogin extracts CSRF/cookies and sends X-CSRFToken on CRUD POST', () async {
      String? capturedCookieOnCreate;
      String? capturedCsrfOnCreate;
      String? capturedBodyOnCreate;

      final authClient = MockClient((request) async {
        if (request.url.path == '/accounts/login/' && request.method == 'GET') {
          return http.Response(
            '<form><input type="hidden" name="csrfmiddlewaretoken" value="login-csrf-1"></form>',
            200,
            headers: {'set-cookie': 'csrftoken=cookie-csrf-1; Path=/'},
          );
        }
        if (request.url.path == '/accounts/login/' && request.method == 'POST') {
          return http.Response(
            '',
            302,
            headers: {
              'set-cookie':
                  'sessionid=sess-abc; HttpOnly; Path=/, csrftoken=cookie-csrf-2; Path=/',
            },
          );
        }
        if (request.url.path == '/api/education/staff/status/') {
          return http.Response(
            jsonEncode({
              'authenticated': true,
              'is_staff': true,
              'username': 'admin_edu',
            }),
            200,
          );
        }
        if (request.url.path == '/api/education/manage/articles/' &&
            request.method == 'POST') {
          capturedCookieOnCreate = request.headers['cookie'];
          capturedCsrfOnCreate = request.headers['x-csrftoken'];
          capturedBodyOnCreate = request.body;
          return http.Response(
            jsonEncode({
              'id': 42,
              'slug': 'panduan-baru',
              'title': 'Panduan Baru',
              'summary': 'Ringkasan',
              'body': 'Isi',
              'category': 'panduan',
              'category_label': 'Panduan',
              'is_published': true,
              'read_minutes': 1,
              'cover_url': '$origin/static/cover.webp',
            }),
            201,
          );
        }
        return http.Response('{}', 404);
      });

      final api = EducationApi(
        baseUrl: origin,
        publicClient: MockClient((_) async => http.Response('{}', 200)),
        authClient: authClient,
      );
      addTearDown(api.close);

      final status = await api.staffLogin('admin_edu', 'secret123');
      expect(status.isStaff, isTrue);
      expect(status.username, 'admin_edu');

      final created = await api.createArticle({
        'title': 'Panduan Baru',
        'summary': 'Ringkasan',
        'body': 'Isi',
        'category': 'panduan',
        'is_published': true,
      });
      expect(created.id, 42);
      expect(capturedCsrfOnCreate, 'cookie-csrf-2');
      expect(capturedCookieOnCreate, contains('sessionid=sess-abc'));
      expect(jsonDecode(capturedBodyOnCreate!), containsPair('title', 'Panduan Baru'));
    });

    test('forbidden or validation errors surface EducationApiException', () async {
      final api = EducationApi(
        baseUrl: origin,
        publicClient: MockClient((_) async => http.Response('{}', 200)),
        authClient: MockClient((request) async {
          if (request.url.path == '/accounts/login/') {
            return http.Response(
              '<input name="csrfmiddlewaretoken" value="tok">',
              200,
            );
          }
          if (request.url.path == '/api/education/manage/events/' &&
              request.method == 'POST') {
            return http.Response(
              jsonEncode({
                'end_at': ['Waktu selesai tidak boleh lebih awal.'],
              }),
              400,
            );
          }
          return http.Response(jsonEncode({'detail': 'Forbidden'}), 403);
        }),
      );
      addTearDown(api.close);

      await expectLater(
        () => api.fetchManageArticles(),
        throwsA(
          isA<EducationApiException>().having((e) => e.statusCode, 'statusCode', 403),
        ),
      );

      await expectLater(
        () => api.createEvent({'title': 'Tes'}),
        throwsA(
          isA<EducationApiException>()
              .having((e) => e.statusCode, 'statusCode', 400)
              .having(
                (e) => e.message,
                'message',
                contains('Waktu selesai tidak boleh lebih awal.'),
              ),
        ),
      );
    });
  });
}
