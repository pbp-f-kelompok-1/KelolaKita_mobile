import 'dart:convert';
import 'dart:typed_data';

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

  /// Upload foto bisa jauh lebih lama dari request JSON biasa.
  static const _uploadTimeout = Duration(seconds: 60);

  final Uri? _base;
  final http.Client _client;
  final bool _ownsClient;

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

  /// Mengirim pengajuan baru sebagai `multipart/form-data`, dengan atau tanpa
  /// foto, agar hanya ada satu bentuk request. Multipart tidak mengenal
  /// `null`, jadi nilai `null` tidak dikirim dan Django memakai default-nya.
  Future<http.Response> postPenangananWithSession({
    required AccountTransport transport,
    required Map<String, dynamic> data,
    Uint8List? imageBytes,
    String? imageName,
  }) => transport.request(
    'POST',
    _penangananPath,
    fields: {
      for (final e in data.entries)
        if (e.value != null) e.key: e.value.toString(),
    },
    files: [
      if (imageBytes != null)
        http.MultipartFile.fromBytes(
          'foto',
          imageBytes,
          filename: (imageName == null || imageName.isEmpty)
              ? 'foto.jpg'
              : imageName,
        ),
    ],
    requiresSession: true,
    unsafe: true,
    timeout: _uploadTimeout,
  );

  void close() {
    if (_ownsClient) _client.close();
  }
}
