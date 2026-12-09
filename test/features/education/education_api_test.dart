import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:kelolakita_mobile/features/account/account_api.dart';
import 'package:kelolakita_mobile/features/account/account_transport.dart';
import 'package:kelolakita_mobile/features/account/session_store.dart';
import 'package:kelolakita_mobile/features/education/education_api.dart';
import 'package:kelolakita_mobile/features/education/education_models.dart';

class _MemorySessionStore implements SessionStore {
  final Map<String, String> values = {};

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async => values[key] = value;

  @override
  Future<void> delete(String key) async => values.remove(key);
}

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
      expect(event.hasLocationCoordinates, isFalse);

      final geoEvent = EducationEvent.fromJson({
        'id': 4,
        'title': 'Agenda Peta',
        'start_at': '2026-12-20T09:00:00+07:00',
        'location_name': 'Bank Sampah',
        'location_latitude': -6.3645,
        'location_longitude': 106.8286,
      });
      expect(geoEvent.hasLocationCoordinates, isTrue);

      final badGeoEvent = EducationEvent.fromJson({
        'id': 5,
        'title': 'Agenda Invalid',
        'start_at': '2026-12-20T09:00:00+07:00',
        'location_name': 'Lokasi Salah',
        'location_latitude': 95.0,
        'location_longitude': 106.8,
      });
      expect(badGeoEvent.hasLocationCoordinates, isFalse);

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

    test(
      'fetchArticles forwards query/category and normalizes cover and next URL',
      () async {
        late Uri capturedUri;
        final publicClient = MockClient((request) async {
          capturedUri = request.url;
          return http.Response(
            jsonEncode({
              'count': 2,
              'next': 'http://rafa-darussalam-kelolakita.pws.cs.ui.ac.id/api/education/articles/?page=2',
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
                  'cover_url': 'http://rafa-darussalam-kelolakita.pws.cs.ui.ac.id/static/a.webp',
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

        final result = await api.fetchArticles(
          query: 'plastik',
          category: 'reduce',
        );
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
      },
    );

    test(
      'fetchDistributions parses stats and falls back when stats absent',
      () async {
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
        expect(
          withStats.page.results.single.destinationCategory,
          'Panti Asuhan',
        );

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
      },
    );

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
          isA<EducationApiException>().having(
            (e) => e.statusCode,
            'statusCode',
            404,
          ),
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
    test(
      'staffLogin extracts CSRF/cookies and sends X-CSRFToken on CRUD POST',
      () async {
        String? capturedCookieOnCreate;
        String? capturedCsrfOnCreate;
        String? capturedBodyOnCreate;

        final authClient = MockClient((request) async {
          if (request.url.path == '/accounts/login/' &&
              request.method == 'GET') {
            return http.Response(
              '<form><input type="hidden" name="csrfmiddlewaretoken" value="login-csrf-1"></form>',
              200,
              headers: {'set-cookie': 'csrftoken=cookie-csrf-1; Path=/'},
            );
          }
          if (request.url.path == '/accounts/login/' &&
              request.method == 'POST') {
            return http.Response(
              '',
              302,
              headers: {
                'set-cookie': 'sessionid=sess-abc; HttpOnly; Path=/, csrftoken=cookie-csrf-2; Path=/',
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
        expect(
          jsonDecode(capturedBodyOnCreate!),
          containsPair('title', 'Panduan Baru'),
        );
      },
    );

    test(
      'forbidden or validation errors surface EducationApiException',
      () async {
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
            isA<EducationApiException>().having(
              (e) => e.statusCode,
              'statusCode',
              403,
            ),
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
      },
    );

    test('accountTransport shares cookies/CSRF with checkStaffStatus, staffLocations, and multipart uploads', () async {
      final sampleBytes = Uint8List.fromList([137, 80, 78, 71, 13, 10, 26, 10]);
      String? capturedStatusCookie;
      final uploadHeaders = <Map<String, String>>[];
      final uploadBodies = <String>[];

      final transport = AccountTransport(
        baseUrl: origin,
        store: _MemorySessionStore(),
        client: MockClient((request) async {
          final path = request.url.path;
          if (path == '/api/v1/accounts/csrf/') {
            return http.Response(
              jsonEncode({'csrf_token': 'masked-csrf-1'}),
              200,
              headers: {'set-cookie': 'csrftoken=raw1; Path=/'},
            );
          }
          if (path == '/api/v1/accounts/login/') {
            return http.Response(
              jsonEncode({
                'account': {
                  'id': 9,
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
                'csrf_token': 'masked-csrf-2',
              }),
              200,
              headers: {
                'set-cookie': 'csrftoken=raw2; Path=/, sessionid=shared-sess-42; Max-Age=3600; HttpOnly; Path=/',
              },
            );
          }
          if (path == '/api/education/staff/status/') {
            capturedStatusCookie = request.headers['cookie'];
            return http.Response(
              jsonEncode({
                'authenticated': true,
                'is_staff': true,
                'username': 'usertesting',
              }),
              200,
            );
          }
          if (path == '/api/education/staff/locations/') {
            return http.Response(
              jsonEncode([
                {
                  'id': 'loc-10',
                  'name': 'Panti Harapan',
                  'category': 'panti_asuhan',
                  'category_label': 'Panti Asuhan',
                  'is_active': true,
                  'address': 'Jl. Melati No. 5',
                  'city': 'Depok',
                  'province': 'Jawa Barat',
                  'latitude': -6.4025,
                  'longitude': 106.7942,
                },
              ]),
              200,
            );
          }
          return http.Response('{}', 404);
        }),
      );
      final accountApi = AccountApi(transport: transport);
      addTearDown(accountApi.close);
      await accountApi.login('usertesting', '12345678TESTING');

      final api = EducationApi(
        accountTransport: transport,
        publicClient: MockClient((_) async => http.Response('{}', 200)),
        authClient: MockClient((request) async {
          uploadHeaders.add({
            for (final e in request.headers.entries)
              e.key.toLowerCase(): e.value,
          });
          uploadBodies.add(
            utf8.decode(request.bodyBytes, allowMalformed: true),
          );
          if (request.url.path == '/api/education/manage/articles/') {
            return http.Response(
              jsonEncode({
                'id': 51,
                'slug': 'artikel-foto',
                'title': 'Artikel Foto',
                'summary': 'Ringkas',
                'body': 'Isi',
                'category': 'panduan',
                'category_label': 'Panduan',
                'is_published': true,
                'cover_url': '$origin/media/education/articles/sample.png',
              }),
              201,
            );
          }
          if (request.url.path == '/api/education/manage/events/') {
            return http.Response(
              jsonEncode({
                'id': 61,
                'title': 'Agenda Foto',
                'start_at': '2026-12-20T09:00:00+07:00',
                'location': 'loc-10',
                'location_name': 'Panti Harapan',
                'cover_url': '$origin/media/education/events/ev.png',
              }),
              201,
            );
          }
          return http.Response(
            jsonEncode({
              'id': 71,
              'item_name': 'Buku Foto',
              'quantity': 5,
              'destination': 'loc-10',
              'destination_name': 'Panti Harapan',
              'cover_url': '$origin/media/education/distributions/dist.png',
            }),
            201,
          );
        }),
      );
      addTearDown(api.close);

      final status = await api.checkStaffStatus();
      expect(status.isStaff, isTrue);
      expect(capturedStatusCookie, contains('sessionid=shared-sess-42'));

      final locs = await api.fetchStaffLocations();
      expect(locs.single.address, 'Jl. Melati No. 5');
      expect(locs.single.cityLabel, 'Depok, Jawa Barat');
      expect(locs.single.hasCoordinates, isTrue);
      expect(locs.single.latitude, -6.4025);
      expect(locs.single.longitude, 106.7942);

      final photo = PickedEducationImage(
        filename: 'sample.png',
        bytes: sampleBytes,
      );
      final article = await api.createArticle({
        'title': 'Artikel Foto',
        'summary': 'Ringkas',
        'body': 'Isi',
        'category': 'panduan',
        'is_published': true,
      }, image: photo);
      expect(article.coverUrl, '$origin/media/education/articles/sample.png');

      final event = await api.createEvent({
        'title': 'Agenda Foto',
        'start_at': '2026-12-20T09:00:00Z',
        'end_at': null,
        'location': 'loc-10',
        'is_published': true,
      }, image: photo);
      expect(event.coverUrl, '$origin/media/education/events/ev.png');

      final dist = await api.createDistribution({
        'item_name': 'Buku Foto',
        'quantity': 5,
        'destination': 'loc-10',
        'status': 'planned',
        'distributed_at': null,
      }, image: photo);
      expect(dist.coverUrl, '$origin/media/education/distributions/dist.png');

      expect(uploadHeaders.length, 3);
      for (int i = 0; i < 3; i++) {
        expect(uploadHeaders[i]['x-csrftoken'], 'masked-csrf-2');
        expect(
          uploadHeaders[i]['cookie'],
          contains('sessionid=shared-sess-42'),
        );
        expect(
          uploadHeaders[i]['content-type'],
          startsWith('multipart/form-data'),
        );
        expect(
          uploadBodies[i],
          contains('name="image"; filename="sample.png"'),
        );
      }
    });
  });
}
