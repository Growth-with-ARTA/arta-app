import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/session/session_view_model.dart';

/// What a simulation assumes; the percentages are per year.
class Scenario {
  const Scenario({
    required this.initial,
    required this.monthly,
    required this.returnPercent,
    required this.years,
    required this.inflationPercent,
  });

  Scenario.fromJson(Map<String, dynamic> json)
    : initial = json['initial'] as int,
      monthly = json['monthly'] as int,
      returnPercent = json['return_percent'] as num,
      years = json['years'] as int,
      inflationPercent = json['inflation_percent'] as num;

  final int initial;
  final int monthly;
  final num returnPercent;
  final int years;
  final num inflationPercent;

  Map<String, Object?> toJson() => {
    'initial': initial,
    'monthly': monthly,
    'return_percent': returnPercent,
    'years': years,
    'inflation_percent': inflationPercent,
  };
}

/// Where a simulation stands after [year] years.
class Growth {
  Growth.fromJson(Map<String, dynamic> json)
    : year = json['year'] as int,
      deposits = json['deposits'] as int,
      gain = json['gain'] as int,
      value = json['value'] as int,
      realValue = json['real_value'] as int;

  final int year;
  final int deposits;
  final int gain;
  final int value;

  /// What [value] buys at the prices of today.
  final int realValue;
}

class CompoundingResult {
  CompoundingResult.fromJson(Map<String, dynamic> json)
    : scenario = Scenario.fromJson(json['scenario'] as Map<String, dynamic>),
      rows = [
        for (final row in json['rows'] as List)
          Growth.fromJson(row as Map<String, dynamic>),
      ];

  final Scenario scenario;

  /// One for every year.
  final List<Growth> rows;
}

/// Starts with what the server suggests. Nothing is stored on either side.
final simulationProvider =
    AsyncNotifierProvider.autoDispose<SimulationViewModel, CompoundingResult>(
      SimulationViewModel.new,
    );

class SimulationViewModel extends AsyncNotifier<CompoundingResult> {
  @override
  Future<CompoundingResult> build() => _ask(const {});

  /// Throws an [ApiException] and keeps the last result when it fails.
  Future<void> simulate(Scenario scenario) async {
    final result = await _ask(scenario.toJson());
    if (ref.mounted) state = AsyncData(result);
  }

  Future<CompoundingResult> _ask(Map<String, Object?> body) =>
      guarded(() async {
        final response = await ref
            .read(authorizedDioProvider)
            .post<Map<String, dynamic>>('/analysis/compounding', data: body);
        return CompoundingResult.fromJson(response.data!);
      });
}
