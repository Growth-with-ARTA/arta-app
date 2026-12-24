import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/db/local_database.dart';
import '../../../core/sync/local_store.dart';
import '../../home/state/overview_view_model.dart';
import 'ladder_view_model.dart';

/// How the server would divide the income. Null until it has answered.
final allocationProvider = Provider<Allocation?>((ref) {
  final json = ref.watch(localFactProvider(FactName.allocation)).value;
  return json == null
      ? null
      : Allocation.fromJson(jsonDecode(json) as Map<String, dynamic>);
});

class Allocation {
  Allocation.fromJson(Map<String, dynamic> json)
    : start = DateTime.parse(json['period']['start'] as String),
      end = DateTime.parse(json['period']['end'] as String),
      periods = json['periods'] as int,
      needsSoFar = overviewPart(json, 'needs').amount,
      wantsSoFar = overviewPart(json, 'wants').amount,
      savingsSoFar = overviewPart(json, 'savings').amount,
      plan = switch (json['plan']) {
        final Map<String, dynamic> plan => AllocationPlan.fromJson(plan),
        _ => null,
      };

  final DateTime start;
  final DateTime end;

  /// How many closed periods the averages are of, at most 3.
  final int periods;

  /// What was recorded in this period; the plan is for the whole of it.
  final int needsSoFar;
  final int wantsSoFar;
  final int savingsSoFar;

  /// Null before a period ended, or without any income.
  final AllocationPlan? plan;
}

enum IncomeBasis { recorded, average }

enum NeedsBasis { average, recurring }

/// What kept the wants from being more.
enum WantsBasis { share, savings, installments }

class AllocationPlan {
  AllocationPlan.fromJson(Map<String, dynamic> json)
    : step = StepKind.values[(json['current_step'] as int) - 1],
      income = (
        amount: json['income']['amount'] as int,
        basis: IncomeBasis.values.byName(json['income']['basis'] as String),
        recorded: json['income']['recorded'] as int,
        average: json['income']['average'] as int,
      ),
      needs = _part(json['needs']),
      needsBasis = NeedsBasis.values.byName(json['needs']['basis'] as String),
      averageNeeds = json['needs']['average'] as int,
      recurringNeeds = json['needs']['recurring'] as int,
      wants = _part(json['wants']),
      wantsBasis = WantsBasis.values.byName(json['wants']['basis'] as String),
      savings = _part(json['savings']),
      needsShort = json['needs_short'] as int,
      installmentsShort = json['installments_short'] as int,
      fromSavings = _lines(json, 'savings'),
      fromWants = _lines(json, 'wants');

  /// Decides the order in which the savings are divided.
  final StepKind step;
  final ({int amount, IncomeBasis basis, int recorded, int average}) income;
  final OverviewPart needs;
  final NeedsBasis needsBasis;
  final int averageNeeds;
  final int recurringNeeds;
  final OverviewPart wants;
  final WantsBasis wantsBasis;
  final OverviewPart savings;

  /// How much the needs are over the income.
  final int needsShort;

  /// What the savings cannot pay of the installments.
  final int installmentsShort;

  /// Each adds up to its part.
  final List<AllocationLine> fromSavings;
  final List<AllocationLine> fromWants;

  static OverviewPart _part(dynamic json) =>
      (amount: json['amount'] as int, percent: json['percent'] as int?);

  static List<AllocationLine> _lines(Map<String, dynamic> json, String from) =>
      [
        for (final row in json['rows'] as List)
          if (row['from'] == from)
            (
              kind: AllocationKind.values.byName(row['kind'] as String),
              reason: switch (row['reason'] as String) {
                'installment' => AllocationReason.installment,
                'first_step' => AllocationReason.firstStep,
                'smallest_debt' => AllocationReason.smallestDebt,
                'emergency_target' => AllocationReason.emergencyTarget,
                'invest_fifth' => AllocationReason.investFifth,
                'goal_target' => AllocationReason.goalTarget,
                'goal_estimate' => AllocationReason.goalEstimate,
                _ => AllocationReason.remainder,
              },
              accountId: row['account_id'] as String?,
              goalId: row['goal_id'] as String?,
              amount: row['amount'] as int,
              needed: row['needed'] as int,
            ),
      ];
}

enum AllocationKind { debt, buffer, emergency, investment, goal, free }

enum AllocationReason {
  installment,
  firstStep,
  smallestDebt,
  emergencyTarget,
  investFifth,
  goalTarget,
  goalEstimate,
  remainder,
}

typedef AllocationLine = ({
  AllocationKind kind,
  AllocationReason reason,
  String? accountId,
  String? goalId,
  int amount,

  /// What the reason asks for; more than the amount when the money ran out.
  int needed,
});
