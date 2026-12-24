import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/session/auth_repository.dart';
import '../../../core/session/session_view_model.dart';
import '../data/registration_repository.dart';

typedef Registrations = Map<AccountStatus, List<Registration>>;

/// Every account the admin can decide about, by status. Watch it only for the
/// admin.
final registrationsProvider =
    AsyncNotifierProvider.autoDispose<RegistrationsViewModel, Registrations>(
      RegistrationsViewModel.new,
    );

class RegistrationsViewModel extends AsyncNotifier<Registrations> {
  RegistrationRepository get _repository =>
      ref.read(registrationRepositoryProvider);

  @override
  Future<Registrations> build() async {
    ref.watch(sessionProvider.select((s) => s.status));
    final lists = await Future.wait(AccountStatus.values.map(_repository.list));
    return Map.fromIterables(AccountStatus.values, lists);
  }

  Future<void> approve(Registration registration) async =>
      _move(await _repository.approve(registration.id));

  Future<void> reject(Registration registration) async =>
      _move(await _repository.reject(registration.id));

  /// Puts the account where the server says it now belongs.
  void _move(Registration changed) {
    if (!ref.mounted) return;
    final before = state.value ?? const {};
    state = AsyncData({
      for (final status in AccountStatus.values)
        status: [
          if (status == changed.status) changed,
          for (final other in before[status] ?? const <Registration>[])
            if (other.id != changed.id) other,
        ],
    });
  }
}
