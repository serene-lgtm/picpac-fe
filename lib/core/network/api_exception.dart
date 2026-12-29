import 'dart:convert';

class ApiException implements Exception {
  ApiException(this.message, {this.statusCode, this.retryAfter});

  final String message;
  final int? statusCode;
  final Duration? retryAfter;

  String get serverError {
    try {
      final body = jsonDecode(message);
      if (body is Map && body['error'] is String) {
        return body['error'] as String;
      }
    } on FormatException {
      // Local validation errors and upstream proxies may return plain text.
    }
    return message;
  }

  @override
  String toString() =>
      statusCode == null ? message : '$message (HTTP $statusCode)';
}
