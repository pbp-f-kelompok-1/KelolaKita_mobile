import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../account/account_client.dart'
    if (dart.library.js_interop) '../account/account_client_web.dart';
import 'schedule_models.dart';

/// Kegagalan dari API jadwal, dengan pesan yang siap ditampilkan.
class ScheduleException implements Exception {
  const ScheduleException(
    this.message, {
    this.code,
    this.statusCode,
    this.fieldErrors = const {},
    this.uncertain = false,
  });

  final String message;

  /// Kode error server, mis. `validation_error`, `session_full`.
  final String? code;
  final int? statusCode;

  /// Pesan per field untuk `validation_error`.
  final Map<String, List<String>> fieldErrors;

  /// `true` bila permintaan tulis terputus sehingga hasilnya belum pasti.
  final bool uncertain;

  bool get requiresLogin => code == 'authentication_required';

  @override
  String toString() => message;
}

/// Sumber data jadwal. Dipisah dari HTTP agar halaman bisa diuji dengan data palsu.
abstract interface class ScheduleRepository {
  Future<List<Schedule>> list({ScheduleStatus? status});
  Future<ScheduleOptions> options({int? editingId});
  Future<Schedule> detail(int id);
  Future<Schedule> create(ScheduleDraft draft);
  Future<Schedule> update(int id, ScheduleDraft draft);
  Future<void> cancel(int id);
}

/// Satu permintaan same-origin ke Django.
///
/// Bentuknya sengaja sama dengan `AccountTransport.request`, sehingga saat
/// autentikasi diintegrasikan cukup diganti dengan adapter ke transport sesi
/// bersama, tanpa mengubah [ScheduleApi] maupun halaman.
typedef ScheduleRequest = Future<http.Response> Function(
  String method,
  String sameOriginPath, {
  Map<String, dynamic>? jsonBody,
  bool unsafe,
});

/// Transport sederhana tanpa login: mengirim JSON, mengambil token CSRF untuk
/// permintaan tulis, dan meneruskan cookie `csrftoken`/`sessionid` di memori
/// (native). Di Flutter Web cookie dikelola browser lewat `withCredentials`.
class ScheduleHttpTransport {
  ScheduleHttpTransport({
    String baseUrl = const String.fromEnvironment('API_BASE_URL'),
    http.Client? client,
  }) : _base = Uri.tryParse(baseUrl.trim()),
       _client = client ?? createAccountClient(),
       _ownsClient = client == null;

  final Uri? _base;
  final http.Client _client;
  final bool _ownsClient;
  final Map<String, String> _cookies = {};
  String? _csrfToken;

  Uri get _origin {
    final base = _base;
    if (base == null ||
        !base.hasAuthority ||
        !const {'http', 'https'}.contains(base.scheme)) {
      throw const ScheduleException(
        'API_BASE_URL belum diatur. Jalankan aplikasi dengan URL Django.',
      );
    }
    return base;
  }

  Future<http.Response> call(
    String method,
    String sameOriginPath, {
    Map<String, dynamic>? jsonBody,
    bool unsafe = false,
  }) async {
    if (unsafe && _csrfToken == null) await _loadCsrf();
    final uri = _origin.resolve(sameOriginPath);
    final request = http.Request(method, uri)..followRedirects = false;
    request.headers['Accept'] = 'application/json';
    if (!kIsWeb) {
      request.headers['Referer'] = uri.toString();
      if (_cookies.isNotEmpty) {
        request.headers['Cookie'] = _cookies.entries
            .map((entry) => '${entry.key}=${entry.value}')
            .join('; ');
      }
    }
    if (unsafe) request.headers['X-CSRFToken'] = _csrfToken ?? '';
    if (jsonBody != null) {
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode(jsonBody);
    }
    try {
      final streamed = await _client
          .send(request)
          .timeout(const Duration(seconds: 15));
      final response = await http.Response.fromStream(streamed)
          .timeout(const Duration(seconds: 15));
      _rememberCookies(response.headers['set-cookie']);
      return response;
    } on TimeoutException {
      throw ScheduleException(
        'Koneksi terlalu lama. Periksa jaringan lalu coba lagi.',
        uncertain: unsafe,
      );
    } on http.ClientException {
      throw ScheduleException(
        'Tidak dapat terhubung ke server KelolaKita. Periksa jaringan.',
        uncertain: unsafe,
      );
    }
  }

  Future<void> _loadCsrf() async {
    final response = await call('GET', '/api/v1/accounts/csrf/');
    try {
      final body = jsonDecode(utf8.decode(response.bodyBytes));
      final token = body is Map ? body['csrf_token'] : null;
      if (response.statusCode != 200 || token is! String || token.isEmpty) {
        throw const FormatException();
      }
      _csrfToken = token;
    } on FormatException {
      throw const ScheduleException(
        'Token keamanan belum tersedia. Coba lagi.',
      );
    }
  }

