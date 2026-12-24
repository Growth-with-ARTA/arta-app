import 'package:drift/drift.dart';
import 'package:drift/wasm.dart';

/// A browser pane inside another app can refuse the requests of a shared
/// worker. This storage does without one, but two tabs would overwrite each
/// other, so it is only for development.
Future<DatabaseConnection?> openDevStorage(String name) async {
  final probe = await WasmDatabase.probe(
    sqlite3Uri: Uri.parse('sqlite3.wasm'),
    driftWorkerUri: Uri.parse('drift_worker.js'),
    databaseName: name,
  );
  return probe.open(WasmStorageImplementation.unsafeIndexedDb, name);
}
