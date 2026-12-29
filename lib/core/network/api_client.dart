import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'api_exception.dart';

class ApiClient {
  ApiClient({
    required String baseUrl,
    HttpClient? httpClient,
    this.accessTokenProvider,
    this.onUnauthorized,
    this.onSessionExpired,
    this.timeout = const Duration(seconds: 20),
  }) : _baseUri = Uri.parse(baseUrl),
       _httpClient = httpClient ?? HttpClient();

  final Uri _baseUri;
  final HttpClient _httpClient;
  final String? Function()? accessTokenProvider;
  final Future<bool> Function()? onUnauthorized;
  final Future<void> Function(String? accessToken)? onSessionExpired;
  final Duration timeout;

  Future<bool>? _refreshInFlight;
  String? _refreshedFromToken;
  String? _refreshedToToken;

  Future<Map<String, dynamic>> getJson(
    String path, {
    Map<String, String?> queryParameters = const {},
    bool requiresAuth = true,
  }) {
    return _sendWithRefresh(
      requiresAuth: requiresAuth,
      send: () async {
        final uri = _buildUri(path, queryParameters);
        final request = await _httpClient.getUrl(uri).timeout(timeout);
        request.headers.set(HttpHeaders.acceptHeader, 'application/json');
        _setAuthorizationHeader(request, requiresAuth: requiresAuth);
        return request.close().timeout(timeout);
      },
    );
  }

  Future<Map<String, dynamic>> postJson(
    String path, {
    required Map<String, dynamic> body,
    bool requiresAuth = true,
  }) {
    return _sendWithRefresh(
      requiresAuth: requiresAuth,
      send: () async {
        final uri = _buildUri(path);
        final request = await _httpClient.postUrl(uri).timeout(timeout);
        request.headers
          ..set(HttpHeaders.acceptHeader, 'application/json')
          ..set(
            HttpHeaders.contentTypeHeader,
            'application/json; charset=utf-8',
          );
        _setAuthorizationHeader(request, requiresAuth: requiresAuth);
        request.add(utf8.encode(jsonEncode(body)));
        return request.close().timeout(timeout);
      },
    );
  }

  Future<Map<String, dynamic>> putJson(
    String path, {
    required Map<String, dynamic> body,
    bool requiresAuth = true,
    bool refreshOnUnauthorized = true,
  }) {
    return _sendWithRefresh(
      requiresAuth: requiresAuth,
      refreshOnUnauthorized: refreshOnUnauthorized,
      send: () async {
        final uri = _buildUri(path);
        final request = await _httpClient.putUrl(uri).timeout(timeout);
        request.headers
          ..set(HttpHeaders.acceptHeader, 'application/json')
          ..set(
            HttpHeaders.contentTypeHeader,
            'application/json; charset=utf-8',
          );
        _setAuthorizationHeader(request, requiresAuth: requiresAuth);
        request.add(utf8.encode(jsonEncode(body)));
        return request.close().timeout(timeout);
      },
    );
  }

  Future<Map<String, dynamic>> patchJson(
    String path, {
    required Map<String, dynamic> body,
    bool requiresAuth = true,
  }) {
    return _sendWithRefresh(
      requiresAuth: requiresAuth,
      send: () async {
        final uri = _buildUri(path);
        final request = await _httpClient
            .openUrl('PATCH', uri)
            .timeout(timeout);
        request.headers
          ..set(HttpHeaders.acceptHeader, 'application/json')
          ..set(
            HttpHeaders.contentTypeHeader,
            'application/json; charset=utf-8',
          );
        _setAuthorizationHeader(request, requiresAuth: requiresAuth);
        request.add(utf8.encode(jsonEncode(body)));
        return request.close().timeout(timeout);
      },
    );
  }

