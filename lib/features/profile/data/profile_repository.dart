import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/api/auth_interceptor.dart';
import '../../../core/session/session_view_model.dart';

final profileRepositoryProvider = Provider<ProfileRepository>(
  (ref) => ProfileRepository(
    ref.watch(authorizedDioProvider),
    ref.watch(sessionProvider.select((s) => s.userId)),
  ),
);

/// The names are those of the API.
enum Gender {
  male('Pria', 'Mas'),
  female('Wanita', 'Mba');

  const Gender(this.label, this.title);

  final String label;

  /// How ARTA addresses them.
  final String title;
}

/// The names are those of the API.
enum Employment {
  employee('Karyawan tetap'),
  contract('Karyawan kontrak'),
  freelance('Pekerja lepas'),
  business('Punya usaha'),
  student('Pelajar'),
  none('Tidak bekerja');

  const Employment(this.label);

  final String label;
}

class Me {
  Me.fromJson(Map<String, dynamic> json)
    : email = json['email'] as String,
      displayName = json['display_name'] as String,
      isAdmin = json['is_admin'] as bool,
      periodStartDay = json['period_start_day'] as int,
      periodStart = DateTime.parse(json['period']['start'] as String),
      periodEnd = DateTime.parse(json['period']['end'] as String),
      maritalStatus = json['marital_status'] as String?,
      hasChildren = json['has_children'] as bool?,
      plansChildren = json['plans_children'] as bool?,
      supportsOthers = json['supports_others'] as bool?,
      employment = Employment.values.asNameMap()[json['employment']],
      incomeNote = json['income_note'] as String? ?? '',
      livingCost = json['living_cost'] as int?,
      emergencyBasis = json['emergency_basis'] as String? ?? 'expense',
      emergencyMultiplier = json['emergency_multiplier'] as int?,
      gender = Gender.values.asNameMap()[json['gender']],
      birthPlace = json['birth_place'] as String?,
      birthDate = switch (json['birth_date']) {
        final String day => DateTime.parse(day),
        _ => null,
      },
      age = json['age'] as int?,
      aiEnabled = json['ai_enabled'] as bool? ?? false,
      webSearchEnabled = json['web_search_enabled'] as bool? ?? false;

  final String email;
  final String displayName;
  final bool isAdmin;
  final int periodStartDay;

  /// The current period, worked out by the server.
  final DateTime periodStart;
  final DateTime periodEnd;

  /// "single" or "married"; null until the user says so, like all until [employment].
  final String? maritalStatus;
  final bool? hasChildren;
  final bool? plansChildren;

  /// Someone besides a partner and children, such as parents.
  final bool? supportsOthers;
  final Employment? employment;

  /// How the income may change, in the words of the user.
  final String incomeNote;

  /// What a month costs without the bills and installments that come back.
  final int? livingCost;

  /// "expense" or "income".
  final String emergencyBasis;

  /// Null to follow the family.
  final int? emergencyMultiplier;

  /// Null until the user fills them in.
  final Gender? gender;
  final String? birthPlace;
  final DateTime? birthDate;

  /// In whole years, worked out by the server.
  final int? age;

  /// Whether the user lets ARTA send data to a language model.
  final bool aiEnabled;

  /// Whether Tanya ARTA may search the web.
  final bool webSearchEnabled;

  /// "Halo, Mas Budi": never the whole name.
  String get greeting => greet(displayName, gender);
}

String greet(String name, [Gender? gender]) {
  final words = name.trim().split(RegExp(r'\s+'));
  // "M. Budi" and "Dr. Ani" go by what comes after.
  final first = words.firstWhere(
    (word) => word.length > 1 && !word.endsWith('.'),
    orElse: () => words.first,
  );
  return ['Halo,', ?gender?.title, first].join(' ');
}

/// Somewhere this account is signed in.
class Device {
  Device.fromJson(Map<String, dynamic> json)
    : id = json['id'] as String,
      userAgent = json['user_agent'] as String,
      lastActiveAt = DateTime.parse(json['last_active_at'] as String).toLocal(),
      isCurrent = json['current'] as bool;

  final String id;
  final String userAgent;
  final DateTime lastActiveAt;
  final bool isCurrent;

  bool get isPhone =>
      _isApp || RegExp('Android|iPhone|iPad').hasMatch(userAgent);

  /// The Android app sends the name of its HTTP library.
  bool get _isApp => userAgent.startsWith('Dart/');

  // The first match counts: most browsers also claim to be Chrome or Safari.
  static const _browsers = {
    'Edg': 'Edge',
    'OPR/': 'Opera',
    'SamsungBrowser/': 'Samsung Internet',
    'Firefox/': 'Firefox',
    'FxiOS/': 'Firefox',
    'CriOS/': 'Chrome',
    'Chrome/': 'Chrome',
    'Safari/': 'Safari',
  };
  static const _systems = {
    'iPhone': 'iPhone',
    'iPad': 'iPad',
    'Android': 'Android',
    'Windows': 'Windows',
    'CrOS': 'ChromeOS',
    'Macintosh': 'Mac',
    'Linux': 'Linux',
  };

  /// "Chrome di Windows". Browsers say what they like here, so it is a hint.
  String get name {
    if (_isApp) return 'Aplikasi Android';
    String? find(Map<String, String> names) =>
        names[names.keys.where(userAgent.contains).firstOrNull];
    return switch ((find(_browsers), find(_systems))) {
      (null, null) => 'Perangkat tidak dikenal',
      (final browser?, null) => browser,
      (null, final system?) => system,
      (final browser?, final system?) => '$browser di $system',
    };
  }
}

class ProfileRepository {
  const ProfileRepository(this._dio, this._userId);

  final Dio _dio;
  final String? _userId;

  /// Another browser tab may have signed in as someone else meanwhile.
  Options get _mine => Options(extra: {AuthInterceptor.onlyFor: _userId});

  /// Returns the profile afterwards, as JSON.
  Future<Map<String, dynamic>> update(Map<String, Object?> fields) => guarded(
    () async =>
        (await _dio.patch<Map<String, dynamic>>('/me', data: fields)).data!,
  );

  /// Like [update]. It must never reach the account of someone else.
  Future<Map<String, dynamic>> setAi({required bool enabled, bool? web}) =>
      guarded(
        () async => (await _dio.put<Map<String, dynamic>>(
          '/me/ai-consent',
          data: {'enabled': enabled, 'web_search': ?web},
          options: _mine,
        )).data!,
      );

  Future<List<Device>> devices() => guarded(() async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/auth/sessions',
      options: _mine,
    );
    return [
      for (final item in response.data!['items'] as List)
        Device.fromJson(item as Map<String, dynamic>),
    ];
  });

  Future<void> signOutDevice(String id) =>
      guarded(() => _dio.delete<void>('/auth/sessions/$id', options: _mine));

  /// Everything the server keeps about this account.
  Future<Map<String, dynamic>> export() => guarded(
    () async => (await _dio.get<Map<String, dynamic>>(
      '/me/export',
      options: _mine,
    )).data!,
  );

  /// Deletes the account and all its data on the server, for good.
  Future<void> delete(String password) => guarded(
    () =>
        _dio.delete<void>('/me', data: {'password': password}, options: _mine),
  );
}
