import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/session/session_view_model.dart';
import '../../../core/sync/sync_view_model.dart';
import '../../accounts/state/accounts_view_model.dart';

/// Whether to welcome the user first: the server has answered, and there is no
/// wallet yet, not even an archived one.
final needsOnboardingProvider = Provider<bool>(
  (ref) =>
      !ref.watch(onboardingPostponedProvider) &&
      ref.watch(syncedAtProvider) != null &&
      (ref.watch(accountsProvider).value?.isEmpty ?? false),
);

/// "Nanti saja" holds until ARTA is opened again.
final onboardingPostponedProvider = NotifierProvider<OnboardingPostponed, bool>(
  OnboardingPostponed.new,
);

class OnboardingPostponed extends Notifier<bool> {
  @override
  bool build() {
    ref.watch(sessionProvider.select((s) => s.userId));
    return false;
  }

  void postpone() => state = true;
}
