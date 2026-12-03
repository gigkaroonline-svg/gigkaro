import 'package:dio/dio.dart';

class ApiException implements Exception {
  ApiException(this.message, {this.statusCode, this.isNetwork = false});

  final String message;
  final int? statusCode;
  final bool isNetwork;

  factory ApiException.fromDio(DioException error) {
    if (error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.sendTimeout ||
        error.type == DioExceptionType.receiveTimeout) {
      // Slow/unreachable host — not the same as device offline.
      return ApiException('The request timed out. Please try again.');
    }
    if (error.type == DioExceptionType.connectionError) {
      // Host/DNS/TLS failures happen even when the phone has internet — do not
      // label this as "no internet" (that incorrectly marks the app offline).
      return ApiException(
        'Can’t reach GigKaro right now. Please try again.',
        isNetwork: true,
      );
    }

    final status = error.response?.statusCode;
    final data = error.response?.data;
    String message = 'Request failed. Please try again.';
    if (data is Map && data['error'] is String) {
      final err = (data['error'] as String).trim();
      if (err.isNotEmpty) message = err;
    } else if (error.message != null && error.message!.trim().isNotEmpty) {
      message = error.message!.trim();
    }

    return ApiException(
      message,
      statusCode: status,
      isNetwork: status != null && status >= 500,
    );
  }

  @override
  String toString() => message;
}
