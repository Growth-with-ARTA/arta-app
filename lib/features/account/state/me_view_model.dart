import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/db/local_database.dart';
import '../../../core/sync/local_store.dart';
import '../../../core/sync/sync_view_model.dart';
import '../data/account_repository.dart';

/// The signed-in account as the server last described it. Null until it has.
final meProvider = Provider<Me?>((ref) {
  final json = ref.watch(localFactProvider(FactName.me)).value;
  return json == null
      ? null
      : Me.fromJson(jsonDecode(json) as Map<String, dynamic>);
});

class ProfileFormState {
  const ProfileFormState({this.busy = false, this.error});

  final bool busy;
  final ApiException? error;
}

final profileFormProvider =
    NotifierProvider.autoDispose<ProfileFormViewModel, ProfileFormState>(
      ProfileFormViewModel.new,
    );

/// Changes the profile. This needs a connection: the profile has no version, so
/// a change that is sent much later could undo a newer one.
class ProfileFormViewModel extends Notifier<ProfileFormState> {
  @override
  ProfileFormState build() => const ProfileFormState();

  Future<bool> save({
    String? name,
    int? periodStartDay,
    Map<String, Object?> person = const {},
    Map<String, Object?> emergency = const {},
  }) async {
    if (state.busy) return false;
    state = const ProfileFormState(busy: true);
    // Read now: the form may be closed before the answer is here.
    final opening = ref.read(localStoreProvider.future);
    final sync = ref.read(syncProvider.notifier);
    ApiException? error;
    try {
      final me = await ref.read(accountRepositoryProvider).update({
        'display_name': ?name?.trim(),
        'period_start_day': ?periodStartDay,
        ...person,
        ...emergency,
      });
      final store = await opening;
      await store?.writeFact(FactName.me, jsonEncode(me));
      // The server works out other numbers now.
      if (periodStartDay != null || emergency.isNotEmpty) {
        unawaited(sync.sync());
      }
    } on ApiException catch (failure) {
      error = failure;
    }
    if (ref.mounted) state = ProfileFormState(error: error);
    return error == null;
  }
}
