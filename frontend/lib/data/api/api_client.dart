import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../../core/config/app_config.dart';
import 'token_store.dart';

class ApiException implements Exception {
  ApiException(this.statusCode, this.message);

  final int statusCode;
  final String message;

  @override
  String toString() => 'ApiException($statusCode): $message';
}

class ApiNetworkException implements Exception {
  ApiNetworkException(this.message);

  final String message;

  @override
  String toString() => 'ApiNetworkException: $message';
}

class ApiUnauthorizedException extends ApiException {
  ApiUnauthorizedException(super.statusCode, super.message);
}

class ApiClient {
  ApiClient({
    String? baseUrl,
    http.Client? httpClient,
    TokenStore? tokenStore,
    this.timeout = const Duration(seconds: 10),
  }) : baseUrl = (baseUrl ?? AppConfig.apiBaseUrl).replaceAll(
         RegExp(r'/$'),
         '',
       ),
       _http = httpClient ?? http.Client(),
       tokenStore = tokenStore ?? MemoryTokenStore();

  final String baseUrl;
  final http.Client _http;
  final TokenStore tokenStore;
  final Duration timeout;
  AuthTokens? _tokens;
  bool _tokensLoaded = false;

  Future<void> loadTokens() async {
    if (_tokensLoaded) return;
    _tokens = await tokenStore.read();
    _tokensLoaded = true;
  }

  Future<AuthTokens?> readTokens() async {
    await loadTokens();
    return _tokens;
  }

  Future<bool> get hasSession async {
    await loadTokens();
    return _tokens != null;
  }

  Future<String?> get accessToken async {
    await loadTokens();
    return _tokens?.accessToken;
  }

  Future<String?> get refreshToken async {
    await loadTokens();
    return _tokens?.refreshToken;
  }

  Future<void> saveTokens(AuthTokens tokens) async {
    _tokens = tokens;
    _tokensLoaded = true;
    await tokenStore.write(tokens);
  }

  Future<void> clearTokens() async {
    _tokens = null;
    _tokensLoaded = true;
    await tokenStore.clear();
  }

  Future<dynamic> getJson(String path, {bool auth = true}) {
    return request('GET', path, auth: auth);
  }

  Future<dynamic> postJson(String path, {Object? body, bool auth = true}) {
    return request('POST', path, body: body, auth: auth);
  }

  Future<dynamic> patchJson(String path, {Object? body, bool auth = true}) {
    return request('PATCH', path, body: body, auth: auth);
  }

  Future<dynamic> deleteJson(String path, {bool auth = true}) {
    return request('DELETE', path, auth: auth);
  }

  Future<dynamic> request(
    String method,
    String path, {
    Object? body,
    bool auth = true,
    bool retryOnUnauthorized = true,
  }) async {
    await loadTokens();
    final tokens = _tokens;
    final headers = <String, String>{
      'Accept': 'application/json',
      if (body != null) 'Content-Type': 'application/json',
      if (auth && tokens != null)
        'Authorization': 'Bearer ${tokens.accessToken}',
    };
    final uri = Uri.parse('$baseUrl$path');
    final encodedBody = body == null ? null : jsonEncode(body);
    http.Response response;
    try {
      response = await _send(
        method,
        uri,
        headers: headers,
        body: encodedBody,
      ).timeout(timeout);
    } on SocketException catch (error) {
      throw ApiNetworkException('Tidak dapat terhubung ke server: $error');
    } on http.ClientException catch (error) {
      throw ApiNetworkException('Koneksi jaringan gagal: ${error.message}');
    } on TimeoutException {
      throw ApiNetworkException('Koneksi ke server waktu habis');
    }

    if (response.statusCode == 401 &&
        auth &&
        retryOnUnauthorized &&
        tokens != null) {
      final refreshed = await _refreshTokens(tokens.refreshToken);
      if (refreshed) {
        return request(
          method,
          path,
          body: body,
          auth: auth,
          retryOnUnauthorized: false,
        );
      }
      await clearTokens();
      throw ApiUnauthorizedException(401, _extractMessage(response.body));
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      final message = _extractMessage(response.body);
      if (response.statusCode == 401) {
        throw ApiUnauthorizedException(response.statusCode, message);
      }
      throw ApiException(response.statusCode, message);
    }
    if (response.body.trim().isEmpty) {
      return <String, dynamic>{};
    }
    try {
      return jsonDecode(response.body);
    } on FormatException {
      return <String, dynamic>{'raw': response.body};
    }
  }

  Future<http.Response> _send(
    String method,
    Uri uri, {
    required Map<String, String> headers,
    String? body,
  }) {
    switch (method) {
      case 'GET':
        return _http.get(uri, headers: headers);
      case 'POST':
        return _http.post(uri, headers: headers, body: body);
      case 'PATCH':
        return _http.patch(uri, headers: headers, body: body);
      case 'DELETE':
        return _http.delete(uri, headers: headers, body: body);
      case 'PUT':
        return _http.put(uri, headers: headers, body: body);
      default:
        throw ArgumentError.value(
          method,
          'method',
          'Metode HTTP tidak dikenal',
        );
    }
  }

  Future<bool> _refreshTokens(String refreshToken) async {
    try {
      final response = await _http
          .post(
            Uri.parse('$baseUrl/auth/refresh'),
            headers: const <String, String>{
              'Accept': 'application/json',
              'Content-Type': 'application/json',
            },
            body: jsonEncode(<String, String>{'refreshToken': refreshToken}),
          )
          .timeout(timeout);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        return false;
      }
      final decoded = jsonDecode(response.body);
      if (decoded is! Map) return false;
      final access = decoded['accessToken'];
      final refresh = decoded['refreshToken'];
      if (access is! String || refresh is! String) return false;
      await saveTokens(AuthTokens(accessToken: access, refreshToken: refresh));
      return true;
    } on Object {
      return false;
    }
  }

  static String _extractMessage(String body) {
    if (body.trim().isEmpty) return 'Permintaan gagal';
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map) {
        final message = decoded['message'];
        if (message is String) return message;
        if (message is List) return message.join(', ');
        if (decoded['error'] is String) return decoded['error'] as String;
      }
    } on FormatException {
      // biarkan fallback
    }
    return body;
  }

  void close() {
    _http.close();
  }
}
