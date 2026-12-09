import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;

import '../../account/account_client.dart'
    if (dart.library.js_interop) '../../account/account_client_web.dart';
import '../../account/account_profile.dart';
import '../../account/account_transport.dart';

class ApiClient {
  ApiClient({
    String baseUrl = const String.fromEnvironment('API_BASE_URL'),
    http.Client? client,
  }) : _base = Uri.tryParse(baseUrl.trim()),
       _client = client ?? createAccountClient(),
       _ownsClient = client == null;

  static const _penangananPath = '/api/v1/pengajuan/';

  final Uri? _base;
  final http.Client _client;
  final bool _ownsClient;
  http.Client? _uploadClient;

  Uri get _penangananUri {
    final base = _base;
    if (base == null ||
        !base.hasAuthority ||
        (base.scheme != 'http' && base.scheme != 'https')) {
      throw const FormatException(
        'API_BASE_URL harus berupa URL HTTP(S) yang valid.',
      );
    }
    return base.resolve(_penangananPath);
  }

  Future<http.Response> getPenanganan() {
    return _client.get(
      _penangananUri,
      headers: const {'Accept': 'application/json'},
    );
  }

  Future<http.Response> postPenanganan({
    required String token,
    required Map<String, dynamic> data,
  }) {
    return _client.post(
      _penangananUri,
      headers: {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        'Authorization': 'Token $token',
      },
      body: jsonEncode(data),
    );
  }

  Future<http.Response> getPenangananWithSession({
    required AccountTransport transport,
  }) => transport.request('GET', _penangananPath, requiresSession: true);

  /// Foto pengajuan hanya dilayani Django untuk sesi yang berhak (pemilik atau
  /// manager), sehingga `Image.network` tanpa cookie selalu mendapat 404.
  /// Mengembalikan `null` bila foto tidak dapat diambil.
  Future<Uint8List?> getPhotoWithSession({
    required AccountTransport transport,
    required String url,
  }) async {
    final uri = Uri.tryParse(url);
    if (uri == null || uri.path.isEmpty) return null;
    final path = uri.hasQuery ? '${uri.path}?${uri.query}' : uri.path;
    try {
      final response = await transport.request('GET', path);
      if (response.statusCode < 200 || response.statusCode >= 300) return null;
      return response.bodyBytes;
    } on AccountException {
      return null;
    }
  }

  Future<http.Response> patchPenangananWithSession({
    required AccountTransport transport,
    required String id,
    required Map<String, dynamic> data,
  }) => transport.request(
    'PATCH',
    '$_penangananPath${Uri.encodeComponent(id)}/',
    jsonBody: data,
    requiresSession: true,
    unsafe: true,
  );

  Future<http.Response> deletePenangananWithSession({
    required AccountTransport transport,
    required String id,
  }) => transport.request(
    'DELETE',
    '$_penangananPath${Uri.encodeComponent(id)}/',
    requiresSession: true,
    unsafe: true,
  );

  Future<http.Response> postPenangananWithSession({
    required AccountTransport transport,
    required Map<String, dynamic> data,
    Uint8List? imageBytes,
    String? imageName,
  }) {
    if (imageBytes == null) {
      return transport.request(
        'POST',
        _penangananPath,
        jsonBody: data,
        requiresSession: true,
        unsafe: true,
      );
    }
    return _postMultipartWithSession(
      transport: transport,
      fields: {
        for (final e in data.entries)
          if (e.value != null) e.key: e.value.toString(),
      },
      imageBytes: imageBytes,
      imageName: (imageName == null || imageName.isEmpty)
          ? 'foto.jpg'
          : imageName,
    );
  }

  Future<http.Response> _postMultipartWithSession({
    required AccountTransport transport,
    required Map<String, String> fields,
    required Uint8List imageBytes,
    required String imageName,
  }) async {
    final uri = transport.origin.resolve(_penangananPath);
    final csrf = await transport.csrf();
    final cookies = transport.cookies;
    final generation = cookies.generation;

    final request = http.MultipartRequest('POST', uri)
      ..followRedirects = false
      ..fields.addAll(fields)
      ..files.add(
        http.MultipartFile.fromBytes('foto', imageBytes, filename: imageName),
      );
    request.headers['Accept'] = 'application/json';
    request.headers['X-CSRFToken'] = csrf;
    if (!kIsWeb) {
      request.headers['Referer'] = uri.toString();
      final cookie = cookies.header(uri);
      if (cookie != null) request.headers['Cookie'] = cookie;
    }
    // Jangan set Content-Type: MultipartRequest mengisinya (beserta boundary).

    _uploadClient ??= createAccountClient();
    const limit = Duration(seconds: 60);

    try {
      final streamed = await _uploadClient!.send(request).timeout(limit);
      final response = await http.Response.fromStream(streamed).timeout(limit);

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
            if (body['code'] == 'csrf_failed') {
              await transport.refreshCsrf();
            } else if (body['code'] == 'authentication_required') {
              transport.onSessionExpired?.call();
            }
          }
        } catch (_) {
          // Biarkan UI menampilkan pesan HTTP biasa.
        }
      }
      return response;
    } on TimeoutException {
      throw AccountException(
        'Koneksi terlalu lama. Periksa jaringan dan coba lagi.',
        uncertain: true,
      );
    } on http.ClientException {
      throw AccountException(
        'Tidak dapat terhubung ke Django. Periksa jaringan dan API_BASE_URL.',
        uncertain: true,
      );
    }
  }

  void close() {
    _uploadClient?.close();
    if (_ownsClient) _client.close();
  }
}
