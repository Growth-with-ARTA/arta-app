import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/sync/local_store.dart';
import '../../../core/sync/sync_view_model.dart';
import '../../auth/state/session_view_model.dart';

/// Where a wallet stands against its real balance, worked out by the server.
class Reconciliation {
  Reconciliation.fromJson(Map<String, dynamic> json)
    : recorded = json['recorded_balance'] as int,
      actual = json['actual_balance'] as int,
      difference = json['difference'] as int;

  final int recorded;
  final int actual;
  final int difference;
}

final reconcilerProvider = Provider<Reconciler>(Reconciler.new);

/// Needs a connection, and a server that knows every change of this device:
/// otherwise a forgotten expense would show up as a difference.
class Reconciler {
  const Reconciler(this._ref);

  final Ref _ref;

  Future<Reconciliation> look(String accountId, int actual) async {
    await _sendEverything();
    return _post(accountId, {'actual_balance': actual});
  }

  Future<void> _sendEverything() async {
    await _ref.read(syncProvider.notifier).sync();
    if (_ref.read(syncProvider).error case final error?) throw error;
    final store = await _ref.read(localStoreProvider.future);
    if (await store!.countUnsent() > 0) {
      throw const ApiException(
        'unsent',
        'Masih ada perubahan yang belum sampai ke server. Selesaikan dulu di '
            'Beranda, lalu cocokkan lagi.',
      );
    }
  }

  /// Stores what the user has seen. The same [id] makes trying again safe.
  Future<void> save(String accountId, String id, Reconciliation seen) async {
    await _sendEverything();
    await _post(accountId, {
      'id': id,
      'actual_balance': seen.actual,
      'recorded_balance': seen.recorded,
    });
    await _ref.read(syncProvider.notifier).sync();
  }

  Future<Reconciliation> _post(String accountId, Map<String, Object?> body) =>
      guarded(() async {
        final response = await _ref
            .read(authorizedDioProvider)
            .post<Map<String, dynamic>>(
              '/accounts/$accountId/reconcile',
              data: body,
            );
        return Reconciliation.fromJson(response.data!);
      });
}
