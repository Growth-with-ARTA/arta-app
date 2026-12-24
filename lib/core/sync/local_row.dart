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
