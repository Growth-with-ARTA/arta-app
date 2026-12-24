import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/session/auth_repository.dart';
import '../../../core/session/session_view_model.dart';

final registrationRepositoryProvider = Provider<RegistrationRepository>(
  (ref) => RegistrationRepository(ref.watch(authorizedDioProvider)),
);

class Registration {
  Registration.fromJson(Map<String, dynamic> json)
    : id = json['id'] as String,
      displayName = json['display_name'] as String,
      email = json['email'] as String,
      status = AccountStatus.values.byName(json['status'] as String),
      createdAt = DateTime.parse(json['created_at'] as String).toLocal();

  final String id;
  final String displayName;
  final String email;
  final AccountStatus status;
  final DateTime createdAt;
}

/// The /admin/registrations endpoints. Anyone but the admin gets a 404.
class RegistrationRepository {
  const RegistrationRepository(this._dio);

  final Dio _dio;

  Future<List<Registration>> list(AccountStatus status) => guarded(() async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/admin/registrations',
      queryParameters: {'status': status.name},
    );
    return [
      for (final item in response.data!['items'] as List)
        Registration.fromJson(item as Map<String, dynamic>),
    ];
  });

  Future<Registration> approve(String id) => _decide(id, 'approve');

  /// Also takes access away from an active account and ends its sessions.
  Future<Registration> reject(String id) => _decide(id, 'reject');

  Future<Registration> _decide(String id, String decision) => guarded(
    () async => Registration.fromJson(
      (await _dio.post<Map<String, dynamic>>(
        '/admin/registrations/$id/$decision',
      )).data!,
    ),
  );
}
