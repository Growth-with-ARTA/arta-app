import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/db/local_database.dart';
import '../../../core/sync/local_store.dart';
import '../../plan/data/goal.dart';

/// The 7 Tangga, as the server last judged them. Null until it has.
final ladderProvider = Provider<Ladder?>((ref) {
  final json = ref.watch(localFactProvider(FactName.ladder)).value;
  return json == null
      ? null
      : Ladder.fromJson(jsonDecode(json) as Map<String, dynamic>);
});

class Ladder {
  Ladder.fromJson(Map<String, dynamic> json)
    : _current = json['current_step'] as int,
      emergency = EmergencyFigures.fromJson(
        json['emergency'] as Map<String, dynamic>,
      ),
      steps = [
        for (final step in json['steps'] as List)
          LadderStep.fromJson(step as Map<String, dynamic>),
      ];

  final int _current;

  /// All seven, in order.
  final List<LadderStep> steps;

  /// Where the target of the third step comes from.
  final EmergencyFigures emergency;

  /// The first that applies and is not known to be met.
  LadderStep get current => steps[_current - 1];
}

/// The names are those of the source.
enum StepKind {
  liquid('Pegang setidaknya Rp10 juta sebagai aset likuid'),
  debts('Lunasi semua utang kecil, kecuali KPR'),
  emergency('Dana darurat 3 sampai 6 kali'),
  investing('Investasikan minimal 20% pendapatan'),
  education('Siapkan dana pendidikan anak'),
  mortgage('Lunasi KPR secepat mungkin'),
  giving('Kekayaan abadi dan berbagi');

  const StepKind(this.label);

  final String label;

  int get number => index + 1;
}

enum LadderState { met, open, unknown, notApplicable }

class LadderStep {
  LadderStep.fromJson(Map<String, dynamic> json)
    : kind = StepKind.values[(json['number'] as int) - 1],
      state = switch ((json['applicable'], json['met'])) {
        (false, _) => LadderState.notApplicable,
        (_, true) => LadderState.met,
        (_, false) => LadderState.open,
        _ => LadderState.unknown,
      },
      progress = switch (json['progress']) {
        final Map<String, dynamic> p => (
          value: p['value'] as int,
          target: p['target'] as int,
          percent: p['percent'] as int?,
        ),
        _ => null,
      };

  final StepKind kind;
  final LadderState state;

  /// For a debt the value is what is left of it, and there is no percentage.
  final ({int value, int target, int? percent})? progress;
}
