import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/format.dart';
import '../../../core/row_type.dart';
import '../../../core/session/session_view_model.dart';
import '../../../core/sync/local_row.dart';
import '../../../core/sync/local_store.dart';
import '../../../core/sync/sync_view_model.dart';
import '../../transactions/data/recurring.dart';

/// The next one due comes first. A deleted one is left out, unless the user
/// still has to decide about it.
final recurringProvider = Provider<AsyncValue<List<Recurring>>>(
  (ref) => ref
      .watch(localRowsProvider(RowType.recurring))
      .whenData(
        (rows) =>
            [
              for (final row in rows)
                if (row.data['deleted'] != true || row.hasProblem)
                  Recurring(row),
            ]..sort((a, b) {
              final byDate = a.nextDue.compareTo(b.nextDue);
              return byDate != 0 ? byDate : a.id.compareTo(b.id);
            }),
      ),
);

typedef DueDay = ({String recurringId, DateTime day});

/// When the rules come round in the month that starts on the given day. The
/// server works out the dates. Fetched anew when a rule changes.
final dueDaysProvider = FutureProvider.autoDispose
    .family<List<DueDay>, DateTime>((ref, month) {
      ref.watch(
        recurringProvider.select(
          (rules) => [
            for (final r in rules.value ?? const <Recurring>[])
              '${r.id} ${r.unit} ${r.every} ${r.nextDue} ${r.row.mark}',
          ].join('\n'),
        ),
      );
      final dio = ref.watch(authorizedDioProvider);
      return guarded(() async {
        final response = await dio.get<Map<String, dynamic>>(
          '/recurring/calendar',
          queryParameters: {
            'from': apiDate(month),
            'to': apiDate(DateTime(month.year, month.month + 1, 0)),
          },
        );
        return [
          for (final item in response.data!['items'] as List)
            (
              recurringId: item['recurring_id'] as String,
              day: DateTime.parse(item['date'] as String),
            ),
        ];
      });
    });

final occurrencesProvider = Provider<Occurrences>(Occurrences.new);

/// Settles what is due. This needs a connection: the server works out the next
/// date, and makes sure that two devices do not record the same one.
class Occurrences {
  const Occurrences(this._ref);

  final Ref _ref;

  /// Records it. The same [id] makes trying again safe. Returns the next date.
  Future<DateTime> confirm(Recurring seen, String id, int amount) async {
    final answer = await _post(seen, 'confirm', {'id': id, 'amount': amount});
    return DateTime.parse(answer['recurring']['next_due'] as String);
  }

  /// Moves on without recording. Returns the next date.
  Future<DateTime> skip(Recurring seen) async =>
      DateTime.parse((await _post(seen, 'skip'))['next_due'] as String);

  Future<Map<String, dynamic>> _post(
    Recurring seen,
    String action, [
    Map<String, Object?> body = const {},
  ]) async {
    final sync = _ref.read(syncProvider.notifier);
    await sync.sync();
    if (_ref.read(syncProvider).error case final error?) throw error;
    // Only this one has to be there: a change that waits elsewhere is no
    // reason to hold it back.
    final store = await _ref.read(localStoreProvider.future);
    final rows = await store?.read(RowType.recurring) ?? const [];
    if (rows.any((r) => r.id == seen.id && r.mark != SyncMark.synced)) {
      throw const ApiException(
        'unsent',
        'Ada perubahan di sini yang belum diterima server. Selesaikan dulu di '
            'Rencana.',
      );
    }
    try {
      return await guarded(() async {
        final response = await _ref
            .read(authorizedDioProvider)
            .post<Map<String, dynamic>>(
              '/recurring/${seen.id}/$action',
              data: {...body, 'due': apiDate(seen.nextDue)},
            );
        return response.data!;
      });
    } finally {
      // Also after a refusal, which means that something changed elsewhere.
      await sync.sync();
    }
  }
}
