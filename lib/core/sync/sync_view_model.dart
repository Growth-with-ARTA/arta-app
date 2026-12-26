import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api/api_exception.dart';
import '../api/auth_interceptor.dart';
import '../row_type.dart';
import '../session/session_view_model.dart';
import 'local_store.dart';

class SyncState {
  const SyncState({this.busy = false, this.error});

  final bool busy;

  /// Why the last attempt did not finish. Being offline is the usual reason.
  final ApiException? error;
}

final syncProvider = NotifierProvider<SyncViewModel, SyncState>(
  SyncViewModel.new,
);

/// Changes that did not reach the server yet, including refused ones.
final unsentProvider = StreamProvider<int>((ref) async* {
  final store = await ref.watch(localStoreProvider.future);
  if (store != null) yield* store.watchUnsent();
});

/// The rows that wait for a decision of the user.
final problemsProvider = Provider<List<(RowType, String)>>(
  (ref) => [
    for (final type in RowType.values)
      for (final row in ref.watch(localRowsProvider(type)).value ?? const [])
        if (row.hasProblem) (type, row.id),
  ],
);

/// Whether the lists have something true to show: rows, or the certainty that
/// there are none.
enum ListPhase { loading, failed, ready }

final listPhaseProvider = Provider.family<ListPhase, RowType>((ref, type) {
  final rows = ref.watch(localRowsProvider(type));
  if (rows.hasError && !rows.isLoading) return ListPhase.failed;
  if (rows.value?.isNotEmpty ?? false) return ListPhase.ready;
  if (rows.hasValue && ref.watch(syncedAtProvider) != null) {
    return ListPhase.ready;
  }
  return ref.watch(syncProvider.select((s) => s.error != null && !s.busy))
      ? ListPhase.failed
      : ListPhase.loading;
});

/// When the server last answered with everything it had.
final syncedAtProvider = Provider<DateTime?>((ref) {
  final value = ref.watch(localFactProvider(FactName.syncedAt)).value;
  return value == null ? null : DateTime.parse(value).toLocal();
});

/// Sends the changes of this device in order, then fetches those of others
/// (docs/adr/0005, and ADR 0009 of the API).
class SyncViewModel extends Notifier<SyncState> {
  static const _retry = Duration(seconds: 30);

  Future<void>? _running;
  bool _again = false;

  /// Goes up with the account, so a run for the previous one ends quietly.
  int _generation = 0;

  @override
  SyncState build() {
    final (status, _) = ref.watch(
      sessionProvider.select((s) => (s.status, s.userId)),
    );
    _generation++;
    if (status != SessionStatus.signedIn) return const SyncState();
    // Without a plugin nothing tells that the connection is back.
    final timer = Timer.periodic(_retry, (_) {
      if (state.error != null || (ref.read(unsentProvider).value ?? 0) > 0) {
        unawaited(sync());
      }
    });
    ref.onDispose(timer.cancel);
    unawaited(Future.microtask(sync));
    return const SyncState(busy: true);
  }

  /// Runs now, or once more right after the run that is on its way.
  Future<void> sync() {
    _again = true;
    if (ref.read(localStoreProvider).hasError) {
      ref.invalidate(localStoreProvider);
    }
    return _running ??= _run();
  }

  /// For what only makes sense when the server knows every change of this
  /// device. Throws when it does not.
  Future<void> sendEverything() async {
    await sync();
    if (state.error case final error?) throw error;
    final store = await ref.read(localStoreProvider.future);
    if (store == null || await store.countUnsent() > 0) {
      throw const ApiException(
        'unsent',
        'Masih ada perubahan yang belum sampai ke server. Selesaikan dulu di '
            'Beranda, lalu coba lagi.',
      );
    }
  }

