import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:kelolakita_mobile/features/account/session_cookies.dart';
import 'package:kelolakita_mobile/features/account/session_store.dart';

import 'account_api_test.dart' show MemorySessionStore;

class DelayedReadStore implements SessionStore {
  final pendingRead = Completer<String?>();
  final readStarted = Completer<void>();
  final values = <String, String>{};
  @override
  Future<String?> read(String key) {
    readStarted.complete();
    return pendingRead.future;
  }

  @override
  Future<void> write(String key, String value) async {
    values[key] = value;
  }

  @override
  Future<void> delete(String key) async {
    values.remove(key);
  }
}

void main() {
  test('a late storage read cannot restore cookies after clear', () async {
    final store = DelayedReadStore();
    final origin = Uri.parse('https://example.com');
    final jar = SessionCookies(origin, store);
    final pending = jar.restore();
    await store.readStarted.future;
    await jar.clear();
    store.pendingRead.complete(
      '[{"name":"sessionid","value":"old","domain":"example.com","path":"/","secure":true,"expires":"2099-01-01T00:00:00.000Z"}]',
    );
    expect(await pending, isFalse);
    expect(jar.header(origin), isNull);
  });

  test(
    'cookie rotation, path, expiry, deletion, and origin isolation',
    () async {
      final store = MemorySessionStore();
      final origin = Uri.parse('https://example.com');
      final jar = SessionCookies(origin, store);
      jar.apply(
        'sessionid=old; Max-Age=3600; Secure; Path=/api/',
        origin,
        jar.generation,
      );
      await jar.flush();
      expect(
        jar.header(Uri.parse('https://example.com/api/v1/')),
        'sessionid=old',
      );
      expect(jar.header(Uri.parse('https://example.com/other/')), isNull);
      expect(jar.header(Uri.parse('http://example.com/api/v1/')), isNull);
      expect(
        jar.header(Uri.parse('https://other.example.com/api/v1/')),
        isNull,
      );
      jar.apply(
        'sessionid=new; Max-Age=3600; Secure; Path=/api/',
        origin,
        jar.generation,
      );
      await jar.flush();
      expect(
        jar.header(Uri.parse('https://example.com/api/v1/')),
        'sessionid=new',
      );
      final restored = SessionCookies(origin, store);
      expect(await restored.restore(), isTrue);
      expect(
        restored.header(Uri.parse('https://example.com/api/v1/')),
        'sessionid=new',
      );
      restored.apply(
        'sessionid=; Max-Age=0; Path=/api/',
        origin,
        restored.generation,
      );
      await restored.flush();
      expect(restored.header(Uri.parse('https://example.com/api/v1/')), isNull);
    },
  );

  test('combined Set-Cookie preserves HTTP Expires comma', () async {
    final jar = SessionCookies(
      Uri.parse('http://localhost:8000'),
      MemorySessionStore(),
    );
    jar.apply(
      'csrftoken=one; Expires=Wed, 09 Dec 2026 12:00:00 GMT; Path=/, '
      'sessionid=two; Max-Age=3600; Path=/',
      Uri.parse('http://localhost:8000/'),
      jar.generation,
    );
    expect(
      jar.header(Uri.parse('http://localhost:8000/api/')),
      contains('sessionid=two'),
    );
    await jar.clear();
  });
}
