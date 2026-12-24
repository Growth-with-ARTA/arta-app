import 'dart:async';
import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/sync/sync_view_model.dart';
import '../../auth/state/auth_form_view_model.dart';
import '../data/account_repository.dart';

/// Hands a file to the user. False when they decided not to keep it.
typedef SaveFile = Future<bool> Function(String name, Uint8List bytes);

final saveFileProvider = Provider<SaveFile>(
  (_) => (name, bytes) async {
    final place = await FilePicker.saveFile(
      fileName: name,
      bytes: bytes,
      mimeType: 'application/json',
    );
    // A browser just downloads it and does not say where to.
    return kIsWeb || place != null;
  },
);

enum MyData { export, delete }

/// What a user can do with all their data at once: take it along, or have it
/// deleted. Both need a connection.
final myDataProvider = NotifierProvider.autoDispose
    .family<MyDataViewModel, AuthFormState, MyData>(MyDataViewModel.new);

class MyDataViewModel extends Notifier<AuthFormState> {
  MyDataViewModel(this.action);

  final MyData action;

  @override
  AuthFormState build() => const AuthFormState();

  void edited() {
    if (state.error != null) state = const AuthFormState();
  }

  Future<bool> export() => _run(() async {
    final save = ref.read(saveFileProvider);
    final repository = ref.read(accountRepositoryProvider);
    await ref.read(syncProvider.notifier).sendEverything();
    final data = await repository.export();
    final day = DateTime.now().toIso8601String().substring(0, 10);
    return save(
      'arta-$day.json',
      utf8.encode(const JsonEncoder.withIndent('  ').convert(data)),
    );
  });

  /// Empties this device too, but only once the server has deleted everything.
  // shortcut: when that answer gets lost, the copy on this device stays behind
  // the sign-in screen. Wipe it from there if this turns out to happen.
  Future<bool> delete(String password) => _run(() async {
    // Read now: the form may be closed before the answer is here.
    final sync = ref.read(syncProvider.notifier);
    await ref.read(accountRepositoryProvider).delete(password);
    unawaited(sync.signOut());
    return true;
  });

  Future<bool> _run(Future<bool> Function() work) async {
    if (state.busy) return false;
    state = const AuthFormState(busy: true);
    var done = false;
    ApiException? error;
    try {
      done = await work();
    } on ApiException catch (failure) {
      error = failure;
    } catch (_) {
      error = const ApiException('unknown', 'Terjadi kesalahan. Coba lagi.');
    }
    if (ref.mounted) state = AuthFormState(done: done, error: error);
    return done;
  }
}
