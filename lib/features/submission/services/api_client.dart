import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../account/account_transport.dart';

class ApiClient {
  ApiClient({
    String baseUrl = const String.fromEnvironment('API_BASE_URL'),
    http.Client? client,
  }) : _base = Uri.tryParse(baseUrl.trim()),
       _client = client ?? http.Client(),
       _ownsClient = client == null;

  static const _penangananPath = '/api/v1/penanganan/';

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

  Future<http.Response> postPenangananWithSession({
    required AccountTransport transport,
    required Map<String, dynamic> data,
  }) => transport.request(
    'POST',
    _penangananPath,
    jsonBody: data,
    requiresSession: true,
    unsafe: true,
  );

  void close() {
    if (_ownsClient) _client.close();
  }
}
