import 'package:dio/dio.dart';

/// Every failed request, in one shape that screens can show.
class ApiException implements Exception {
  const ApiException(
    this.code,
    this.message, {
    this.fields = const {},
    this.status,
    this.current,
  });

  /// Reads the API error format, or explains a failure that never got one.
  factory ApiException.from(DioException error) {
    // Renewing the session failed before the request was even sent.
    if (error.error case final ApiException cause) return cause;
    final data = error.response?.data;
    if (data case {
      'error': {'code': final String code, 'message': final String message},
    }) {
      final fields = (data['error'] as Map)['fields'];
      return ApiException(
        code,
        message,
        fields: {
          if (fields is Map)
            for (final entry in fields.entries)
              '${entry.key}': '${entry.value}',
        },
        status: error.response?.statusCode,
        current: data['current'] as Map<String, dynamic>?,
      );
    }

    return switch (error.type) {
      DioExceptionType.connectionTimeout ||
      DioExceptionType.sendTimeout ||
      DioExceptionType.receiveTimeout => const ApiException(
        'timeout',
        'Server terlalu lama menjawab. Coba lagi.',
      ),
      DioExceptionType.connectionError => const ApiException(
        'network',
        'Tidak bisa tersambung ke server. Periksa koneksi Anda.',
      ),
      _ when (error.response?.statusCode ?? 0) >= 500 => const ApiException(
        'server',
        'Server sedang bermasalah. Coba lagi sebentar.',
      ),
      _ => const ApiException('unknown', 'Terjadi kesalahan. Coba lagi.'),
    };
  }

  final String code;
  final String message;

  /// Validation messages keyed by request field.
  final Map<String, String> fields;

  /// Null when the server gave no answer of its own.
  final int? status;

  /// The row as the server has it now, with a `conflict`.
  final Map<String, dynamic>? current;

  @override
  String toString() => 'ApiException($code)';
}

/// Runs [call] and turns what Dio throws into an [ApiException].
Future<T> guarded<T>(Future<T> Function() call) async {
  try {
    return await call();
  } on DioException catch (error) {
    throw ApiException.from(error);
  }
}
