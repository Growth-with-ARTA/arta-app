import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/api/auth_interceptor.dart';
import '../../../core/format.dart';
import '../../../core/session/session_view_model.dart';

/// One thing that stands out, with the figure of the server that it is about.
typedef Finding = ({String text, String name, String figure});

/// What AI wrote about a period, as the server checked and kept it.
class Insight {
  Insight.fromJson(Map<String, dynamic> json)
    : outdated = json['outdated'] as bool,
      createdAt = DateTime.parse(json['created_at'] as String).toLocal(),
      findings = [
        for (final item in json['findings'] as List)
          (
            text: item['text'] as String,
            name: item['name'] as String,
            figure: item['figure'] as String,
          ),
      ],
      interpretation = json['interpretation'] as String,
      suggestions = [for (final text in json['suggestions'] as List) '$text'],
      limits = [for (final text in json['limits'] as List) '$text'];

  /// The records of the period changed after this was written.
  final bool outdated;
  final DateTime createdAt;
  final List<Finding> findings;
  final String interpretation;
  final List<String> suggestions;
  final List<String> limits;
}

/// A period that ended. [insight] is null until there is one.
class PeriodInsight {
  const PeriodInsight(this.start, this.end, this.insight);

  PeriodInsight.fromJson(Map<String, dynamic> json)
    : start = DateTime.parse(json['period']['start'] as String),
      end = DateTime.parse(json['period']['end'] as String),
      insight = switch (json['insight']) {
        final Map<String, dynamic> insight => Insight.fromJson(insight),
        _ => null,
      };

  final DateTime start;
  final DateTime end;
  final Insight? insight;

  /// Its address in the app, "2026-11-25".
  String get key => apiDate(start);
}

final insightRepositoryProvider = Provider<InsightRepository>(
  (ref) => InsightRepository(
    ref.watch(authorizedDioProvider),
    ref.watch(sessionProvider.select((s) => s.userId)),
  ),
);

/// Insights live on the server only, so all of this needs a connection.
class InsightRepository {
  const InsightRepository(this._dio, this._userId);

  final Dio _dio;
  final String? _userId;

  /// Longer than the API gives the language model.
  static const _patience = Duration(seconds: 100);

  /// Another browser tab may have signed in as someone else meanwhile.
  Map<String, Object?> get _mine => {AuthInterceptor.onlyFor: _userId};

  Future<List<PeriodInsight>> all() => guarded(() async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/insights',
      options: Options(extra: _mine),
    );
    return [
      for (final item in response.data!['items'] as List)
        PeriodInsight.fromJson(item as Map<String, dynamic>),
    ];
  });

  /// Has the insight of the period that began on [key] written.
  Future<Insight> create(String key) => guarded(() async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/insights',
      data: {'period_start': key},
      options: Options(extra: _mine, receiveTimeout: _patience),
    );
    return Insight.fromJson(response.data!);
  });
}
