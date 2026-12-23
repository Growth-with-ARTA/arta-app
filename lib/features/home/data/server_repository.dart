import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/api_exception.dart';

final serverRepositoryProvider = Provider<ServerRepository>(
  (ref) => ServerRepository(ref.watch(dioProvider)),
);

class ServerRepository {
  const ServerRepository(this._dio);

  final Dio _dio;

  /// Succeeds when the API and its database answer. The health routes sit at
  /// the server root, outside /api/v1.
  Future<void> checkReady() async {
    final url = Uri.parse(_dio.options.baseUrl).resolve('/health/ready');
    try {
      await _dio.getUri<Object?>(url);
    } on DioException catch (error) {
      throw ApiException.from(error);
    }
  }
}
