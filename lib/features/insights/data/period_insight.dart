import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/api/auth_interceptor.dart';
import '../../../core/format.dart';
import '../../../core/session/session_view_model.dart';

/// The names are those of the API.
enum InsightKind {
  week('Minggu'),
  month('Bulan'),
  year('Tahun'),

  /// Days that the user chose.
  custom('Pilihan');

  const InsightKind(this.label);

  final String label;
}

/// The days that an insight is about.
class InsightRange {
  const InsightRange(this.kind, this.start, this.end);

  /// Reads a [key]; null when it is none.
  static InsightRange? of(String key) {
    final parts = key.split('_');
    if (parts.length != 3) return null;
    final kind = InsightKind.values.asNameMap()[parts[0]];
    final start = DateTime.tryParse(parts[1]);
    final end = DateTime.tryParse(parts[2]);
    return kind == null || start == null || end == null
        ? null
        : InsightRange(kind, start, end);
  }

  final InsightKind kind;
  final DateTime start;
  final DateTime end;

  /// Its address in the app, "week_2026-12-14_2026-12-20".
  String get key => '${kind.name}_${apiDate(start)}_${apiDate(end)}';

  String get label =>
      kind == InsightKind.year ? '${start.year}' : formatRange(start, end);
}

/// One thing that stands out, with the figure of the server that it is about.
typedef Finding = ({String text, String name, String figure});

/// What AI wrote about a range, as the server checked and kept it.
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

/// A range that ended or was chosen. [insight] is null until there is one.
class PeriodInsight {
  const PeriodInsight(this.range, this.insight);

  PeriodInsight.fromJson(InsightKind kind, Map<String, dynamic> json)
    : range = InsightRange(
        kind,
        DateTime.parse(json['period']['start'] as String),
        DateTime.parse(json['period']['end'] as String),
      ),
      insight = switch (json['insight']) {
        final Map<String, dynamic> insight => Insight.fromJson(insight),
        _ => null,
      };

  final InsightRange range;
  final Insight? insight;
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

  Future<List<PeriodInsight>> all(InsightKind kind) => guarded(() async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/insights',
      queryParameters: {'kind': kind.name},
      options: Options(extra: _mine),
    );
    return [
      for (final item in response.data!['items'] as List)
        PeriodInsight.fromJson(kind, item as Map<String, dynamic>),
    ];
  });

  /// Has the insight of [range] written.
  Future<Insight> create(InsightRange range) => guarded(() async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/insights',
      data: {
        'kind': range.kind.name,
        'period_start': apiDate(range.start),
        if (range.kind == InsightKind.custom) 'period_end': apiDate(range.end),
      },
      options: Options(extra: _mine, receiveTimeout: _patience),
    );
    return Insight.fromJson(response.data!);
  });
}
