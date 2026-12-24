import 'package:flutter/material.dart';

import '../../../core/format.dart';
import '../../../core/sync/local_store.dart';

/// The names of these three are those of the API.
enum GoalKind {
  general('Umum', Icons.flag_rounded),
  education('Pendidikan anak', Icons.school_rounded),

  /// Worked out from its wallets, and there is only one.
  emergency('Dana darurat', Icons.health_and_safety_rounded);

  const GoalKind(this.label, this.icon);

  final String label;
  final IconData icon;
}

enum GoalStatus {
  active('Aktif', Icons.play_arrow_rounded),
  achieved('Tercapai', Icons.check_circle_rounded),
  paused('Ditunda', Icons.pause_circle_rounded),
  archived('Diarsipkan', Icons.inventory_2_rounded);

  const GoalStatus(this.label, this.icon);

  final String label;
  final IconData icon;
}

/// The index + 1 is the number of the API.
enum GoalPriority {
  safety('Keamanan', 'Melindungi Anda, misalnya cadangan.'),
  important('Penting', 'Misalnya kursus, alat kerja, atau pendidikan.'),
  wish('Keinginan', 'Misalnya gadget, hobi, atau liburan.');

  const GoalPriority(this.label, this.explanation);

  final String label;
  final String explanation;

  int get api => index + 1;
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

class EmergencyFigures {
  EmergencyFigures.fromJson(Map<String, dynamic> json)
    : multiplier = json['multiplier'] as int,
      isIncome = json['basis'] == 'income',
      average = json['average'] as int?,
      periods = json['periods'] as int;

  final int multiplier;

  /// Whether it is a multiple of the income instead of the needs.
  final bool isIncome;
  final int? average;

  /// How many periods [average] is about, at most three.
  final int periods;
}

class Goal {
  Goal(this.row, this.entries, this.figures)
    : name = row.data['name'] as String,
      kind = GoalKind.values.byName(row.data['kind'] as String? ?? 'general'),
      targetAmount = row.data['target_amount'] as int?,
      deadline = DateTime.tryParse(row.data['deadline'] as String? ?? ''),
      _priority = row.data['priority'] as int?,
      status = GoalStatus.values.byName(
        row.data['status'] as String? ?? 'active',
      );

  final LocalRow row;

  /// Newest first.
  final List<GoalEntry> entries;

  /// Null until the server knows the goal, and for one in the archive.
  final GoalFigures? figures;
  final String name;
  final GoalKind kind;

  /// Null for the emergency fund, whose target the server works out.
  final int? targetAmount;
  final DateTime? deadline;
  final int? _priority;
  final GoalStatus status;

  String get id => row.id;
  bool get isEmergency => kind == GoalKind.emergency;

  GoalPriority get priority =>
      GoalPriority.values[(_priority ?? (isEmergency ? 1 : 2)) - 1];

  /// The row for a list: an entry that waits or was refused shows here too.
  LocalRow get shown => row.mark != SyncMark.synced
      ? row
      : entries
                .map((e) => e.row)
                .where((r) => r.mark != SyncMark.synced)
                .fold<LocalRow?>(
                  null,
                  (found, r) => found == null || r.hasProblem ? r : found,
                ) ??
            row;

  /// What the user filled in, to compare two versions.
  List<(String label, String value)> get facts => [
    ('Nama', name),
    if (targetAmount case final target?) ('Target', formatRupiah(target)),
    ('Tenggat', deadline == null ? 'Tanpa tenggat' : formatDate(deadline!)),
    ('Prioritas', priority.label),
    ('Status', status.label),
  ];
}

/// Money put aside for a goal, or taken out of it.
class GoalEntry {
  GoalEntry(this.row)
    : goalId = row.data['goal_id'] as String,
      amount = row.data['amount'] as int,
      transactionId = row.data['transaction_id'] as String?,
      day = DateTime.parse(row.data['occurred_on'] as String);

  final LocalRow row;
  final String goalId;

  /// Negative when it was taken out.
  final int amount;

  /// Null when no money moved.
  final String? transactionId;
  final DateTime day;

  String get id => row.id;

  String get signedAmount => '${amount < 0 ? '' : '+'}${formatRupiah(amount)}';

  String get about => switch ((transactionId, amount < 0)) {
    (null, false) => 'Disisihkan',
    (null, true) => 'Diambil',
    (_, false) => 'Dipindahkan',
    (_, true) => 'Dipakai',
  };

  List<(String label, String value)> get facts => [
    ('Nominal', signedAmount),
    ('Tanggal', formatDate(day)),
    if (row.data['deleted'] == true) ('Dihapus', 'Ya'),
  ];
}
