import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_exception.dart';
import '../../auth/state/session_view_model.dart';

final accountRepositoryProvider = Provider<AccountRepository>(
  (ref) => AccountRepository(ref.watch(authorizedDioProvider)),
);

class Me {
  Me.fromJson(Map<String, dynamic> json)
    : email = json['email'] as String,
      displayName = json['display_name'] as String,
      isAdmin = json['is_admin'] as bool;

  final String email;
  final String displayName;
  final bool isAdmin;
}

class AccountRepository {
  const AccountRepository(this._dio);

  final Dio _dio;

  Future<Me> me() => guarded(
    () async =>
        Me.fromJson((await _dio.get<Map<String, dynamic>>('/me')).data!),
  );
}
