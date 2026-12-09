import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../account/account_profile.dart';
import '../account/account_transport.dart';
import 'education_http_client.dart'
    if (dart.library.js_interop) 'education_http_client_web.dart';
import 'education_models.dart';

const String _defaultApiBase = String.fromEnvironment('API_BASE_URL');

class EducationApiException implements Exception {
  const EducationApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

/// Client HTTP untuk endpoint publik dan CRUD staff modul Edukasi.
class EducationApi {
  EducationApi({
    String baseUrl = _defaultApiBase,
    http.Client? publicClient,
    http.Client? authClient,
    this.accountTransport,
  }) : _base = Uri.tryParse(baseUrl.trim()),
       _publicClient = publicClient ?? http.Client(),
       _authClient = authClient ?? createEducationAuthClient(),
       _ownsPublicClient = publicClient == null,
       _ownsAuthClient = authClient == null;

  final Uri? _base;
  final http.Client _publicClient;
  final http.Client _authClient;
  final bool _ownsPublicClient;
  final bool _ownsAuthClient;
  final AccountTransport? accountTransport;

  final Map<String, String> _cookies = {};
  final Map<Uri, Map<String, dynamic>> _publicCache = {};
  String? _csrfToken;

  void clearCache() => _publicCache.clear();

  Uri? get _tryOrigin {
    final base = _base;
    if (base != null &&
        base.hasAuthority &&
        (base.scheme == 'http' || base.scheme == 'https')) {
      return base;
    }
    try {
      return accountTransport?.origin;
    } on AccountException {
      return null;
    }
  }

  Uri get _origin {
    final base = _tryOrigin;
    if (base == null) {
      throw const EducationApiException(
        'API_BASE_URL harus berupa URL HTTP(S) yang valid.',
      );
    }
    return base;
  }

  /// Menormalisasi URL dari server (mis. `http://` di balik proxy PWS) ke HTTPS.
  String normalizeUrl(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return '';
    final parsed = Uri.tryParse(trimmed);
    if (parsed == null) return trimmed;
    final base = _tryOrigin;
    if (base == null) return trimmed;
    if (!parsed.hasScheme && trimmed.startsWith('/')) {
      return base.resolve(trimmed).toString();
    }
    if (parsed.scheme == 'http' &&
        base.scheme == 'https' &&
        parsed.host == base.host) {
      final keepPort = parsed.hasPort && parsed.port != 80;
      return Uri(
        scheme: 'https',
        userInfo: parsed.userInfo,
        host: parsed.host,
        port: keepPort ? parsed.port : (base.hasPort ? base.port : null),
        path: parsed.path,
        query: parsed.hasQuery ? parsed.query : null,
        fragment: parsed.hasFragment ? parsed.fragment : null,
      ).toString();
    }
    return trimmed;
  }

  String staticAssetUrl(String assetPath) {
    final base = _tryOrigin;
    if (base == null) return '';
    final cleaned = assetPath.replaceFirst(RegExp(r'^/+'), '');
    return base.resolve('/static/$cleaned').toString();
  }

  Future<Map<String, dynamic>> _getPublicJson(Uri uri) async {
    try {
      final response = await _publicClient
          .get(uri)
          .timeout(const Duration(seconds: 12));
      if (response.statusCode != 200) {
        throw EducationApiException(
          _extractErrorMessage(
            response,
            fallback: 'Gagal memuat data edukasi.',
          ),
          statusCode: response.statusCode,
        );
      }
      final decoded =
          jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
      _publicCache[uri] = decoded;
      return decoded;
    } on EducationApiException {
      rethrow;
    } on TimeoutException {
      final cached = _publicCache[uri];
      if (cached != null) return cached;
      throw const EducationApiException('Waktu koneksi habis. Coba lagi.');
    } on http.ClientException {
      final cached = _publicCache[uri];
      if (cached != null) return cached;
      throw const EducationApiException(
        'Tidak dapat terhubung ke server KelolaKita.',
      );
    } on FormatException {
      throw const EducationApiException(
        'Format data dari server tidak sesuai.',
      );
    }
  }

