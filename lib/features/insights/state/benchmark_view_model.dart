import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/db/local_database.dart';
import '../../../core/sync/local_store.dart';
import '../../categories/data/category.dart';
import '../../home/state/overview_view_model.dart';

/// 50/30/20, as the server last worked it out. Null until it has.
final benchmarkProvider = Provider<Benchmark?>((ref) {
  final json = ref.watch(localFactProvider(FactName.benchmark)).value;
  return json == null
      ? null
      : Benchmark.fromJson(jsonDecode(json) as Map<String, dynamic>);
});

class Benchmark {
  Benchmark.fromJson(Map<String, dynamic> json)
    : now = Division.fromJson(json),
      needs = _target(json, 'needs'),
      wants = _target(json, 'wants'),
      savings = _target(json, 'savings'),
      previous = switch (json['previous']) {
        final Map<String, dynamic> past => Division.fromJson(past),
        _ => null,
      },
      pieces = [
        for (final piece in json['breakdown'] as List)
          (
            kind: PieceKind.values.byName(piece['kind'] as String),
            categoryId: piece['category_id'] as String?,
            bucket: Bucket.values.byName(piece['bucket'] as String),
            amount: piece['amount'] as int,
            percent: piece['percent'] as int?,
            previous: piece['previous'] as int?,
          ),
      ];

  final Division now;

  /// What the income would be when divided 50/30/20.
  final Target needs;
  final Target wants;
  final Target savings;

  /// Null when nothing was recorded in the period before.
  final Division? previous;

  /// What the needs and the wants consist of, the largest first.
  final List<Piece> pieces;

  static Target _target(Map<String, dynamic> json, String name) {
    final part = json['benchmark'][name];
    return (amount: part['amount'] as int, percent: part['percent'] as int);
  }
}

/// Where the income of one period went.
class Division {
  Division.fromJson(Map<String, dynamic> json)
    : start = DateTime.parse(json['period']['start'] as String),
      end = DateTime.parse(json['period']['end'] as String),
      income = json['summary']['income'] as int,
      needs = overviewPart(json, 'needs'),
      wants = overviewPart(json, 'wants'),
      savings = overviewPart(json, 'savings'),
      unallocated = overviewPart(json, 'unallocated');

  final DateTime start;
  final DateTime end;
  final int income;
  final OverviewPart needs;
  final OverviewPart wants;
  final OverviewPart savings;
  final OverviewPart unallocated;

  bool get isEmpty =>
      income == 0 &&
      [needs, wants, savings, unallocated].every((p) => p.amount == 0);
}

typedef Target = ({int amount, int percent});

enum PieceKind { category, fee, debt }

typedef Piece = ({
  PieceKind kind,
  String? categoryId,
  Bucket bucket,
  int amount,
  int? percent,
  int? previous,
});
