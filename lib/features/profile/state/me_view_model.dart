import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/row_type.dart';
import '../../../core/submit_state.dart';
import '../../../core/sync/local_store.dart';
import '../../../core/sync/sync_view_model.dart';
import '../data/profile_repository.dart';

/// The signed-in account as the server last described it. Null until it has.
final meProvider = Provider<Me?>((ref) {
  final json = ref.watch(localFactProvider(FactName.me)).value;
  return json == null
      ? null
      : Me.fromJson(jsonDecode(json) as Map<String, dynamic>);
});

final profileFormProvider =
    NotifierProvider.autoDispose<ProfileFormViewModel, SubmitState>(
      ProfileFormViewModel.new,
    );

/// Changes the profile. This needs a connection: the profile has no version, so
/// a change that is sent much later could undo a newer one.
class ProfileFormViewModel extends Notifier<SubmitState> {
  @override
  SubmitState build() => const SubmitState();

  Future<bool> save({
    String? name,
    int? periodStartDay,
    Map<String, Object?> person = const {},
    Map<String, Object?> emergency = const {},
  }) => _send(
    (repository) => repository.update({
      'display_name': ?name?.trim(),
      'period_start_day': ?periodStartDay,
      ...person,
      ...emergency,
    }),
    // The server works out other numbers then.
    resync: periodStartDay != null || emergency.isNotEmpty,
  );

  /// Agrees to the use of AI, or withdraws that. [web] is about searching the
  /// web, and stays as it is when it is left out.
  Future<bool> setAi({required bool enabled, bool? web}) =>
      _send((repository) => repository.setAi(enabled: enabled, web: web));

  Future<bool> _send(
    Future<Map<String, dynamic>> Function(ProfileRepository) request, {
    bool resync = false,
  }) async {
    if (state.busy) return false;
    state = const SubmitState(busy: true);
    // Read now: the form may be closed before the answer is here.
    final opening = ref.read(localStoreProvider.future);
    final sync = ref.read(syncProvider.notifier);
    ApiException? error;
    try {
      final me = await request(ref.read(profileRepositoryProvider));
      final store = await opening;
      await store?.writeFact(FactName.me, jsonEncode(me));
      if (resync) unawaited(sync.sync());
    } on ApiException catch (failure) {
      error = failure;
    }
    if (ref.mounted) state = SubmitState(error: error);
    return error == null;
  }
}
