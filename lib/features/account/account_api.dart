import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'package:http/http.dart' as http;

import 'account_profile.dart';
import 'account_transport.dart';
import 'session_store.dart';

class AccountApi {
  AccountApi({
    String baseUrl = const String.fromEnvironment('API_BASE_URL'),
    http.Client? client,
    SessionStore? store,
    AccountTransport? transport,
  }) : _ownsTransport = transport == null,
       transport =
           transport ??
           AccountTransport(baseUrl: baseUrl, client: client, store: store);

  final AccountTransport transport;
  final bool _ownsTransport;
  static const _root = '/api/v1/accounts/';

  Future<AccountProfile?> restore() async {
    if (!await transport.restore()) return null;
    final browserMarker = kIsWeb && await transport.hasBrowserMarker();
    // The controller owns expiry cleanup. A superseded restore must not
    // clear credentials established by a newer login.
    try {
      return await profile(notifySessionExpired: !kIsWeb || browserMarker);
    } on AccountException catch (failure) {
      if (kIsWeb && !browserMarker && failure.expired) return null;
      rethrow;
    }
  }

  Future<AccountProfile> login(
    String username,
    String password, {
    bool rememberMe = true,
  }) async {
    await transport.csrf();
    final response = await transport.request(
      'POST',
      '${_root}login/',
      jsonBody: {
        'username': username,
        'password': password,
        'remember_me': rememberMe,
      },
      unsafe: true,
    );
    final body = _success(response, 200);
    final account = _account(body);
    transport.setFreshCsrf(_string(body, 'csrf_token'));
    transport.advanceSession();
    await transport.markAuthenticated();
    return account;
  }

  Future<AccountProfile> register(Map<String, String> fields) async {
    await transport.csrf();
    final response = await transport.request(
      'POST',
      '${_root}register/',
      jsonBody: {
        'username': fields['username'] ?? '',
        'first_name': fields['first_name'] ?? '',
        'last_name': fields['last_name'] ?? '',
        'email': fields['email'] ?? '',
        'password': fields['password1'] ?? '',
        'password_confirmation': fields['password2'] ?? '',
      },
      unsafe: true,
    );
    final body = _success(response, 201);
    final account = _account(body);
    transport.setFreshCsrf(_string(body, 'csrf_token'));
    transport.advanceSession();
    await transport.markAuthenticated();
    return account;
  }

  Future<AccountProfile> profile({bool notifySessionExpired = true}) async {
    final response = await transport.request(
      'GET',
      '${_root}me/',
      requiresSession: true,
      notifySessionExpired: notifySessionExpired,
    );
    return _account(_success(response, 200));
  }

  Future<AccountProfile> updateProfile(Map<String, String> fields) async {
    final body = ProfilePatch(fields).toJson();
    final response = await transport.request(
      'PATCH',
      '${_root}me/',
      jsonBody: body,
      requiresSession: true,
      unsafe: true,
    );
    return _account(_success(response, 200));
  }

  Future<void> changePassword(
    String currentPassword,
    String newPassword,
    String confirmation,
  ) async {
    final response = await transport.request(
      'POST',
      '${_root}me/password/',
      jsonBody: {
        'current_password': currentPassword,
        'new_password': newPassword,
        'new_password_confirmation': confirmation,
      },
      requiresSession: true,
      unsafe: true,
    );
    _emptySuccess(response);
    transport.advanceSession();
  }

  Future<void> deactivate(
    String currentPassword, {
    required bool confirmed,
  }) async {
    if (!confirmed) {
      throw const AccountException('Konfirmasi penonaktifan diperlukan.');
    }
    final response = await transport.request(
      'POST',
      '${_root}me/deactivate/',
      jsonBody: {'current_password': currentPassword, 'confirm': true},
      requiresSession: true,
      unsafe: true,
    );
    _emptySuccess(response);
    await clearSession();
  }

  Future<void> logout() async {
    final response = await transport.request(
      'POST',
      '${_root}logout/',
      jsonBody: {},
      requiresSession: true,
      unsafe: true,
    );
    _emptySuccess(response);
    await clearSession();
  }

  Future<void> clearSession() => transport.clear();

  Map<String, dynamic> _success(http.Response response, int expected) {
    if (response.statusCode != expected) throw _error(response);
    try {
      final value = jsonDecode(utf8.decode(response.bodyBytes));
      if (value is! Map<String, dynamic>) throw const FormatException();
      return value;
    } catch (_) {
      throw const AccountException(
        'Respons akun Django tidak dikenali.',
        code: 'malformed_response',
      );
    }
  }

  void _emptySuccess(http.Response response) {
    if (response.statusCode != 204) throw _error(response);
    if (response.bodyBytes.isNotEmpty) {
      throw const AccountException(
        'Respons akun Django tidak dikenali.',
        code: 'malformed_response',
      );
    }
  }

  AccountProfile _account(Map<String, dynamic> body) {
    try {
      return AccountProfile.fromEnvelope(body);
    } on FormatException {
      throw const AccountException(
        'Data akun Django tidak lengkap.',
        code: 'malformed_response',
      );
    }
  }

  String _string(Map<String, dynamic> body, String key) {
    final value = body[key];
    if (value is! String || value.isEmpty) {
      throw const AccountException(
        'Respons akun Django tidak lengkap.',
        code: 'malformed_response',
      );
    }
    return value;
  }

  AccountException _error(http.Response response) {
    try {
      final body = jsonDecode(utf8.decode(response.bodyBytes));
      if (body is! Map || body['code'] is! String) {
        throw const FormatException();
      }
      final code = body['code'] as String;
      final errors = <String, List<String>>{};
      if (code == 'validation_error') {
        final raw = body['errors'];
        if (raw is! Map) throw const FormatException();
        for (final entry in raw.entries) {
          if (entry.key is! String ||
              entry.value is! List ||
              (entry.value as List).any((item) => item is! String)) {
            throw const FormatException();
          }
          errors[entry.key as String] = (entry.value as List).cast<String>();
        }
      }
      final detail = body['detail'];
      final message = errors.isNotEmpty
          ? errors.values.expand((values) => values).join('\n')
          : detail is String
          ? detail
          : _fallback(code);
      return AccountException(
        message,
        code: code,
        statusCode: response.statusCode,
        expired: code == 'authentication_required',
        fieldErrors: errors,
      );
    } catch (_) {
      return AccountException(
        response.statusCode >= 500
            ? 'Layanan akun Django sedang bermasalah.'
            : 'Respons kesalahan akun tidak dikenali.',
        statusCode: response.statusCode,
        code: 'malformed_response',
      );
    }
  }

  String _fallback(String code) => switch (code) {
    'csrf_failed' => 'Token keamanan tidak valid. Coba lagi.',
    'already_authenticated' =>
      'Keluar dari akun saat ini sebelum berganti akun.',
    'account_closure_blocked' =>
      'Akun masih memiliki pengajuan atau jadwal aktif.',
    'account_closure_not_allowed' => 'Akun ini tidak dapat ditutup sendiri.',
    _ => 'Permintaan akun belum dapat diproses.',
  };

  void close() {
    if (_ownsTransport) transport.close();
  }
}
