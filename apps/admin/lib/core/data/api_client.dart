import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../storage/key_value_store.dart';
import 'app_failure.dart';

/// The only door to the JOBY Web API. It holds the session token, adds it to
/// every request and turns error responses into [AppFailure].
class ApiClient {
  ApiClient({
    required this.baseUrl,
    required KeyValueStore store,
    http.Client? client,
  }) : _store = store,
       _client = client ?? http.Client();

  static const String tokenKey = 'joby.admin.token';
  static const Duration timeout = Duration(seconds: 20);

  final String baseUrl;
  final KeyValueStore _store;
  final http.Client _client;

  /// Called when the server no longer accepts the session.
  void Function()? onSessionExpired;

  bool get hasToken => _store.read(tokenKey) != null;

  Future<void> saveToken(String token) => _store.write(tokenKey, token);

  Future<void> clearToken() => _store.remove(tokenKey);

  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, String>? query,
  }) => _json('GET', path, query: query);

  Future<Map<String, dynamic>> post(String path, [Object? body]) =>
      _json('POST', path, body: body ?? const <String, Object?>{});

  Future<Map<String, dynamic>> put(String path, Object body) =>
      _json('PUT', path, body: body);

  Future<void> delete(String path, {Map<String, String>? query}) =>
      _json('DELETE', path, query: query);

  Future<Map<String, dynamic>> upload(String path, Uint8List bytes) =>
      _json('POST', path, bytes: bytes);

  /// Sends text (a PDF as base64) and waits longer: an AI reads it first.
  Future<Map<String, dynamic>> uploadText(
    String path,
    String text, {
    Map<String, String>? query,
  }) => _json(
    'POST',
    path,
    query: query,
    text: text,
    wait: const Duration(minutes: 3),
  );

  Future<Map<String, dynamic>> _json(
    String method,
    String path, {
    Map<String, String>? query,
    Object? body,
    Uint8List? bytes,
    String? text,
    Duration? wait,
  }) async {
    final uri = Uri.parse('$baseUrl$path').replace(queryParameters: query);
    final request = http.Request(method, uri);
    final token = _store.read(tokenKey);
    if (token != null) request.headers['Authorization'] = 'Bearer $token';
    if (body != null) {
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode(body);
    } else if (bytes != null) {
      request.headers['Content-Type'] = 'application/octet-stream';
      request.bodyBytes = bytes;
    } else if (text != null) {
      request.headers['Content-Type'] = 'text/plain; charset=utf-8';
      request.body = text;
    }

    final http.Response response;
    try {
      final streamed = await _client.send(request).timeout(wait ?? timeout);
      response = await http.Response.fromStream(
        streamed,
      ).timeout(wait ?? timeout);
    } on TimeoutException {
      throw const AppFailure(FailureCode.network);
    } on http.ClientException {
      throw const AppFailure(FailureCode.network);
    }

    final data = _decode(response);
    if (response.statusCode >= 200 && response.statusCode < 300) return data;

    final code = failureFor(response.statusCode, data['error']);
    if (code == FailureCode.sessionExpired) {
      await clearToken();
      onSessionExpired?.call();
    }
    final detail = data['detail'];
    throw AppFailure(code, detail is String && detail.isNotEmpty ? detail : null);
  }

  static Map<String, dynamic> _decode(http.Response response) {
    if (response.bodyBytes.isEmpty) return const {};
    try {
      final value = jsonDecode(utf8.decode(response.bodyBytes));
      return value is Map<String, dynamic> ? value : const {};
    } on FormatException {
      return const {};
    }
  }

  /// The API answers with a stable `error` code next to the status.
  static FailureCode failureFor(int status, Object? error) => switch (status) {
    401 => FailureCode.sessionExpired,
    403 =>
      error == 'not_an_admin' ? FailureCode.notAnAdmin : FailureCode.notAllowed,
    404 => FailureCode.notFound,
    409 => switch (error) {
      'last_admin' => FailureCode.lastAdmin,
      'category_in_use' => FailureCode.categoryInUse,
      'duplicate' => FailureCode.invalidInput,
      _ => FailureCode.notAllowed,
    },
    413 || 415 => FailureCode.invalidInput,
    422 =>
      error == 'incomplete'
          ? FailureCode.incompleteJob
          : FailureCode.invalidInput,
    429 =>
      error == 'ai_quota'
          ? FailureCode.aiQuota
          : FailureCode.tooManyAttempts,
    502 => error == 'ai_failed' ? FailureCode.aiFailed : FailureCode.server,
    503 =>
      error == 'import_unavailable'
          ? FailureCode.importUnavailable
          : FailureCode.server,
    _ => FailureCode.server,
  };
}
