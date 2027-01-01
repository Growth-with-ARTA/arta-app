import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/row_type.dart';
import '../../../core/sync/local_store.dart';
import '../../overview/data/overview.dart';

/// The four indicators, as the server last worked them out. Null until it has.
final healthProvider = Provider<Health?>((ref) {
  final json = ref.watch(localFactProvider(FactName.health)).value;
  return json == null
      ? null
      : Health.fromJson(jsonDecode(json) as Map<String, dynamic>);
});

/// What cannot be worked out yet is null.
class Health {
  Health.fromJson(Map<String, dynamic> json)
    : start = DateTime.parse(json['period']['start'] as String),
      end = DateTime.parse(json['period']['end'] as String),
      income = json['surplus']['income'] as int,
      spent = json['surplus']['spent'] as int,
      surplus = json['surplus']['amount'] as int,
      surplusPercent = json['surplus']['percent'] as int?,
      saved = json['emergency']['saved'] as int,
      averageNeeds = json['emergency']['average'] as int?,
      months = (json['emergency']['months'] as num?)?.toDouble(),
      periods = json['emergency']['periods'] as int,
      needsSource = needsSourceOf(json['emergency']),
      obligations = json['obligations']['per_period'] as int,
      incomePeriods =
          (json['obligations']['periods'] ?? json['emergency']['periods'])
              as int,
      averageIncome = json['obligations']['average'] as int?,
      incomeRecorded = json['obligations']['basis'] == 'recorded',
      obligationsPercent = json['obligations']['percent'] as int?,
      adjusted = json['completeness']['adjusted'] as int,
      toReconcile = json['completeness']['to_reconcile'] as int,
      completeness = json['completeness']['percent'] as int?;

  /// The period of the surplus and the completeness.
  final DateTime start;
  final DateTime end;

  final int income;
  final int spent;
  final int surplus;
  final int? surplusPercent;

  final int saved;
  final int? averageNeeds;
  final double? months;

  /// How many closed periods [averageNeeds] is of, at most 3.
  final int periods;

  /// Where [averageNeeds] comes from.
  final NeedsSource needsSource;

  final int obligations;

  /// Or what came in, when the salary of this period did: [incomeRecorded].
  final int? averageIncome;
  final bool incomeRecorded;

  /// How many closed periods the income is of, when it is an average.
  final int incomePeriods;
  final int? obligationsPercent;

  final int adjusted;
  final int toReconcile;
  final int? completeness;
}
