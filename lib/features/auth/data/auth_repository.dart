import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/api_exception.dart';

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepository(ref.watch(dioProvider)),
);

class User {
  const User({
    required this.id,
    required this.email,
    required this.displayName,
  });

  final String id;
  final String email;
  final String displayName;
}

class Session {
  Session.fromJson(Map<String, dynamic> json)
    : accessToken = json['access_token'] as String,
      refreshToken = json['refresh_token'] as String,
      user = User(
        id: json['user']['id'] as String,
        email: json['user']['email'] as String,
        displayName: json['user']['display_name'] as String,
      );

  final String accessToken;
  final String refreshToken;
  final User user;
}

enum AccountStatus { pending, active, rejected }

/// The /auth endpoints. They need no access token, so this uses the plain Dio.
class AuthRepository {
  const AuthRepository(this._dio);

  final Dio _dio;

  Future<void> register({
    required String name,
    required String email,
    required String password,
  }) => _post('register', {
    'display_name': name,
    'email': email,
    'password': password,
  });

  Future<void> resendVerification(String email) =>
      _post('resend-verification', {'email': email});

  Future<void> forgotPassword(String email) =>
      _post('forgot-password', {'email': email});

  Future<AccountStatus> verifyEmail(String token, String password) async =>
      _status(
        await _post('verify-email', {'token': token, 'password': password}),
      );

  Future<AccountStatus> resetPassword(String token, String password) async =>
      _status(
        await _post('reset-password', {'token': token, 'password': password}),
      );

  Future<Session> login(String email, String password) async =>
      Session.fromJson(
        (await _post('login', {'email': email, 'password': password}))!,
      );

  Future<Session> refresh(String refreshToken) async => Session.fromJson(
    (await _post('refresh', {'refresh_token': refreshToken}))!,
  );

  Future<void> logout(String refreshToken) =>
      _post('logout', {'refresh_token': refreshToken});

  static AccountStatus _status(Map<String, dynamic>? json) =>
      AccountStatus.values.byName(json!['account_status'] as String);

  Future<Map<String, dynamic>?> _post(
    String path,
    Map<String, String> body,
  ) async {
    try {
      final response = await _dio.post<Object?>('/auth/$path', data: body);
      final data = response.data;
      return data is Map<String, dynamic> ? data : null;
    } on DioException catch (error) {
      throw ApiException.from(error);
    }
  }
}
