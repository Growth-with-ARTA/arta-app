import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/db/local_database.dart';
import '../../../core/sync/local_store.dart';
import '../../plan/data/budget.dart';
import '../../plan/data/goal.dart';

/// Where the user stands, as the server last worked it out. Null until it has.
final overviewProvider = Provider<Overview?>((ref) {
  final json = ref.watch(localFactProvider(FactName.overview)).value;
  return json == null
      ? null
      : Overview.fromJson(jsonDecode(json) as Map<String, dynamic>);
});

class Overview {
  Overview.fromJson(Map<String, dynamic> json)
    : start = DateTime.parse(json['period']['start'] as String),
      end = DateTime.parse(json['period']['end'] as String),
      totalMoney = json['total_money'] as int,
      totalDebt = json['total_debt'] as int,
      net = json['net'] as int,
      income = json['summary']['income'] as int,
      needs = overviewPart(json, 'needs'),
      wants = overviewPart(json, 'wants'),
      savings = overviewPart(json, 'savings'),
      unallocated = overviewPart(json, 'unallocated'),
      unrecordedOut = json['unrecorded']['out'] as int,
      unrecordedIn = json['unrecorded']['in'] as int,
      toReconcile = [
        for (final item in json['attention'] as List)
          if (item['type'] == 'reconcile') item['account_id'] as String,
      ],
      // A server that is older than this app leaves these out.
      budgets = {
        for (final item in json['budgets'] as List? ?? const [])
          item['budget_id'] as String: BudgetFigures.fromJson(
            item as Map<String, dynamic>,
          ),
      },
      goals = {
        for (final item in json['goals'] as List? ?? const [])
          item['goal_id'] as String: GoalFigures.fromJson(
            item as Map<String, dynamic>,
          ),
      },
      emergency = switch (json['emergency']) {
        final Map<String, dynamic> fund => EmergencyFigures.fromJson(fund),
        _ => null,
      },
      market = switch (json['market']) {
        final Map<String, dynamic> prices => (
          date: DateTime.parse(prices['date'] as String),
          usd: prices['usd'] as int,
          goldGram: prices['gold_gram'] as int,
          btc: prices['btc'] as int,
        ),
        _ => null,
      };

  /// The period this is about: an earlier one after a while without connection.
  final DateTime start;
  final DateTime end;
  final int totalMoney;

  /// What is owed, so never negative.
  final int totalDebt;
  final int net;
  final int income;
  final OverviewPart needs;
  final OverviewPart wants;
  final OverviewPart savings;
  final OverviewPart unallocated;

  /// What reconciling found that nobody wrote down.
  final int unrecordedOut;
  final int unrecordedIn;

  /// The wallets that were not compared with their real balance this period.
  final List<String> toReconcile;

  final Map<String, BudgetFigures> budgets;

  /// In the order to show them.
  final Map<String, GoalFigures> goals;

  /// Where the target of the emergency fund comes from; null without that goal.
  final EmergencyFigures? emergency;

  /// What a dollar, a gram of gold and a bitcoin cost; null while unknown.
  final MarketPrices? market;

  /// Whether anything happened in the period.
  bool get isEmpty =>
      income == 0 &&
      [needs, wants, savings, unallocated].every((p) => p.amount == 0);
}

typedef MarketPrices = ({DateTime date, int usd, int goldGram, int btc});

/// An amount and its share of the income; without income there is no share.
typedef OverviewPart = ({int amount, int? percent});

OverviewPart overviewPart(Map<String, dynamic> json, String name) {
  final part = json['summary'][name];
  return (amount: part['amount'] as int, percent: part['percent'] as int?);
}
