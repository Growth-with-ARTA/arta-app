import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../features/auth/state/session_view_model.dart';
import '../db/local_database.dart';

/// How a row on this device relates to the server.
enum SyncMark { synced, waiting, conflict, rejected }

/// A row as the screens show it: what the server last sent, with the changes on
/// top that it has not confirmed.
class LocalRow {
  const LocalRow({
    required this.id,
    required this.data,
    required this.server,
    required this.mark,
    this.message,
  });

  final String id;
  final Map<String, dynamic> data;

  /// Null while the server does not know the row.
  final Map<String, dynamic>? server;
  final SyncMark mark;

  /// Why the server refused the change.
  final String? message;

  bool get hasProblem => mark == SyncMark.conflict || mark == SyncMark.rejected;

  /// The row without the changes of this device.
  LocalRow get asOnServer =>
      LocalRow(id: id, data: server!, server: server, mark: SyncMark.synced);
}

/// The rows in the order of the server. Those it does not know yet come last.
List<LocalRow> inOrder(List<LocalRow> rows) {
  int order(LocalRow row) => row.data['sort_order'] as int? ?? 1 << 30;
  final indexed = rows.indexed.toList()
    ..sort((a, b) {
      final byOrder = order(a.$2).compareTo(order(b.$2));
      return byOrder != 0 ? byOrder : a.$1.compareTo(b.$1);
    });
  return [for (final (_, row) in indexed) row];
}

/// Opens the database of an account. Tests put it in memory.
final databaseOpenerProvider = Provider<Future<LocalDatabase> Function(String)>(
  (ref) => LocalDatabase.open,
);

/// The data of the signed-in account on this device; null while signed out.
final localStoreProvider = FutureProvider<LocalStore?>((ref) async {
  final userId = ref.watch(sessionProvider.select((s) => s.userId));
  if (userId == null) return null;
  final database = await ref.watch(databaseOpenerProvider)(userId);
  ref.onDispose(database.close);
  return LocalStore(database, userId);
});

/// All rows of one type.
final localRowsProvider = StreamProvider.family<List<LocalRow>, RowType>((
  ref,
  type,
) async* {
  final store = await ref.watch(localStoreProvider.future);
  if (store != null) yield* store.watch(type);
});

final localFactProvider = StreamProvider.family<String?, FactName>((
  ref,
  fact,
) async* {
  final store = await ref.watch(localStoreProvider.future);
  if (store != null) yield* store.watchFact(fact);
});

/// Reads and writes on this device only. What goes to and comes from the server
/// is up to SyncViewModel.
class LocalStore {
  LocalStore(this._db, this.userId);

  final LocalDatabase _db;
  final String userId;

  /// Signed out: an answer that was still on its way must not come back in.
  bool _wiped = false;

  Stream<List<LocalRow>> watch(RowType type) => _rows(type).watch().map(_merge);

  Future<List<LocalRow>> read(RowType type) async =>
      _merge(await _rows(type).get());

  // shortcut: reads every row again after each change; past some 10,000
  // transactions, filter and page in SQL.
  Selectable<QueryRow> _rows(RowType type) => _db.customSelect(
    'SELECT 0 AS seq, id AS row_id, data AS body, 0 AS creates, '
    'NULL AS problem, NULL AS message FROM server_rows WHERE type = ?1 '
    'UNION ALL SELECT seq, row_id, fields, creates, problem, message '
    'FROM outbox WHERE type = ?1 ORDER BY seq',
    variables: [Variable(type.name)],
    readsFrom: {_db.serverRows, _db.outbox},
  );

  static List<LocalRow> _merge(List<QueryRow> parts) {
    final rows = <String, LocalRow>{};
    for (final part in parts) {
      final id = part.read<String>('row_id');
      final body = jsonDecode(part.read<String>('body')) as Map;
      final before = rows[id];
      if (part.read<int>('seq') == 0) {
        final data = body.cast<String, dynamic>();
        rows[id] = LocalRow(
          id: id,
          data: data,
          server: data,
          mark: SyncMark.synced,
        );
        continue;
      }
      // A change to a row that is not here any more, such as one made in a tab
      // while another one signed out. There is nothing to show it on.
      if (before == null && !part.read<bool>('creates')) continue;
      // A problem stays visible behind later changes to the same row.
      final stuck = before?.hasProblem ?? false;
      rows[id] = LocalRow(
        id: id,
        data: {'id': id, ...?before?.data, ...body},
        server: before?.server,
        mark: stuck
            ? before!.mark
            : switch (part.read<String?>('problem')) {
                null => SyncMark.waiting,
                final name => SyncMark.values.byName(name),
              },
        message: stuck ? before!.message : part.read<String?>('message'),
      );
    }
    return rows.values.toList();
  }

