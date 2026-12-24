import 'package:dio/dio.dart';

import 'api_exception.dart';

/// Adds the access token, and on a 401 renews it once and repeats the request.
class AuthInterceptor extends Interceptor {
  AuthInterceptor(
    this._dio, {
    required this.accessToken,
    required this.userId,
    required this.refresh,
  });

  final Dio _dio;
  final String? Function() accessToken;
  final String? Function() userId;
  final Future<void> Function() refresh;

  static const _repeated = 'auth_repeated';

  /// In `extra`: the account a request belongs to. Browser tabs share the
  /// session, so another tab may have signed in as someone else meanwhile, and
  /// the data of one account must never reach the other.
  static const onlyFor = 'auth_only_for';

  void _checkOwner(RequestOptions options) {
    final owner = options.extra[onlyFor];
    if (owner != null && owner != userId()) {
      throw const ApiException('account_changed', 'Akunnya sudah berganti.');
    }
  }

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    try {
      if (accessToken() == null) await refresh();
      _checkOwner(options);
    } on ApiException catch (error) {
      return handler.reject(
        DioException(requestOptions: options, error: error),
      );
    }
    options.headers['Authorization'] = 'Bearer ${accessToken()}';
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final options = err.requestOptions;
    if (err.response?.statusCode != 401 || options.extra[_repeated] == true) {
      return handler.next(err);
    }
    try {
      // Skip the refresh when another request already did it meanwhile.
      if (options.headers['Authorization'] == 'Bearer ${accessToken()}') {
        await refresh();
      }
      _checkOwner(options);
      options.extra[_repeated] = true;
      handler.resolve(await _dio.fetch<Object?>(options));
    } on ApiException catch (error) {
      handler.reject(DioException(requestOptions: options, error: error));
    } on DioException catch (error) {
      handler.reject(error);
    }
  }
}
