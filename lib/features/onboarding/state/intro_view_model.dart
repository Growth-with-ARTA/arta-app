import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/session/session_view_model.dart';
import '../data/intro_store.dart';

/// Whether the introduction was seen on this device. Null until that is known.
final introSeenProvider = NotifierProvider<IntroSeen, bool?>(IntroSeen.new);

class IntroSeen extends Notifier<bool?> {
  @override
  bool? build() {
    // Who has been signed in here does not need it after signing out.
    ref.listen(sessionProvider.select((s) => s.status), (_, status) {
      if (status == SessionStatus.signedIn && state != true) markSeen();
    });
    unawaited(_load());
    return null;
  }

  Future<void> _load() async {
    final seen = await ref.read(introStoreProvider).isSeen();
    if (ref.mounted) state ??= seen;
  }

  void markSeen() {
    state = true;
    unawaited(ref.read(introStoreProvider).markSeen());
  }
}