  Future<void> _run() async {
    // At least one step later, so that _running is set before it is cleared.
    await null;
    while (_again && ref.mounted) {
      _again = false;
      final generation = _generation;
      ApiException? error;
      try {
        await ref.read(sessionProvider.notifier).followOtherTabs();
        final session = ref.read(sessionProvider);
        if (session.status != SessionStatus.signedIn) continue;
        if (session.userId == null) {
          // Signed in with version 0.1, which did not store whose session it
          // is. The answer starts a new run for that account.
          await ref.read(sessionProvider.notifier).refresh();
          continue;
        }
        final store = await ref.read(localStoreProvider.future);
        if (store == null || generation != _generation) continue;
        state = SyncState(busy: true, error: state.error);
        await _push(store);
        await _pull(store);
      } on ApiException catch (failure) {
        error = failure;
      } catch (_) {
        error = const ApiException(
          'storage',
          'Penyimpanan di perangkat ini tidak bisa dibuka.',
        );
      }
      if (ref.mounted && generation == _generation) {
        state = SyncState(error: error);
      }
    }
    // In one step with the last look at _again, so no call gets lost.
    _running = null;
  }

  Future<void> _push(LocalStore store) async {
    while (true) {
      final entry = await store.nextToSend();
      if (entry == null) return;
      final fields = jsonDecode(entry.fields) as Map<String, dynamic>;
      try {
        final row = await _request(
          store,
          entry.creates ? 'POST' : 'PATCH',
          entry.creates
              ? '/${entry.type.path}'
              : '/${entry.type.path}/${entry.rowId}',
          entry.creates
              ? {...fields, 'id': entry.rowId}
              : {...fields, 'version': entry.baseVersion},
        );
        await store.confirm(entry, row);
      } on ApiException catch (error) {
        final status = error.status ?? 0;
        // No answer, or one that says nothing about this change: later again.
        if (status < 400 ||
            status >= 500 ||
            status == 401 ||
            status == 429 ||
            error.code == 'refresh_conflict') {
          rethrow;
        }
        await store.refuse(
          entry,
          error.code == 'conflict' ? Problem.conflict : Problem.rejected,
          error.fields.isEmpty ? error.message : error.fields.values.join(' '),
          error.current,
        );
      }
    }
  }

  Future<void> _pull(LocalStore store) async {
    Map<String, dynamic> page;
    do {
      final cursor = await store.readFact(FactName.cursor) ?? '0';
      page = await _request(store, 'GET', '/sync?cursor=$cursor');
      await store.applyPage(page);
    } while (page['has_more'] as bool);
    await store.writeFact(
      FactName.syncedAt,
      DateTime.now().toUtc().toIso8601String(),
    );
    final overview = await _request(store, 'GET', '/overview');
    await store.writeFact(FactName.overview, jsonEncode(overview));
    for (final fact in const [
      FactName.health,
      FactName.benchmark,
      FactName.ladder,
      FactName.allocation,
      FactName.spending,
    ]) {
      try {
        final answer = await _request(store, 'GET', '/analysis/${fact.name}');
        await store.writeFact(fact, jsonEncode(answer));
      } on ApiException catch (error) {
        // A server that is older than this app does not have it.
        if (error.status != 404) rethrow;
      }
    }
  }

  Future<Map<String, dynamic>> _request(
    LocalStore store,
    String method,
    String path, [
    Object? body,
  ]) => guarded(() async {
    final response = await ref
        .read(authorizedDioProvider)
        .request<Map<String, dynamic>>(
          path,
          data: body,
          options: Options(
            method: method,
            extra: {AuthInterceptor.onlyFor: store.userId},
          ),
        );
    // Another tab may have signed out meanwhile and emptied this device. Then
    // the answer must not be stored any more.
    await ref.read(sessionProvider.notifier).followOtherTabs();
    if (ref.read(sessionProvider).userId != store.userId) {
      throw const ApiException('account_changed', 'Akunnya sudah berganti.');
    }
    return response.data!;
  });

  /// Signs out and leaves nothing of this account on the device. Changes that
  /// were not sent are gone too, so ask first.
  Future<void> signOut() async {
    _generation++;
    try {
      await (await ref.read(localStoreProvider.future))?.wipe();
    } catch (_) {
      // A storage that does not open cannot be emptied, and must not keep
      // anyone from signing out.
    }
    await ref.read(sessionProvider.notifier).logout();
  }
}
