import 'package:flutter/material.dart';

import '../../../core/format.dart';
import '../../../core/sync/local_row.dart';

/// The names are those of the API.
enum WishStatus {
  waiting('Menunggu', Icons.hourglass_top_rounded),
  bought('Dibeli', Icons.shopping_bag_rounded),
  saved('Jadi tujuan', Icons.flag_rounded),
  cancelled('Batal beli', Icons.block_rounded);

  const WishStatus(this.label, this.icon);

  final String label;
  final IconData icon;
}

/// Something the user wants to buy, and waits with before deciding.
class Wish {
  Wish(this.row, this.percent)
    : name = row.data['name'] as String,
      price = row.data['price'] as int,
      current = row.data['current'] as String? ?? '',
      repairCost = row.data['repair_cost'] as int? ?? 0,
      reason = row.data['reason'] as String? ?? '',
      waitUntil = DateTime.parse(row.data['wait_until'] as String),
      status = WishStatus.values.byName(
        row.data['status'] as String? ?? 'waiting',
      );

  final LocalRow row;

  /// The price in percent of the average income. Null until the server knows
  /// both.
  final int? percent;
  final String name;
  final int price;

  /// What is used now, or empty.
  final String current;

  /// 0 when it is not known.
  final int repairCost;
  final String reason;
  final DateTime waitUntil;
  final WishStatus status;

  String get id => row.id;
  bool get isWaiting => status == WishStatus.waiting;

  /// Whether it is time to decide.
  bool isDue(DateTime now) => isWaiting && !waitUntil.isAfter(now);

  String about(DateTime now) => switch (status) {
    WishStatus.waiting when isDue(now) => 'Waktunya memutuskan',
    WishStatus.waiting => 'Sampai ${formatDate(waitUntil)}',
    _ => status.label,
  };

  /// What the user filled in, to compare two versions.
  List<(String label, String value)> get facts => [
    ('Yang diinginkan', name),
    ('Harga penuh', formatRupiah(price)),
    if (current.isNotEmpty) ('Yang dipakai sekarang', current),
    if (repairCost > 0) ('Biaya memperbaiki', formatRupiah(repairCost)),
    if (reason.isNotEmpty) ('Alasan', reason),
    ('Menunggu sampai', formatDate(waitUntil)),
    ('Status', status.label),
    if (row.data['deleted'] == true) ('Dihapus', 'Ya'),
  ];
}