  Future<Map<String, dynamic>> deleteJson(
    String path, {
    Map<String, dynamic>? body,
    bool requiresAuth = true,
  }) {
    return _sendWithRefresh(
      requiresAuth: requiresAuth,
      send: () async {
        final uri = _buildUri(path);
        final request = await _httpClient.deleteUrl(uri).timeout(timeout);
        request.headers.set(HttpHeaders.acceptHeader, 'application/json');
        _setAuthorizationHeader(request, requiresAuth: requiresAuth);
        if (body != null) {
          request.headers.set(
            HttpHeaders.contentTypeHeader,
            'application/json; charset=utf-8',
          );
          request.add(utf8.encode(jsonEncode(body)));
        }
        return request.close().timeout(timeout);
      },
    );
  }

  Future<Map<String, dynamic>> postMultipart(
    String path, {
    required Map<String, String> fields,
    MultipartFilePart? file,
    List<MultipartFilePart> files = const [],
    bool requiresAuth = true,
  }) {
    return _sendMultipart(
      'POST',
      path,
      fields: fields,
      file: file,
      files: files,
      requiresAuth: requiresAuth,
    );
  }

  Future<Map<String, dynamic>> putMultipart(
    String path, {
    required Map<String, String> fields,
    MultipartFilePart? file,
    List<MultipartFilePart> files = const [],
    bool requiresAuth = true,
  }) {
    return _sendMultipart(
      'PUT',
      path,
      fields: fields,
      file: file,
      files: files,
      requiresAuth: requiresAuth,
    );
  }

  Future<Map<String, dynamic>> _sendMultipart(
    String method,
    String path, {
    required Map<String, String> fields,
    MultipartFilePart? file,
    List<MultipartFilePart> files = const [],
    required bool requiresAuth,
  }) {
    return _sendWithRefresh(
      requiresAuth: requiresAuth,
      send: () async {
        final uri = _buildUri(path);
        final boundary = 'picpac-${DateTime.now().microsecondsSinceEpoch}';
        final request = await _httpClient.openUrl(method, uri).timeout(timeout);
        request.headers
          ..set(HttpHeaders.acceptHeader, 'application/json')
          ..set(
            HttpHeaders.contentTypeHeader,
            'multipart/form-data; boundary=$boundary',
          );
        _setAuthorizationHeader(request, requiresAuth: requiresAuth);

        for (final entry in fields.entries) {
          request.write('--$boundary\r\n');
          request.write(
            'Content-Disposition: form-data; name="${entry.key}"\r\n',
          );
          request.write('Content-Type: text/plain; charset=utf-8\r\n\r\n');
          request.add(utf8.encode(entry.value));
          request.write('\r\n');
        }
        final allFiles = [if (file != null) file, ...files];
        for (final file in allFiles) {
          request.write('--$boundary\r\n');
          request.write(
            'Content-Disposition: form-data; name="${file.fieldName}"; '
            'filename="${file.fileName}"\r\n',
          );
          request.write('Content-Type: ${file.contentType}\r\n\r\n');
          request.add(await file.bytes);
          request.write('\r\n');
        }
        request.write('--$boundary--\r\n');

        return request.close().timeout(timeout);
      },
    );
  }

  Future<Map<String, dynamic>> _sendWithRefresh({
    required bool requiresAuth,
    bool refreshOnUnauthorized = true,
    required Future<HttpClientResponse> Function() send,
  }) async {
    var requestToken = accessTokenProvider?.call();
    var response = await send();
    var body = await utf8.decodeStream(response);

    final isAuthorizationFailure =
        refreshOnUnauthorized || _isAccessTokenError(body);
    if (isAuthorizationFailure &&
        _shouldRefresh(response.statusCode, requiresAuth)) {
      final currentToken = accessTokenProvider?.call();
      final refreshed = currentToken != requestToken
          ? requestToken == _refreshedFromToken &&
                currentToken == _refreshedToToken
          : await _refreshAuthorization();
      if (refreshed) {
        requestToken = accessTokenProvider?.call();
        response = await send();
        body = await utf8.decodeStream(response);
      }
    }

    if (requiresAuth &&
        response.statusCode == 401 &&
        (refreshOnUnauthorized || _isAccessTokenError(body))) {
      await onSessionExpired?.call(requestToken);
    }

    return _decodeObjectBody(body, response);
  }

  bool _isAccessTokenError(String body) {
    try {
      final decoded = jsonDecode(body);
      return decoded is Map &&
          decoded['error'] is String &&
          (decoded['error'] as String).startsWith('access token ');
    } catch (_) {
      return false;
    }
  }