  Uri _educationUri(
    String subpath, {
    String? nextUrl,
    Map<String, String>? query,
  }) {
    if (nextUrl != null && nextUrl.isNotEmpty) {
      return Uri.parse(normalizeUrl(nextUrl));
    }
    final cleanPath = subpath.replaceFirst(RegExp(r'^/+'), '');
    final baseUri = _origin.resolve('/api/education/$cleanPath');
    if (query == null || query.isEmpty) return baseUri;
    final filtered = <String, String>{};
    for (final entry in query.entries) {
      if (entry.value.isNotEmpty) filtered[entry.key] = entry.value;
    }
    return filtered.isEmpty
        ? baseUri
        : baseUri.replace(queryParameters: filtered);
  }

  Future<PaginatedResult<EducationArticle>> fetchArticles({
    String query = '',
    String category = '',
    String? nextUrl,
  }) async {
    final uri = _educationUri(
      'articles/',
      nextUrl: nextUrl,
      query: {'q': query.trim(), 'category': category.trim()},
    );
    final json = await _getPublicJson(uri);
    return PaginatedResult.fromJson(
      json,
      (item) => EducationArticle.fromJson(item, normalizeUrl: normalizeUrl),
      normalizeUrl: normalizeUrl,
    );
  }

  Future<EducationArticle> fetchArticleDetail(String slug) async {
    final uri = _educationUri('articles/${Uri.encodeComponent(slug)}/');
    final json = await _getPublicJson(uri);
    return EducationArticle.fromJson(json, normalizeUrl: normalizeUrl);
  }

  Future<PaginatedResult<EducationEvent>> fetchEvents({String? nextUrl}) async {
    final uri = _educationUri('events/', nextUrl: nextUrl);
    final json = await _getPublicJson(uri);
    return PaginatedResult.fromJson(
      json,
      (item) => EducationEvent.fromJson(item, normalizeUrl: normalizeUrl),
      normalizeUrl: normalizeUrl,
    );
  }

  Future<EducationEvent> fetchEventDetail(int id) async {
    final uri = _educationUri('events/$id/');
    final json = await _getPublicJson(uri);
    return EducationEvent.fromJson(json, normalizeUrl: normalizeUrl);
  }

  Future<DistributionPageResult> fetchDistributions({String? nextUrl}) async {
    final uri = _educationUri('distributions/', nextUrl: nextUrl);
    final json = await _getPublicJson(uri);
    final page = PaginatedResult.fromJson(
      json,
      (item) =>
          EducationDistribution.fromJson(item, normalizeUrl: normalizeUrl),
      normalizeUrl: normalizeUrl,
    );
    final rawStats = json['stats'];
    final stats = rawStats is Map<String, dynamic>
        ? DistributionStats.fromJson(rawStats)
        : DistributionStats(
            totalRecords: page.count,
            totalQuantity: page.results.fold(
              0,
              (sum, entry) => sum + entry.quantity,
            ),
            totalDestinations: page.results
                .map((entry) => entry.destinationName)
                .toSet()
                .length,
          );
    return DistributionPageResult(page: page, stats: stats);
  }

  Future<PaginatedResult<EducationPartner>> fetchPartners({
    String query = '',
    String category = '',
    String? nextUrl,
  }) async {
    final uri = _educationUri(
      'partners/',
      nextUrl: nextUrl,
      query: {'q': query.trim(), 'category': category.trim()},
    );
    final json = await _getPublicJson(uri);
    return PaginatedResult.fromJson(
      json,
      EducationPartner.fromJson,
      normalizeUrl: normalizeUrl,
    );
  }

  // ===== Staff Session & CRUD API =====

  Future<StaffSessionStatus> checkStaffStatus() async {
    final response = await _sendAuth('GET', _educationUri('staff/status/'));
    if (response.statusCode != 200) {
      throw EducationApiException(
        _extractErrorMessage(response, fallback: 'Gagal memeriksa sesi staff.'),
        statusCode: response.statusCode,
      );
    }
    return StaffSessionStatus.fromJson(
      jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>,
    );
  }