  Stream<String?> watchFact(FactName fact) =>
      _fact(fact).watchSingleOrNull().map((f) => f?.value);

  Future<String?> readFact(FactName fact) async =>
      (await _fact(fact).getSingleOrNull())?.value;

  SimpleSelectStatement<$FactsTable, Fact> _fact(FactName fact) =>
      _db.select(_db.facts)..where((f) => f.name.equals(fact.name));

  Future<void> writeFact(FactName fact, String value) async {
    if (_wiped) return;
    await _db
        .into(_db.facts)
        .insertOnConflictUpdate(
          FactsCompanion.insert(name: fact.name, value: value),
        );
  }

  /// Changes that did not reach the server yet, including refused ones.
  Stream<int> watchUnsent() => _unsent.watchSingle();

  Future<int> countUnsent() => _unsent.getSingle();

  Selectable<int> get _unsent {
    final count = _db.outbox.seq.count();
    return (_db.selectOnly(
      _db.outbox,
    )..addColumns([count])).map((row) => row.read(count)!);
  }

  // What the user does.

  /// Keeps a new row, and returns its id.
  Future<String> add(RowType type, Map<String, Object?> fields) async {
    final id = const Uuid().v4();
    await _db
        .into(_db.outbox)
        .insert(
          OutboxCompanion.insert(
            type: type,
            rowId: id,
            creates: true,
            fields: jsonEncode(fields),
          ),
        );
    return id;
  }

  /// Keeps a change to [row], which is what the user was looking at. Only
  /// [fields] that differ count.
  Future<void> change(
    RowType type,
    LocalRow row,
    Map<String, Object?> fields,
  ) => _db.transaction(() async {
    final changed = {
      for (final MapEntry(:key, :value) in fields.entries)
        if (row.data[key] != value) key: value,
    };
    final entries = await _entriesOf(type, row.id);
    final now = await _serverRow(type, row.id);
    // The version may have moved on only because the user's previous change
    // arrived. Then they still saw what is there now.
    final sameAsSeen =
        now != null &&
        _sameFields(row.data, {
          ...now,
          for (final e in entries) ...jsonDecode(e.fields) as Map,
        });
    final seen = (sameAsSeen ? now : row.server)?['version'] as int?;
    if (entries.any((e) => e.problem != null)) {
      // The refused change was not stored, so it can still be corrected.
      final first = entries.first;
      for (final other in entries.skip(1)) {
        await _delete(other.seq);
      }
      await _updateEntry(
        first.seq,
        OutboxCompanion(
          fields: Value(
            jsonEncode({
              for (final e in entries) ...jsonDecode(e.fields) as Map,
              ...changed,
            }),
          ),
          baseVersion: Value(seen),
          // The server may have the row by now, after a conflict over its id.
          creates: Value(now == null),
          problem: const Value(null),
          message: const Value(null),
        ),
      );
    } else if (changed.isNotEmpty) {
      await _db
          .into(_db.outbox)
          .insert(
            OutboxCompanion.insert(
              type: type,
              rowId: row.id,
              creates: false,
              baseVersion: Value(seen),
              fields: jsonEncode(changed),
            ),
          );
    }
  });

  /// Gives up the changes to a row and shows what the server has.
  Future<void> discard(RowType type, String id) => (_db.delete(
    _db.outbox,
  )..where((e) => e.type.equalsValue(type) & e.rowId.equals(id))).go();

  /// Sends the changes again on top of what the server has now.
  Future<void> insist(RowType type, LocalRow row) =>
      (_db.update(
        _db.outbox,
      )..where((e) => e.type.equalsValue(type) & e.rowId.equals(row.id))).write(
        OutboxCompanion(
          baseVersion: Value(row.server?['version'] as int?),
          creates: Value(row.server == null),
          problem: const Value(null),
          message: const Value(null),
        ),
      );

  Future<void> wipe() {
    _wiped = true;
    return _db.wipe();
  }

  // What the server says.

  /// The oldest change that can be sent. A change waits behind an earlier one
  /// to the same row that the user still has to look at.
  Future<OutboxEntry?> nextToSend() async {
    final entries = await (_db.select(
      _db.outbox,
    )..orderBy([(e) => OrderingTerm.asc(e.seq)])).get();
    final stuck = <(RowType, String)>{};
    // Unknown to the server, so nothing that points at them can go either.
    final missing = <String>{};
    for (final entry in entries) {
      if (entry.problem != null) {
        stuck.add((entry.type, entry.rowId));
        if (entry.creates) missing.add(entry.rowId);
      } else if (stuck.contains((entry.type, entry.rowId))) {
        continue;
      } else if ((jsonDecode(entry.fields) as Map).values.any(
        missing.contains,
      )) {
        // Later changes of this row have to wait along with it.
        stuck.add((entry.type, entry.rowId));
      } else {
        return entry;
      }
    }
    return null;
  }