  void _rememberCookies(String? header) {
    if (kIsWeb || header == null) return;
    for (final cookie in header.split(RegExp(r',(?=\s*[\w-]+=)'))) {
      final pair = cookie.split(';').first.trim();
      final index = pair.indexOf('=');
      if (index < 1) continue;
      final name = pair.substring(0, index);
      if (name == 'csrftoken' || name == 'sessionid') {
        _cookies[name] = pair.substring(index + 1);
      }
    }
  }

  void close() {
    if (_ownsClient) _client.close();
  }
}

/// Klien REST untuk `/api/v1/jadwal/`.
class ScheduleApi implements ScheduleRepository {
  ScheduleApi({ScheduleRequest? request, ScheduleHttpTransport? transport})
    : _transport = request == null
          ? (transport ?? ScheduleHttpTransport())
          : null {
    _request = request ?? _transport!.call;
  }

  final ScheduleHttpTransport? _transport;
  late final ScheduleRequest _request;

  static const _base = '/api/v1/jadwal/';

  @override
  Future<List<Schedule>> list({ScheduleStatus? status}) async {
    final query = switch (status) {
      ScheduleStatus.scheduled || ScheduleStatus.locked => '?status=terjadwal',
      ScheduleStatus.finished => '?status=selesai',
      null => '',
    };
    final body = await _send('GET', '$_base$query');
    return _decode(() {
      final rows = body['jadwal'];
      if (rows is! List) throw const FormatException();
      return rows
          .map((row) => Schedule.fromJson(row as Map<String, dynamic>))
          .toList(growable: false);
    });
  }

  @override
  Future<ScheduleOptions> options({int? editingId}) async {
    final query = editingId == null ? '' : '?jadwal=$editingId';
    final body = await _send('GET', '${_base}opsi/$query');
    return _decode(() => ScheduleOptions.fromJson(body));
  }

  @override
  Future<Schedule> detail(int id) async =>
      _schedule(await _send('GET', '$_base$id/'));

  @override
  Future<Schedule> create(ScheduleDraft draft) async => _schedule(
    await _send('POST', _base, jsonBody: draft.toJson(), unsafe: true),
  );

  @override
  Future<Schedule> update(int id, ScheduleDraft draft) async => _schedule(
    await _send('PUT', '$_base$id/', jsonBody: draft.toJson(), unsafe: true),
  );

  @override
  Future<void> cancel(int id) async {
    await _send('DELETE', '$_base$id/', unsafe: true);
  }

  void close() => _transport?.close();

  Schedule _schedule(Map<String, dynamic> body) => _decode(() {
    final row = body['jadwal'];
    if (row is! Map<String, dynamic>) throw const FormatException();
    return Schedule.fromJson(row);
  });

  T _decode<T>(T Function() parse) {
    try {
      return parse();
    } on FormatException {
      throw const ScheduleException(
        'Data jadwal dari server tidak dikenali. Perbarui aplikasi lalu coba lagi.',
      );
    } on TypeError {
      throw const ScheduleException(
        'Data jadwal dari server tidak dikenali. Perbarui aplikasi lalu coba lagi.',
      );
    }
  }

  Future<Map<String, dynamic>> _send(
    String method,
    String path, {
    Map<String, dynamic>? jsonBody,
    bool unsafe = false,
  }) async {
    final response = await _request(
      method,
      path,
      jsonBody: jsonBody,
      unsafe: unsafe,
    );
    if (response.statusCode == 204) return const {};
    Object? body;
    try {
      body = jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException {
      body = null;
    }
    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (body is Map<String, dynamic>) return body;
      throw const ScheduleException(
        'Respons jadwal dari server tidak dikenali.',
      );
    }
    throw _error(
      response.statusCode,
      body is Map<String, dynamic> ? body : null,
    );
  }

  static ScheduleException _error(int statusCode, Map<String, dynamic>? body) {
    final code = body?['code'] is String ? body!['code'] as String : null;
    final detail = body?['detail'] is String ? body!['detail'] as String : null;
    final fields = <String, List<String>>{};
    final errors = body?['errors'];
    if (errors is Map) {
      for (final entry in errors.entries) {
        final messages = entry.value is List
            ? (entry.value as List).whereType<String>().toList()
            : <String>[if (entry.value is String) entry.value as String];
        if (messages.isNotEmpty) fields['${entry.key}'] = messages;
      }
    }
    final message = switch (code) {
      'authentication_required' =>
        'Masuk ke akun KelolaKita untuk melihat dan membuat jadwal setoran.',
      'csrf_failed' => 'Sesi keamanan kedaluwarsa. Muat ulang lalu coba lagi.',
      'validation_error' =>
        fields.containsKey('non_field_errors')
            ? fields['non_field_errors']!.first
            : 'Periksa kembali isian jadwal.',
      _ when detail != null && statusCode < 500 => detail,
      _ when statusCode == 404 => 'Jadwal tidak ditemukan.',
      _ => 'Server jadwal sedang bermasalah. Coba lagi nanti.',
    };
    return ScheduleException(
      message,
      code: code,
      statusCode: statusCode,
      fieldErrors: fields,
    );
  }
}