  Future<StaffSessionStatus> staffLogin(
    String username,
    String password,
  ) async {
    final loginUri = _origin.resolve('/accounts/login/');
    final getLogin = await _sendAuth('GET', loginUri);
    _updateCsrfFromHtml(utf8.decode(getLogin.bodyBytes));

    final postLogin = await _sendAuth(
      'POST',
      loginUri,
      formFields: {
        'username': username.trim(),
        'password': password,
        'remember_me': 'on',
        'csrfmiddlewaretoken': _csrfToken ?? _cookies['csrftoken'] ?? '',
      },
    );

    if (postLogin.statusCode == 200) {
      final htmlBody = utf8.decode(postLogin.bodyBytes);
      if (htmlBody.contains('name="password"')) {
        throw const EducationApiException(
          'Nama pengguna atau kata sandi belum sesuai.',
          statusCode: 401,
        );
      }
    } else if (![302, 303].contains(postLogin.statusCode)) {
      throw EducationApiException(
        _extractErrorMessage(postLogin, fallback: 'Gagal masuk sebagai staff.'),
        statusCode: postLogin.statusCode,
      );
    }

    final status = await checkStaffStatus();
    if (!status.authenticated) {
      throw const EducationApiException(
        'Sesi login belum aktif. Periksa nama pengguna dan kata sandi.',
        statusCode: 401,
      );
    }

    if (kIsWeb || _cookies['csrftoken'] == null) {
      try {
        final profileRes = await _sendAuth(
          'GET',
          _origin.resolve('/accounts/profile/'),
        );
        if (profileRes.statusCode == 200) {
          _updateCsrfFromHtml(utf8.decode(profileRes.bodyBytes));
        }
      } catch (_) {
        // Abaikan bila halaman profil tidak mengembalikan token baru.
      }
    }
    return status;
  }

  Future<void> staffLogout() async {
    if (accountTransport != null) {
      await accountTransport!.clear();
      return;
    }
    try {
      await _ensureCsrf();
      await _sendAuth(
        'POST',
        _origin.resolve('/accounts/logout/'),
        formFields: {
          'csrfmiddlewaretoken': _csrfToken ?? _cookies['csrftoken'] ?? '',
        },
      );
    } finally {
      _cookies.clear();
      _csrfToken = null;
    }
  }

  Future<List<EducationLocationOption>> fetchStaffLocations({
    bool partnersOnly = false,
    String? includeId,
  }) async {
    final uri = _educationUri(
      'staff/locations/',
      query: {
        if (partnersOnly) 'scope': 'partners',
        if (includeId != null && includeId.isNotEmpty) 'include': includeId,
      },
    );
    final response = await _sendAuth('GET', uri);
    _assertStaffSuccess(response, allowed: const [200]);
    final decoded = jsonDecode(utf8.decode(response.bodyBytes)) as List;
    return decoded
        .whereType<Map<String, dynamic>>()
        .map(EducationLocationOption.fromJson)
        .toList();
  }

  Future<PaginatedResult<EducationArticle>> fetchManageArticles({
    String? nextUrl,
  }) async {
    final uri = _educationUri('manage/articles/', nextUrl: nextUrl);
    final response = await _sendAuth('GET', uri);
    _assertStaffSuccess(response, allowed: const [200]);
    return PaginatedResult.fromJson(
      jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>,
      (item) => EducationArticle.fromJson(item, normalizeUrl: normalizeUrl),
      normalizeUrl: normalizeUrl,
    );
  }

  Future<EducationArticle> createArticle(
    Map<String, dynamic> payload, {
    PickedEducationImage? image,
  }) async {
    final response = await _sendStaffWrite(
      'POST',
      _educationUri('manage/articles/'),
      payload,
      image: image,
    );
    _assertStaffSuccess(response, allowed: const [201]);
    return EducationArticle.fromJson(
      jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>,
      normalizeUrl: normalizeUrl,
    );
  }

