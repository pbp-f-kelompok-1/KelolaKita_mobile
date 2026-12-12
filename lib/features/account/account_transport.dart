import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'account_client.dart'
    if (dart.library.js_interop) 'account_client_web.dart';
import 'account_profile.dart';
import 'session_cookies.dart';
import 'session_store.dart';

/// One Django session context. Public modules can keep independent clients.
class AccountTransport {
  AccountTransport({
    String baseUrl = const String.fromEnvironment('API_BASE_URL'),
    http.Client? client,
    SessionStore? store,
  }) : _base = Uri.tryParse(baseUrl.trim()),
       _client = client ?? createAccountClient(),
       _ownsClient = client == null,
       _store = store ?? const SecureSessionStore();

  final Uri? _base;
  final http.Client _client;
  final bool _ownsClient;
  final SessionStore _store;
  SessionCookies? _cookies;
  String? _csrfToken;
  Future<String>? _csrfPending;
  void Function()? onSessionExpired;

  Uri get origin {
    final base = _base;
    if (base == null ||
        !base.hasAuthority ||
        !const {'http', 'https'}.contains(base.scheme) ||
        base.userInfo.isNotEmpty ||
        base.hasQuery ||
        base.hasFragment) {
      throw const AccountException(
        'API_BASE_URL belum diatur. Jalankan aplikasi dengan URL Django.',
      );
    }
    return base;
  }

  SessionCookies get cookies => _cookies ??= SessionCookies(origin, _store);

  Future<bool> restore() => cookies.restore();

  Future<bool> hasBrowserMarker() => cookies.hasBrowserMarker();

  Future<void> markAuthenticated() async {
    if (kIsWeb) {
      await cookies.markBrowserSession();
    } else {
      await cookies.flush();
    }
  }

  Future<void> clear() async {
    _csrfToken = null;
    _csrfPending = null;
    await cookies.clear();
  }

  Future<String> refreshCsrf() async {
    _csrfToken = null;
    return csrf();
  }

  void advanceSession() => cookies.advanceSession();

  void setFreshCsrf(String token) {
    if (token.isEmpty) throw const FormatException('Missing CSRF token.');
    _csrfToken = token;
  }

  Future<String> csrf() {
    if (_csrfToken != null) return Future.value(_csrfToken);
    return _csrfPending ??= _loadCsrf().whenComplete(() => _csrfPending = null);
  }

  Future<String> _loadCsrf() async {
    final generation = cookies.generation;
    final response = await request('GET', '/api/v1/accounts/csrf/');
    if (generation != cookies.generation) {
      throw const AccountException('Sesi telah berubah. Coba lagi.');
    }
    if (response.statusCode != 200) {
      throw AccountException(
        'Token keamanan belum tersedia.',
        statusCode: response.statusCode,
      );
    }
    try {
      final body = jsonDecode(utf8.decode(response.bodyBytes));
      if (body is! Map<String, dynamic> || body['csrf_token'] is! String) {
        throw const FormatException();
      }
      if (generation != cookies.generation) {
        throw const AccountException('Sesi telah berubah. Coba lagi.');
      }
      return _csrfToken = body['csrf_token'] as String;
    } on AccountException {
      rethrow;
    } catch (_) {
      throw const AccountException('Respons token keamanan tidak dikenali.');
    }
  }

  /// Sends one same-origin request in this Django session.
  ///
  /// The body is either [jsonBody] (`application/json`) or a multipart form
  /// built from [fields] and [files] (`multipart/form-data`, for uploads).
  /// The two cannot be combined. Session cookies, CSRF and error handling are
  /// the same for both, so uploads need no transport logic of their own.
  Future<http.Response> request(
    String method,
    String sameOriginPath, {
    Map<String, dynamic>? jsonBody,
    Map<String, String>? fields,
    List<http.MultipartFile>? files,
    bool requiresSession = false,
    bool unsafe = false,
    bool notifySessionExpired = true,
    Duration timeout = const Duration(seconds: 15),
  }) async {
    if (!sameOriginPath.startsWith('/') || sameOriginPath.startsWith('//')) {
      throw ArgumentError('A same-origin absolute path is required.');
    }
    final multipart = fields != null || files != null;
    if (multipart && jsonBody != null) {
      throw ArgumentError('Use either jsonBody or fields/files, not both.');
    }
    final uri = origin.resolve(sameOriginPath);
    if (uri.origin != origin.origin) {
      throw ArgumentError('Cross-origin account request rejected.');
    }
    if (unsafe && _csrfToken == null) await csrf();
    final generation = cookies.generation;
    final http.BaseRequest outgoing;
    if (multipart) {
      // MultipartRequest sets Content-Type itself, including the boundary.
      outgoing = http.MultipartRequest(method, uri)
        ..fields.addAll(fields ?? const {})
        ..files.addAll(files ?? const []);
    } else {
      final plain = http.Request(method, uri);
      if (jsonBody != null) {
        plain.headers['Content-Type'] = 'application/json';
        plain.body = jsonEncode(jsonBody);
      }
      outgoing = plain;
    }
    outgoing.followRedirects = false;
    outgoing.headers['Accept'] = 'application/json';
    if (!kIsWeb) {
      outgoing.headers['Referer'] = uri.toString();
      final cookie = cookies.header(uri);
      if (cookie != null) outgoing.headers['Cookie'] = cookie;
    }
    if (unsafe) outgoing.headers['X-CSRFToken'] = _csrfToken!;
    try {
      final streamed = await _client.send(outgoing).timeout(timeout);
      final response = await http.Response.fromStream(streamed)
          .timeout(timeout);
      if (cookies.generation != generation) {
        throw const AccountException('Sesi telah berubah. Coba lagi.');
      }
      cookies.apply(response.headers['set-cookie'], uri, generation);
      await cookies.flush();
      if (response.isRedirect || response.statusCode == 404) {
        throw const AccountException(
          'Versi API akun Django belum tersedia di server ini.',
          code: 'api_version_mismatch',
        );
      }
      if (response.statusCode == 403) {
        try {
          final body = jsonDecode(utf8.decode(response.bodyBytes));
          if (body is Map) {
            if (body['code'] == 'csrf_failed' &&
                outgoing.headers['X-CSRFToken'] == _csrfToken) {
              // Refresh on the next deliberate submit; never replay a write.
              _csrfToken = null;
            }
            if (notifySessionExpired &&
                requiresSession &&
                body['code'] == 'authentication_required') {
              onSessionExpired?.call();
            }
          }
        } catch (_) {
          // The account API layer reports malformed errors.
        }
      }
      return response;
    } on TimeoutException {
      throw AccountException(
        'Koneksi terlalu lama. Periksa jaringan dan coba lagi.',
        uncertain: unsafe,
      );
    } on http.ClientException {
      throw AccountException(
        'Tidak dapat terhubung ke Django. Periksa jaringan dan API_BASE_URL.',
        uncertain: unsafe,
      );
    }
  }

  void close() {
    if (_ownsClient) _client.close();
  }
}
