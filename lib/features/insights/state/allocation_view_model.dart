import 'dart:convert';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/row_type.dart';
import '../../../core/sync/local_store.dart';
import '../../overview/data/overview.dart';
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
      incomeSoFar = json['summary']['income'] as int,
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
  final int incomeSoFar;
  final int needsSoFar;
  final int wantsSoFar;
  final int savingsSoFar;

  /// Null without any income, or while the needs are not known.
  final AllocationPlan? plan;
}

enum IncomeBasis { recorded, average }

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
        arrived: json['income']['salary_arrived'] as bool?,
      ),
      needs = _part(json['needs']),
      needsSource = needsSourceOf(json['needs']),
      needsPeriods = json['needs']['periods'] as int?,
      livingCost = json['needs']['living_cost'] as int?,
      averageNeeds = json['needs']['average'] as int,
      recurringNeeds = json['needs']['recurring'] as int,
      wants = _part(json['wants']),
      wantsBasis = WantsBasis.values.byName(json['wants']['basis'] as String),
      savings = _part(json['savings']),
      needsShort = json['needs_short'] as int,
      installmentsShort = json['installments_short'] as int,
      movable = switch (json['now']) {
        final Map<String, dynamic> now => (
          available: now['available'] as int,
          suggested: now['suggested'] as int,
        ),
        _ => null,
      },
      fromSavings = _lines(json, 'savings'),
      fromWants = _lines(json, 'wants');

  /// Decides the order in which the savings are divided.
  final StepKind step;

  /// Whether the salary of this period arrived; null from an older server.
  final ({
    int amount,
    IncomeBasis basis,
    int recorded,
    int average,
    bool? arrived,
  })
  income;
  final OverviewPart needs;
  final NeedsSource needsSource;

  /// How many fully recorded periods [averageNeeds] is of.
  final int? needsPeriods;
  final int? livingCost;
  final int averageNeeds;
  final int recurringNeeds;
  final OverviewPart wants;
  final WantsBasis wantsBasis;
  final OverviewPart savings;

  /// How much the needs are over the income.
  final int needsShort;

  /// What the savings cannot pay of the installments.
  final int installmentsShort;

  /// What the daily money allows today, and how much of that to put aside. Null
  /// from an older server.
  final ({int available, int suggested})? movable;

  /// The income is a guess until the salary comes.
  bool get waitsForSalary =>
      income.arrived == false && income.basis == IncomeBasis.average;

  /// Nothing is left to put aside in this period.
  bool get isDone =>
      savings.amount > 0 &&
      movable?.suggested == 0 &&
      !fromSavings.any((l) => l.bill && l.left > 0) &&
      (movable!.available > 0 ||
          fromSavings.isNotEmpty && fromSavings.every((l) => l.left == 0));

  /// How many closed periods the averages in this plan are of, or 3 when it
  /// uses none.
  int periodsBehind(Allocation all) => [
    3,
    if (income.basis == IncomeBasis.average) all.periods,
    if (needsSource == NeedsSource.average) needsPeriods ?? all.periods,
  ].reduce(min);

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
              bill: row['bill'] as bool? ?? false,
              paid: row['paid'] as int? ?? 0,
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

  /// A debt that is due in this period, and what was paid of it already. The
  /// amount stays the same.
  bool bill,
  int paid,
});

extension AllocationLeft on AllocationLine {
  int get left => bill ? max(0, amount - paid) : amount;
}
