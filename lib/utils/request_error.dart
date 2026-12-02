import 'package:dio/dio.dart';

/// What to tell the doctor when a request threw: the server's own message
/// when it sent one (a refused login comes back as an error status with
/// `msg`), otherwise [fallback].
String requestErrorMessage(Object error, String fallback) {
  if (error is DioException) {
    final data = error.response?.data;
    if (data is Map) {
      for (final key in const ['msg', 'message']) {
        final value = data[key];
        if (value is String && value.trim().isNotEmpty) return value.trim();
      }
    }
  }
  return fallback;
}
