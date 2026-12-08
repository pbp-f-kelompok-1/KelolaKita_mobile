import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'session_store.dart';

class SessionCookies {
  SessionCookies(this.origin, this.store);

  final Uri origin;
  final SessionStore store;
  final Map<String, _Cookie> _items = {};
  int _generation = 0;
  Future<void> _writeQueue = Future.value();
  String get storageKey => 'kelolakita.account.v2.${origin.origin}';

  Future<bool> restore() async {
    if (kIsWeb) return true; // Browser cookies can exist without our marker.
    if (_items.containsKey('sessionid') && !_items['sessionid']!.isExpired) {
      return true; // Memory-only browser-close session in this process.
    }
    final generation = _generation;
    await _writeQueue;
    final saved = await store.read(storageKey);
    if (generation != _generation) return false;
    if (saved == null) return false;
    try {
      final decoded = jsonDecode(saved);
      if (decoded is! List) throw const FormatException();
      for (final item in decoded) {
        if (generation != _generation) return false;
        final cookie = _Cookie.fromJson(item);
        if (cookie.expires != null &&
            cookie.expires!.isAfter(DateTime.now().toUtc())) {
          _items[cookie.name] = cookie;
        }
      }
      return _items.containsKey('sessionid');
    } catch (_) {
      await clear();
      return false;
    }
  }

  String? header(Uri uri) {
    if (kIsWeb || uri.origin != origin.origin) return null;
    _items.removeWhere((_, value) => value.isExpired);
    final matches = _items.values
        .where((cookie) => cookie.matches(uri))
        .toList();
    if (matches.isEmpty) return null;
    return matches.map((cookie) => '${cookie.name}=${cookie.value}').join('; ');
  }

  void apply(String? header, Uri uri, int generation) {
    if (kIsWeb ||
        header == null ||
        uri.origin != origin.origin ||
        generation != _generation) {
      return;
    }
    for (final part in header.split(RegExp(r',(?=\s*[^,;=\s]+=)'))) {
      final cookie = _Cookie.parse(part, uri);
      if (cookie == null ||
          !const {'sessionid', 'csrftoken'}.contains(cookie.name)) {
        continue;
      }
      if (cookie.isExpired || cookie.value.isEmpty) {
        _items.remove(cookie.name);
      } else {
        _items[cookie.name] = cookie;
      }
    }
    _persist();
  }

  int get generation => _generation;

  void advanceSession() {
    _generation++;
    if (!kIsWeb) _persist();
  }

  Future<void> markBrowserSession() {
    final generation = _generation;
    _writeQueue = _writeQueue.then((_) async {
      if (generation == _generation) {
        await store.write(storageKey, 'browser');
      }
    });
    return _writeQueue;
  }

  Future<bool> hasBrowserMarker() async =>
      kIsWeb && await store.read(storageKey) == 'browser';

  Future<void> clear() async {
    _generation++;
    final generation = _generation;
    _items.clear();
    _writeQueue = _writeQueue.then((_) async {
      if (generation == _generation) await store.delete(storageKey);
    });
    await _writeQueue;
  }

  void _persist() {
    final generation = _generation;
    final values = _items.values
        .where((cookie) => cookie.expires != null && !cookie.isExpired)
        .map((cookie) => cookie.toJson())
        .toList();
    _writeQueue = _writeQueue.then((_) async {
      if (generation == _generation) {
        if (values.isEmpty) {
          await store.delete(storageKey);
        } else {
          await store.write(storageKey, jsonEncode(values));
        }
      }
    });
  }

  Future<void> flush() => _writeQueue;
}

class _Cookie {
  const _Cookie(
    this.name,
    this.value,
    this.domain,
    this.path,
    this.secure,
    this.expires,
  );
  final String name;
  final String value;
  final String domain;
  final String path;
  final bool secure;
  final DateTime? expires;

  bool get isExpired =>
      expires != null && !expires!.isAfter(DateTime.now().toUtc());
  bool matches(Uri uri) =>
      uri.host == domain &&
      (!secure || uri.scheme == 'https') &&
      (uri.path == path ||
          uri.path.startsWith(path.endsWith('/') ? path : '$path/'));

  Map<String, Object?> toJson() => {
    'name': name,
    'value': value,
    'domain': domain,
    'path': path,
    'secure': secure,
    'expires': expires?.toIso8601String(),
  };

  factory _Cookie.fromJson(Object? raw) {
    if (raw is! Map) throw const FormatException();
    final name = raw['name'], value = raw['value'], domain = raw['domain'];
    final path = raw['path'], secure = raw['secure'], expiry = raw['expires'];
    if (name is! String ||
        value is! String ||
        domain is! String ||
        path is! String ||
        secure is! bool ||
        expiry is! String) {
      throw const FormatException();
    }
    return _Cookie(name, value, domain, path, secure, DateTime.parse(expiry));
  }

  static _Cookie? parse(String raw, Uri uri) {
    final pieces = raw.split(';');
    final first = pieces.first.trim();
    final equals = first.indexOf('=');
    if (equals <= 0) return null;
    final name = first.substring(0, equals);
    final value = first.substring(equals + 1);
    var domain = uri.host;
    var path = '/';
    var secure = false;
    DateTime? expires;
    int? maxAge;
    for (final piece in pieces.skip(1)) {
      final index = piece.indexOf('=');
      final key = (index < 0 ? piece : piece.substring(0, index))
          .trim()
          .toLowerCase();
      final attribute = index < 0 ? '' : piece.substring(index + 1).trim();
      switch (key) {
        case 'domain':
          final candidate = attribute.toLowerCase().replaceFirst(
            RegExp(r'^\.'),
            '',
          );
          if (candidate != uri.host) return null;
          domain = candidate;
        case 'path':
          if (attribute.startsWith('/')) path = attribute;
        case 'secure':
          secure = true;
        case 'max-age':
          maxAge = int.tryParse(attribute);
        case 'expires':
          expires = _httpDate(attribute);
      }
    }
    if (maxAge != null) {
      expires = DateTime.now().toUtc().add(Duration(seconds: maxAge));
    }
    return _Cookie(name, value, domain, path, secure, expires);
  }

  static DateTime? _httpDate(String value) {
    final match = RegExp(
      r'\d{1,2} ([A-Za-z]{3}) (\d{4}) (\d{2}):(\d{2}):(\d{2})',
    ).firstMatch(value);
    if (match == null) return null;
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final month = months.indexOf(match.group(1)!);
    if (month < 0) return null;
    final day = RegExp(r'\d{1,2}').firstMatch(value)!.group(0)!;
    return DateTime.utc(
      int.parse(match.group(2)!),
      month + 1,
      int.parse(day),
      int.parse(match.group(3)!),
      int.parse(match.group(4)!),
      int.parse(match.group(5)!),
    );
  }
}
