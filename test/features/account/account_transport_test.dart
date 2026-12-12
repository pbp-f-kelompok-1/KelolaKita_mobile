import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:kelolakita_mobile/features/account/account_profile.dart';
import 'package:kelolakita_mobile/features/account/account_transport.dart';

import 'account_api_test.dart' show MemorySessionStore;

void main() {
  test('concurrent CSRF bootstrap is coalesced', () async {
    var calls = 0;
    final transport = AccountTransport(
      baseUrl: 'http://localhost:8000',
      store: MemorySessionStore(),
      client: MockClient((_) async {
        calls++;
        await Future<void>.delayed(const Duration(milliseconds: 5));
        return http.Response(
          jsonEncode({'csrf_token': 'masked'}),
          200,
          headers: {'set-cookie': 'csrftoken=one; Path=/'},
        );
      }),
    );
    final tokens = await Future.wait([transport.csrf(), transport.csrf()]);
    expect(tokens, ['masked', 'masked']);
    expect(calls, 1);
    transport.close();
  });

  test('late response cannot restore a cleared session', () async {
    final pending = Completer<http.Response>();
    final store = MemorySessionStore();
    final transport = AccountTransport(
      baseUrl: 'http://localhost:8000',
      store: store,
      client: MockClient((_) => pending.future),
    );
    final request = transport.request('GET', '/api/v1/accounts/me/');
    await Future<void>.delayed(Duration.zero);
    await transport.clear();
    pending.complete(
      http.Response(
        '{}',
        200,
        headers: {'set-cookie': 'sessionid=late; Max-Age=3600; Path=/'},
      ),
    );
    await expectLater(request, throwsA(isA<AccountException>()));
    expect(
      transport.cookies.header(
        Uri.parse('http://localhost:8000/api/v1/accounts/me/'),
      ),
      isNull,
    );
    expect(store.values, isEmpty);
    transport.close();
  });

  test(
    'a CSRF rejection refreshes the token on the next manual submit',
    () async {
      var bootstraps = 0;
      final tokens = <String?>[];
      final transport = AccountTransport(
        baseUrl: 'http://localhost:8000',
        store: MemorySessionStore(),
        client: MockClient((request) async {
          if (request.method == 'GET') {
            bootstraps++;
            return http.Response(
              jsonEncode({'csrf_token': 'masked-$bootstraps'}),
              200,
            );
          }
          tokens.add(request.headers['X-CSRFToken']);
          return tokens.length == 1
              ? http.Response('{"code":"csrf_failed"}', 403)
              : http.Response('', 204);
        }),
      );
      addTearDown(transport.close);
      Future<http.Response> submit() =>
          transport.request('POST', '/api/v1/accounts/logout/', unsafe: true);
      expect((await submit()).statusCode, 403);
      expect(tokens, ['masked-1']);
      expect((await submit()).statusCode, 204);
      expect(tokens, ['masked-1', 'masked-2']);
    },
  );

  test('cross-origin request path is rejected before sending', () async {
    final transport = AccountTransport(
      baseUrl: 'https://example.com',
      store: MemorySessionStore(),
      client: MockClient((_) async {
        fail('request should not reach HTTP');
      }),
    );
    await expectLater(
      transport.request('GET', '//other.example.com/private'),
      throwsArgumentError,
    );
    transport.close();
  });

  test('JSON and multipart bodies cannot be combined', () async {
    final transport = AccountTransport(
      baseUrl: 'https://example.com',
      store: MemorySessionStore(),
      client: MockClient((_) async {
        fail('request should not reach HTTP');
      }),
    );
    await expectLater(
      transport.request(
        'POST',
        '/api/v1/pengajuan/',
        jsonBody: {'a': 'b'},
        fields: {'a': 'b'},
      ),
      throwsArgumentError,
    );
    transport.close();
  });
}
