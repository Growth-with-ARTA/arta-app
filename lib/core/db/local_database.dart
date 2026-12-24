import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import '../config.dart';
import 'dev_storage.dart' if (dart.library.js_interop) 'dev_storage_web.dart';

part 'local_database.g.dart';

/// What is kept on the device; the names are those of the API.
enum RowType {
  account('accounts'),
  category('categories'),
  recurring('recurring'),
  // After what it points at: LocalStore offers rows again in this order.
  transaction('transactions'),
  budget('budgets'),
  goal('goals'),
  goalEntry('goal-entries');

  const RowType(this.path);

  /// The endpoint.
  final String path;

  /// The list in the answer of /sync.
  String get list => path.replaceAll('-', '_');
}

/// Why the server did not take a change. Both wait for the user.
enum Problem {
  /// Someone changed the row in the meantime (409).
  conflict,

  /// The content was refused (422 and the like).
  rejected,
}

/// The rows exactly as the server last sent them, as JSON: a field that a later
/// API version adds needs no migration here. Local changes never touch them.
class ServerRows extends Table {
  TextColumn get type => textEnum<RowType>()();
  TextColumn get id => text()();
  TextColumn get data => text()();

  @override
  Set<Column> get primaryKey => {type, id};
}

/// Changes that the server has not confirmed, oldest first.
@DataClassName('OutboxEntry')
class Outbox extends Table {
  IntColumn get seq => integer().autoIncrement()();
  TextColumn get type => textEnum<RowType>()();
  TextColumn get rowId => text()();

  /// The version the user was looking at. Null while the row itself is new.
  IntColumn get baseVersion => integer().nullable()();
  BoolColumn get creates => boolean()();

  /// The changed fields as JSON.
  TextColumn get fields => text()();
  TextColumn get problem => textEnum<Problem>().nullable()();
  TextColumn get message => text().nullable()();
}

/// The sync cursor, the profile, when the server last answered, the numbers of
/// the home screen, and what the user chose for this device: [FactName].
class Facts extends Table {
  TextColumn get name => text()();
  TextColumn get value => text()();

  @override
  Set<Column> get primaryKey => {name};
}

enum FactName {
  cursor,
  me,
  syncedAt,
  overview,
  health,
  benchmark,
  ladder,
  allocation,
  sidebar,
  reminders,
}

/// Everything ARTA keeps on this device for one account (docs/adr/0005).
@DriftDatabase(tables: [ServerRows, Outbox, Facts])
class LocalDatabase extends _$LocalDatabase {
  LocalDatabase(super.executor);

  /// The database of one account, which exists after this.
  static Future<LocalDatabase> open(String userId) async {
    final name = 'arta_$userId';
    final database = LocalDatabase(
      driftDatabase(
        name: name,
        web: DriftWebOptions(
          sqlite3Wasm: Uri.parse('sqlite3.wasm'),
          driftWorker: Uri.parse('drift_worker.js'),
          onResult: (_) {},
        ),
      ),
    );
    try {
      await database.customSelect('SELECT 1').get();
      return database;
    } catch (_) {
      // Never in production: changes would end up in two places.
      if (AppConfig.env != 'development') rethrow;
      final connection = await openDevStorage(name);
      if (connection == null) rethrow;
      return LocalDatabase(connection);
    }
  }

  @override
  int get schemaVersion => 3;

  /// An older ARTA skipped the types of row it did not know, and moved its
  /// cursor past them. So each new [RowType] needs a new version here, which
  /// fetches everything once more.
  @override
  MigrationStrategy get migration => MigrationStrategy(
    onUpgrade: (_, _, _) =>
        (delete(facts)..where((f) => f.name.equals(FactName.cursor.name))).go(),
  );

  /// Leaves an empty file: deleting it would break other tabs that use it.
  Future<void> wipe() async {
    await transaction(() async {
      for (final table in allTables) {
        await delete(table).go();
      }
    });
    await customStatement('VACUUM');
  }
}
