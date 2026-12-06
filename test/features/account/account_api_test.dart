import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:kelolakita_mobile/features/account/account_api.dart';
import 'package:kelolakita_mobile/features/account/account_profile.dart';
import 'package:kelolakita_mobile/features/account/session_store.dart';

class MemorySessionStore implements SessionStore {
  final values = <String, String>{};
  @override
  Future<String?> read(String key) async => values[key];
  @override
  Future<void> write(String key, String value) async => values[key] = value;
  @override
  Future<void> delete(String key) async => values.remove(key);
}

Map<String, dynamic> accountJson({String name = 'Rayna'}) => {
  'account': {
    'id': 42,
    'username': 'rayna',
    'first_name': name,
    'last_name': 'Kayla',
    'email': 'rayna@example.com',
    'full_name': '$name Kayla',
    'is_active': true,
    'profile': {
      'role': 'user',
      'points': 17,
      'phone_number': '',
      'address': 'Depok',
      'avatar_url': '',
      'updated_at': '2026-12-05T10:30:00+07:00',
    },
  },
};

void main() {
  test('strict account envelope and safe partial patch', () {
    final account = AccountProfile.fromEnvelope(accountJson());
    expect(account.id, 42);
    expect(account.points, 17);
    expect(account.role, 'user');
    expect(account.fullName, 'Rayna Kayla');
    expect(
      () => AccountProfile.fromEnvelope({
        'account': {'username': 'x'},
      }),
      throwsFormatException,
    );
    expect(ProfilePatch({'phone_number': ''}).toJson(), {'phone_number': ''});
    expect(() => ProfilePatch({'role': 'manager'}), throwsFormatException);
  });

  test(
    'CSRF bootstrap, login rotation, GET me, PATCH, and logout use JSON',
    () async {
      final store = MemorySessionStore();
      final seen = <String>[];
      final api = AccountApi(
        baseUrl: 'http://localhost:8000',
        store: store,
        client: MockClient((request) async {
          seen.add('${request.method} ${request.url.path}');
          if (request.url.path.endsWith('/csrf/')) {
            return http.Response(
              jsonEncode({'csrf_token': 'masked-before'}),
              200,
              headers: {'set-cookie': 'csrftoken=before; Path=/'},
            );
          }
          if (request.url.path.endsWith('/login/')) {
            expect(request.headers['x-csrftoken'], 'masked-before');
            expect(jsonDecode(request.body)['remember_me'], true);
            return http.Response(
              jsonEncode({...accountJson(), 'csrf_token': 'masked-after'}),
              200,
              headers: {
                'set-cookie': 'csrftoken=after; Path=/, sessionid=abc; Max-Age=3600; HttpOnly; Path=/',
              },
            );
          }
          if (request.url.path.endsWith('/logout/')) {
            expect(request.headers['x-csrftoken'], 'masked-after');
            return http.Response(
              '',
              204,
              headers: {'set-cookie': 'sessionid=; Max-Age=0; Path=/'},
            );
          }
          expect(request.headers['cookie'], contains('sessionid=abc'));
          if (request.method == 'PATCH') {
            expect(jsonDecode(request.body), {'first_name': 'Baru'});
            expect(request.headers['x-csrftoken'], 'masked-after');
            return http.Response(jsonEncode(accountJson(name: 'Baru')), 200);
          }
          return http.Response(jsonEncode(accountJson()), 200);
        }),
      );
      expect((await api.login('rayna', 'password')).username, 'rayna');
      expect((await api.profile()).id, 42);
      expect(
        (await api.updateProfile({'first_name': 'Baru'})).firstName,
        'Baru',
      );
      await api.logout();
      expect(store.values, isEmpty);
      expect(seen, [
        'GET /api/v1/accounts/csrf/',
        'POST /api/v1/accounts/login/',
        'GET /api/v1/accounts/me/',
        'PATCH /api/v1/accounts/me/',
        'POST /api/v1/accounts/logout/',
      ]);
      api.close();
    },
  );

  test(
    'structured 403 distinguishes expiry from CSRF and preserves fields',
    () async {
      final store = MemorySessionStore();
      AccountApi apiFor(
        String code,
        int status, {
        Map<String, dynamic>? errors,
      }) => AccountApi(
        baseUrl: 'http://localhost:8000',
        store: store,
        client: MockClient(
          (_) async => http.Response(
            jsonEncode({'code': code, 'detail': 'Denied', 'errors': errors}),
            status,
          ),
        ),
      );
      await expectLater(
        apiFor('authentication_required', 403).profile(),
        throwsA(
          isA<AccountException>().having((e) => e.expired, 'expired', true),
        ),
      );
      await expectLater(
        apiFor('csrf_failed', 403).profile(),
        throwsA(
          isA<AccountException>().having((e) => e.expired, 'expired', false),
        ),
      );
      await expectLater(
        apiFor(
          'validation_error',
          400,
          errors: {
            'email': ['Taken'],
          },
        ).profile(),
        throwsA(
          isA<AccountException>().having(
            (e) => e.fieldErrors['email'],
            'email',
            ['Taken'],
          ),
        ),
      );
    },
  );
}
