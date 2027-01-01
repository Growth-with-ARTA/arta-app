import 'package:flutter/material.dart';

import '../../../core/format.dart';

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
      wishes = switch (json['wishes']) {
        final Map<String, dynamic> wishes => (
          longWaitFrom: wishes['long_wait_from'] as int?,
          cancelledTotal: wishes['cancelled_total'] as int,
          percents: {
            for (final item in wishes['waiting'] as List)
              item['wish_id'] as String: item['percent'] as int?,
          },
        ),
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

  /// Null from a server that is older than this app.
  final WishFigures? wishes;

  /// What a dollar, a gram of gold and a bitcoin cost; null while unknown.
  final MarketPrices? market;

  /// Whether anything happened in the period.
  bool get isEmpty =>
      income == 0 &&
      [needs, wants, savings, unallocated].every((p) => p.amount == 0);
}

/// The price from which a wish had better wait longer, what the cancelled ones
/// would have cost, and the price of each waiting one in percent of the average
/// income.
typedef WishFigures = ({
  int? longWaitFrom,
  int cancelledTotal,
  Map<String, int?> percents,
});

typedef MarketPrices = ({DateTime date, int usd, int goldGram, int btc});

/// An amount and its share of the income; without income there is no share.
typedef OverviewPart = ({int amount, int? percent});

OverviewPart overviewPart(Map<String, dynamic> json, String name) {
  final part = json['summary'][name];
  return (amount: part['amount'] as int, percent: part['percent'] as int?);
}

/// How a budget is doing; the names are those of the API.
enum BudgetStatus {
  safe('Aman', Icons.check_circle_rounded),
  near('Hampir habis', Icons.error_outline_rounded),
  over('Melebihi', Icons.error_rounded);

  const BudgetStatus(this.label, this.icon);

  final String label;
  final IconData icon;
}

/// What the server worked out about a budget for the current period.
class BudgetFigures {
  BudgetFigures.fromJson(Map<String, dynamic> json)
    : spent = json['spent'] as int,
      left = json['left'] as int,
      percent = json['percent'] as int,
      status = BudgetStatus.values.byName(json['status'] as String);

  final int spent;

  /// Negative once it is over.
  final int left;
  final int percent;
  final BudgetStatus status;

  /// "Hampir habis, sisa Rp50.000"
  String get about =>
      '${status.label}${left < 0 ? ' ${formatRupiah(-left)}' : ', sisa ${formatRupiah(left)}'}';
}

/// How far a goal is, as the server worked it out.
class GoalFigures {
  GoalFigures.fromJson(Map<String, dynamic> json)
    : saved = json['saved'] as int,
      target = json['target'] as int?,
      percent = json['percent'] as int?,
      periodsLeft = json['periods_left'] as int?,
      perPeriod = json['per_period'] as int?;

  final int saved;

  /// Null while the emergency fund cannot be worked out.
  final int? target;
  final int? percent;

  /// 0 when the deadline has passed; null without one.
  final int? periodsLeft;

  /// An estimate; null when there is nothing left to save or no deadline.
  final int? perPeriod;
}

/// What the needs of a period are taken from. An older server only had the
/// average and the recurring transactions.
enum NeedsSource {
  average('rata-rata kebutuhan'),
  recurring('tagihan berulang'),
  livingCost('biaya hidup dan tagihan berulang');

  const NeedsSource(this.label);

  final String label;
}

NeedsSource needsSourceOf(dynamic json) =>
    switch (json['source'] ?? json['basis']) {
      'living_cost' => NeedsSource.livingCost,
      'recurring' => NeedsSource.recurring,
      _ => NeedsSource.average,
    };

class EmergencyFigures {
  EmergencyFigures.fromJson(Map<String, dynamic> json)
    : multiplier = json['multiplier'] as int,
      isIncome = json['basis'] == 'income',
      average = json['average'] as int?,
      source = needsSourceOf(json),
      periods = json['periods'] as int;

  final int multiplier;

  /// Whether it is a multiple of the income instead of the needs.
  final bool isIncome;
  final int? average;

  /// Where [average] comes from, unless it is about the income.
  final NeedsSource source;

  /// Whether more recorded periods make [average] better.
  bool get isPartial =>
      periods < 3 && (isIncome || source == NeedsSource.average);

  /// What it is a multiple of.
  String get basis => isIncome ? 'rata-rata pendapatan' : source.label;

  /// How many periods [average] is about, at most three.
  final int periods;
}