  Future<EducationArticle> updateArticle(
    int id,
    Map<String, dynamic> payload, {
    PickedEducationImage? image,
  }) async {
    final response = await _sendStaffWrite(
      'PATCH',
      _educationUri('manage/articles/$id/'),
      payload,
      image: image,
    );
    _assertStaffSuccess(response, allowed: const [200]);
    return EducationArticle.fromJson(
      jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>,
      normalizeUrl: normalizeUrl,
    );
  }

  Future<void> deleteArticle(int id) async {
    if (accountTransport == null) await _ensureCsrf();
    final response = await _sendAuth(
      'DELETE',
      _educationUri('manage/articles/$id/'),
    );
    _assertStaffSuccess(response, allowed: const [204]);
  }

  Future<PaginatedResult<EducationEvent>> fetchManageEvents({
    String? nextUrl,
  }) async {
    final uri = _educationUri('manage/events/', nextUrl: nextUrl);
    final response = await _sendAuth('GET', uri);
    _assertStaffSuccess(response, allowed: const [200]);
    return PaginatedResult.fromJson(
      jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>,
      (item) => EducationEvent.fromJson(item, normalizeUrl: normalizeUrl),
      normalizeUrl: normalizeUrl,
    );
  }

  Future<EducationEvent> createEvent(
    Map<String, dynamic> payload, {
    PickedEducationImage? image,
  }) async {
    final response = await _sendStaffWrite(
      'POST',
      _educationUri('manage/events/'),
      payload,
      image: image,
    );
    _assertStaffSuccess(response, allowed: const [201]);
    return EducationEvent.fromJson(
      jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>,
      normalizeUrl: normalizeUrl,
    );
  }

  Future<EducationEvent> updateEvent(
    int id,
    Map<String, dynamic> payload, {
    PickedEducationImage? image,
  }) async {
    final response = await _sendStaffWrite(
      'PATCH',
      _educationUri('manage/events/$id/'),
      payload,
      image: image,
    );
    _assertStaffSuccess(response, allowed: const [200]);
    return EducationEvent.fromJson(
      jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>,
      normalizeUrl: normalizeUrl,
    );
  }

  Future<void> deleteEvent(int id) async {
    if (accountTransport == null) await _ensureCsrf();
    final response = await _sendAuth(
      'DELETE',
      _educationUri('manage/events/$id/'),
    );
    _assertStaffSuccess(response, allowed: const [204]);
  }

  Future<PaginatedResult<EducationDistribution>> fetchManageDistributions({
    String? nextUrl,
  }) async {
    final uri = _educationUri('manage/distributions/', nextUrl: nextUrl);
    final response = await _sendAuth('GET', uri);
    _assertStaffSuccess(response, allowed: const [200]);
    return PaginatedResult.fromJson(
      jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>,
      (item) =>
          EducationDistribution.fromJson(item, normalizeUrl: normalizeUrl),
      normalizeUrl: normalizeUrl,
    );
  }

  Future<EducationDistribution> createDistribution(
    Map<String, dynamic> payload, {
    PickedEducationImage? image,
  }) async {
    final response = await _sendStaffWrite(
      'POST',
      _educationUri('manage/distributions/'),
      payload,
      image: image,
    );
    _assertStaffSuccess(response, allowed: const [201]);
    return EducationDistribution.fromJson(
      jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>,
      normalizeUrl: normalizeUrl,
    );
  }

  Future<EducationDistribution> updateDistribution(
    int id,
    Map<String, dynamic> payload, {
    PickedEducationImage? image,
  }) async {
    final response = await _sendStaffWrite(
      'PATCH',
      _educationUri('manage/distributions/$id/'),
      payload,
      image: image,
    );
    _assertStaffSuccess(response, allowed: const [200]);
    return EducationDistribution.fromJson(
      jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>,
      normalizeUrl: normalizeUrl,
    );
  }

  Future<void> deleteDistribution(int id) async {
    if (accountTransport == null) await _ensureCsrf();
    final response = await _sendAuth(
      'DELETE',
      _educationUri('manage/distributions/$id/'),
    );
    _assertStaffSuccess(response, allowed: const [204]);
  }

