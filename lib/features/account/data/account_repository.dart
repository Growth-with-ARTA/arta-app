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
      isAdmin = json['is_admin'] as bool,
      periodStartDay = json['period_start_day'] as int,
      periodStart = DateTime.parse(json['period']['start'] as String),
      periodEnd = DateTime.parse(json['period']['end'] as String);

  final String email;
  final String displayName;
  final bool isAdmin;
  final int periodStartDay;

  /// The current period, worked out by the server.
  final DateTime periodStart;
  final DateTime periodEnd;
}

class AccountRepository {
  const AccountRepository(this._dio);

  final Dio _dio;

  /// Returns the profile afterwards, as JSON.
  Future<Map<String, dynamic>> update(Map<String, Object?> fields) => guarded(
    () async =>
        (await _dio.patch<Map<String, dynamic>>('/me', data: fields)).data!,
  );
}