  /// The server took [entry], and the row is now [data].
  Future<void> confirm(OutboxEntry entry, Map<String, dynamic> data) =>
      _db.transaction(() async {
        if (_wiped) return;
        await _putServerRow(entry.type, data);
        await _delete(entry.seq);
        // Later changes were made on top of this one. Only if nobody else
        // changed the row in between do they fit the new version.
        final version = data['version'] as int;
        if (version != (entry.baseVersion ?? 0) + 1) return;
        for (final later in await _entriesOf(entry.type, entry.rowId)) {
          if (later.baseVersion == entry.baseVersion) {
            await _updateEntry(
              later.seq,
              OutboxCompanion(baseVersion: Value(version)),
            );
          }
        }
      });

  /// The server did not take [entry]. Nothing happens when another tab has
  /// already sent it.
  Future<void> refuse(
    OutboxEntry entry,
    Problem problem,
    String message, [
    Map<String, dynamic>? current,
  ]) => _db.transaction(() async {
    if (_wiped) return;
    if (current != null) await _putServerRow(entry.type, current);
    await _updateEntry(
      entry.seq,
      OutboxCompanion(
        problem: Value(problem),
        message: Value(message),
        // Whoever changes a row expects it to be there, also when another
        // device has deleted it.
        fields: current?['deleted'] == true
            ? Value(
                jsonEncode({
                  'deleted': false,
                  ...jsonDecode(entry.fields) as Map,
                }),
              )
            : const Value.absent(),
      ),
    );
  });

  /// Stores one page of /sync together with its cursor.
  Future<void> applyPage(Map<String, dynamic> page) =>
      _db.transaction(() async {
        if (_wiped) return;
        if (page['reset'] == true) await _startOver();
        for (final type in RowType.values) {
          // Missing from a server that is older than this app.
          for (final row in page[type.list] as List? ?? const []) {
            await _putServerRow(type, row as Map<String, dynamic>);
          }
        }
        await writeFact(FactName.cursor, page['cursor'] as String);
        await writeFact(FactName.me, jsonEncode(page['me']));
      });

  /// The server lost its latest data, so it may not know the rows that wait
  /// here. Each one is offered again as a whole: the server adds it, or answers
  /// with its own version for the user to choose from.
  Future<void> _startOver() async {
    for (final type in RowType.values) {
      for (final row in await read(type)) {
        if (row.mark == SyncMark.synced) continue;
        await discard(type, row.id);
        await _db
            .into(_db.outbox)
            .insert(
              OutboxCompanion.insert(
                type: type,
                rowId: row.id,
                creates: true,
                fields: jsonEncode({
                  for (final MapEntry(:key, :value) in row.data.entries)
                    if (key != 'id' && !_serverOnly.contains(key)) key: value,
                }),
              ),
            );
      }
    }
    await _db.delete(_db.serverRows).go();
  }

  /// What the server works out and the user cannot change.
  static const _serverOnly = {
    'version',
    'sort_order',
    'balance',
    'reconciled_at',
    'recurring_id',
  };

  /// Another tab may have stored a newer version already.
  Future<void> _putServerRow(RowType type, Map<String, dynamic> data) async {
    final id = data['id'] as String;
    final known = await _serverRow(type, id);
    if (known != null && (known['version'] as int) > (data['version'] as int)) {
      return;
    }
    await _db
        .into(_db.serverRows)
        .insertOnConflictUpdate(
          ServerRowsCompanion.insert(
            type: type,
            id: id,
            data: jsonEncode(data),
          ),
        );
  }

  Future<Map<String, dynamic>?> _serverRow(RowType type, String id) async {
    final row =
        await (_db.select(_db.serverRows)
              ..where((r) => r.type.equalsValue(type) & r.id.equals(id)))
            .getSingleOrNull();
    return row == null ? null : jsonDecode(row.data) as Map<String, dynamic>;
  }

  static bool _sameFields(Map<Object?, Object?> a, Map<Object?, Object?> b) =>
      {...a.keys, ...b.keys}.difference(_serverOnly).every((k) => a[k] == b[k]);

  Future<List<OutboxEntry>> _entriesOf(RowType type, String id) =>
      (_db.select(_db.outbox)
            ..where((e) => e.type.equalsValue(type) & e.rowId.equals(id))
            ..orderBy([(e) => OrderingTerm.asc(e.seq)]))
          .get();

  Future<void> _updateEntry(int seq, OutboxCompanion change) =>
      (_db.update(_db.outbox)..where((e) => e.seq.equals(seq))).write(change);

  Future<void> _delete(int seq) =>
      (_db.delete(_db.outbox)..where((e) => e.seq.equals(seq))).go();
}