  Map<String, String> _toMultipartFields(Map<String, dynamic> payload) {
    final fields = <String, String>{};
    for (final entry in payload.entries) {
      final value = entry.value;
      fields[entry.key] = switch (value) {
        null => '',
        bool flag => flag ? 'true' : 'false',
        _ => '$value',
      };
    }
    return fields;
  }

  Future<http.Response> _sendStaffWrite(
    String method,
    Uri uri,
    Map<String, dynamic> payload, {
    PickedEducationImage? image,
  }) async {
    if (image != null) {
      return _sendAuthMultipart(
        method,
        uri,
        fields: _toMultipartFields(payload),
        image: image,
      );
    }
    if (accountTransport == null) await _ensureCsrf();
    return _sendAuth(method, uri, jsonBody: payload);
  }

  Future<void> _ensureCsrf() async {
    if (accountTransport != null) return;
    if ((_csrfToken != null && _csrfToken!.isNotEmpty) ||
        (_cookies['csrftoken'] != null && _cookies['csrftoken']!.isNotEmpty)) {
      return;
    }
    try {
      final response = await _sendAuth(
        'GET',
        _origin.resolve('/accounts/login/'),
      );
      _updateCsrfFromHtml(utf8.decode(response.bodyBytes));
    } catch (_) {
      // Lanjutkan; server akan menolak jika memang memerlukan token.
    }
  }

  void _updateCsrfFromHtml(String htmlText) {
    final forward = RegExp(
      r'''name=["']csrfmiddlewaretoken["'][^>]*value=["']([^"']+)["']''',
    ).firstMatch(htmlText);
    final reverse = RegExp(
      r'''value=["']([^"']+)["'][^>]*name=["']csrfmiddlewaretoken["']''',
    ).firstMatch(htmlText);
    final token = forward?.group(1) ?? reverse?.group(1);
    if (token != null && token.isNotEmpty) _csrfToken = token;
  }

  Future<http.Response> _sendAuth(
    String method,
    Uri uri, {
    Map<String, String>? formFields,
    Map<String, dynamic>? jsonBody,
  }) async {
    final transport = accountTransport;
    if (transport != null && formFields == null) {
      final path = uri.hasQuery ? '${uri.path}?${uri.query}' : uri.path;
      try {
        return await transport.request(
          method,
          path,
          jsonBody: jsonBody,
          requiresSession: false,
          unsafe: method != 'GET',
          notifySessionExpired: false,
        );
      } on AccountException catch (error) {
        if (error.code == 'api_version_mismatch') {
          throw const EducationApiException(
            'Data atau fitur pengelolaan tidak ditemukan di server.',
            statusCode: 404,
          );
        }
        throw EducationApiException(
          error.message,
          statusCode: error.statusCode,
        );
      }
    }

    final request = http.Request(method, uri)..followRedirects = kIsWeb;
    if (!kIsWeb) {
      request.headers['Referer'] = uri.toString();
      if (_cookies.isNotEmpty) {
        request.headers['Cookie'] = _cookies.entries
            .map((entry) => '${entry.key}=${entry.value}')
            .join('; ');
      }
    }
    final csrf = _cookies['csrftoken'] ?? _csrfToken;
    if (method != 'GET' && csrf != null && csrf.isNotEmpty) {
      request.headers['X-CSRFToken'] = csrf;
    }
    if (formFields != null) {
      request.bodyFields = formFields;
    } else if (jsonBody != null) {
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode(jsonBody);
    }

    try {
      final streamed = await _authClient
          .send(request)
          .timeout(const Duration(seconds: 15));
      final response = await http.Response.fromStream(streamed);
      if (!kIsWeb) _extractCookies(response.headers['set-cookie']);
      return response;
    } on TimeoutException {
      throw const EducationApiException('Waktu koneksi habis. Coba lagi.');
    } on http.ClientException {
      throw const EducationApiException(
        'Tidak dapat terhubung ke server KelolaKita.',
      );
    }
  }

