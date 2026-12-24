import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/db/local_database.dart';
import '../../../core/sync/local_store.dart';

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
      needs = _part(json, 'needs'),
      wants = _part(json, 'wants'),
      savings = _part(json, 'savings'),
      unallocated = _part(json, 'unallocated'),
      unrecordedOut = json['unrecorded']['out'] as int,
      unrecordedIn = json['unrecorded']['in'] as int,
      toReconcile = [
        for (final item in json['attention'] as List)
          if (item['type'] == 'reconcile') item['account_id'] as String,
      ];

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

  /// Whether anything happened in the period.
  bool get isEmpty =>
      income == 0 &&
      [needs, wants, savings, unallocated].every((p) => p.amount == 0);

  static OverviewPart _part(Map<String, dynamic> json, String name) {
    final part = json['summary'][name];
    return (amount: part['amount'] as int, percent: part['percent'] as int?);
  }
}

/// An amount and its share of the income; without income there is no share.
typedef OverviewPart = ({int amount, int? percent});