  bool _shouldRefresh(int statusCode, bool requiresAuth) {
    if (!requiresAuth) return false;
    final token = accessTokenProvider?.call()?.trim();
    return statusCode == 401 && token != null && token.isNotEmpty;
  }

  Future<bool> _refreshAuthorization() async {
    final active = _refreshInFlight;
    if (active != null) {
      return active;
    }
    final previousToken = accessTokenProvider?.call();
    final future = onUnauthorized?.call() ?? Future<bool>.value(false);
    _refreshInFlight = future;
    try {
      final refreshed = await future;
      if (refreshed) {
        _refreshedFromToken = previousToken;
        _refreshedToToken = accessTokenProvider?.call();
      }
      return refreshed;
    } finally {
      if (identical(_refreshInFlight, future)) {
        _refreshInFlight = null;
      }
    }
  }

  Uri _buildUri(
    String path, [
    Map<String, String?> queryParameters = const {},
  ]) {
    final normalizedPath = path.startsWith('/') ? path : '/$path';
    final filteredQuery = <String, String>{};
    for (final entry in queryParameters.entries) {
      final value = entry.value;
      if (value != null && value.isNotEmpty) {
        filteredQuery[entry.key] = value;
      }
    }
    return _baseUri.replace(
      path: '${_baseUri.path.replaceFirst(RegExp(r'/$'), '')}$normalizedPath',
      queryParameters: filteredQuery.isEmpty ? null : filteredQuery,
    );
  }

  String resolveUrl(String url) {
    final value = url.trim();
    if (value.isEmpty) return '';
    final uri = Uri.tryParse(value);
    if (uri != null && uri.hasScheme) {
      if (uri.scheme == 'http' && !_isLocalHost(uri.host)) {
        return uri.replace(scheme: 'https').toString();
      }
      return uri.toString();
    }
    if (value.startsWith('//')) {
      return '${_baseUri.scheme}:$value';
    }
    final firstSegment = value.split('/').first;
    if (firstSegment.contains('.') && !value.startsWith('/')) {
      return 'https://$value';
    }
    return _baseUri.resolve(value).toString();
  }

  bool _isLocalHost(String host) {
    return host == 'localhost' ||
        host == '127.0.0.1' ||
        host == '0.0.0.0' ||
        host == '::1';
  }

  Duration? _parseRetryAfter(HttpClientResponse response) {
    final value = response.headers[HttpHeaders.retryAfterHeader];
    if (value == null || value.length != 1) return null;
    final text = value.single.trim();
    if (!RegExp(r'^[0-9]+$').hasMatch(text)) return null;
    final seconds = int.tryParse(text);
    // SMS quotas can only block until the start of next month.
    if (seconds == null || seconds > const Duration(days: 31).inSeconds) {
      return null;
    }
    return Duration(seconds: seconds);
  }

  Map<String, dynamic> _decodeObjectBody(
    String body,
    HttpClientResponse response,
  ) {
    final statusCode = response.statusCode;
    if (statusCode < 200 || statusCode >= 300) {
      throw ApiException(
        body.isEmpty ? '请求失败' : body,
        statusCode: statusCode,
        retryAfter: _parseRetryAfter(response),
      );
    }
    if (body.isEmpty) {
      return <String, dynamic>{};
    }
    final decoded = jsonDecode(body);
    if (decoded is Map<String, dynamic>) {
      return decoded;
    }
    throw ApiException('接口返回格式不是 JSON object', statusCode: statusCode);
  }

  void _setAuthorizationHeader(
    HttpClientRequest request, {
    required bool requiresAuth,
  }) {
    if (!requiresAuth) return;
    final token = accessTokenProvider?.call()?.trim();
    if (token == null || token.isEmpty) return;
    request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
  }
}

class MultipartFilePart {
  MultipartFilePart({
    required this.fieldName,
    required this.fileName,
    required this.contentType,
    required this.bytes,
  });

  final String fieldName;
  final String fileName;
  final String contentType;
  final Future<List<int>> bytes;
}