  Future<http.Response> _sendAuthMultipart(
    String method,
    Uri uri, {
    required Map<String, String> fields,
    required PickedEducationImage image,
  }) async {
    final transport = accountTransport;
    final request = http.MultipartRequest(method, uri)
      ..followRedirects = kIsWeb
      ..fields.addAll(fields)
      ..files.add(
        http.MultipartFile.fromBytes(
          'image',
          image.bytes,
          filename: image.filename,
        ),
      );
    request.headers['Accept'] = 'application/json';

    int? transportGen;
    if (transport != null) {
      String csrf;
      try {
        csrf = await transport.csrf();
      } on AccountException catch (error) {
        throw EducationApiException(
          error.message,
          statusCode: error.statusCode,
        );
      }
      transportGen = transport.cookies.generation;
      request.headers['X-CSRFToken'] = csrf;
      if (!kIsWeb) {
        request.headers['Referer'] = uri.toString();
        final cookie = transport.cookies.header(uri);
        if (cookie != null) request.headers['Cookie'] = cookie;
      }
    } else {
      await _ensureCsrf();
      if (!kIsWeb) {
        request.headers['Referer'] = uri.toString();
        if (_cookies.isNotEmpty) {
          request.headers['Cookie'] = _cookies.entries
              .map((entry) => '${entry.key}=${entry.value}')
              .join('; ');
        }
      }
      final csrf = _cookies['csrftoken'] ?? _csrfToken;
      if (csrf != null && csrf.isNotEmpty) {
        request.headers['X-CSRFToken'] = csrf;
      }
    }

    try {
      final streamed = await _authClient
          .send(request)
          .timeout(const Duration(seconds: 20));
      final response = await http.Response.fromStream(streamed)
          .timeout(const Duration(seconds: 20));
      if (!kIsWeb) {
        if (transport != null && transportGen != null) {
          if (transport.cookies.generation == transportGen) {
            transport.cookies.apply(
              response.headers['set-cookie'],
              uri,
              transportGen,
            );
            await transport.cookies.flush();
          }
        } else {
          _extractCookies(response.headers['set-cookie']);
        }
      }
      return response;
    } on TimeoutException {
      throw const EducationApiException('Waktu koneksi habis. Coba lagi.');
    } on http.ClientException {
      throw const EducationApiException(
        'Tidak dapat terhubung ke server KelolaKita.',
      );
    }
  }

  void _extractCookies(String? header) {
    if (header == null || header.isEmpty) return;
    for (final part in header.split(RegExp(r',(?=\s*[\w-]+=)'))) {
      final pair = part.split(';').first.trim();
      final eq = pair.indexOf('=');
      if (eq < 1) continue;
      final key = pair.substring(0, eq).trim();
      final value = pair.substring(eq + 1).trim();
      if (key == 'sessionid' || key == 'csrftoken') {
        if (value.isEmpty) {
          _cookies.remove(key);
        } else {
          _cookies[key] = value;
          if (key == 'csrftoken') _csrfToken = value;
        }
      }
    }
  }

  void _assertStaffSuccess(
    http.Response response, {
    required List<int> allowed,
  }) {
    if (allowed.contains(response.statusCode)) return;
    if (response.statusCode == 401 || response.statusCode == 403) {
      throw EducationApiException(
        'Akses ditolak. Pastikan kamu login sebagai pengelola aktif.',
        statusCode: response.statusCode,
      );
    }
    throw EducationApiException(
      _extractErrorMessage(
        response,
        fallback: 'Permintaan tidak dapat diproses.',
      ),
      statusCode: response.statusCode,
    );
  }

  String _extractErrorMessage(
    http.Response response, {
    required String fallback,
  }) {
    try {
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is Map<String, dynamic>) {
        if (decoded['detail'] is String) return decoded['detail'] as String;
        final parts = <String>[];
        for (final value in decoded.values) {
          if (value is List && value.isNotEmpty) {
            parts.add('${value.first}');
          } else if (value is String && value.isNotEmpty) {
            parts.add(value);
          }
        }
        if (parts.isNotEmpty) return parts.join('\n');
      }
    } catch (_) {
      // Abaikan body non-JSON.
    }
    return '$fallback (HTTP ${response.statusCode})';
  }

  void close() {
    if (_ownsPublicClient) _publicClient.close();
    if (_ownsAuthClient) _authClient.close();
  }
}
