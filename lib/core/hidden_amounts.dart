import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'format.dart';

final hiddenAmountsStoreProvider = Provider<HiddenAmountsStore>(
  (_) => const HiddenAmountsStore(),
);

/// Remembers on this device whether amounts are hidden. Not in the local
/// database: that opens later than the first screen, and signing out empties it.
class HiddenAmountsStore {
  const HiddenAmountsStore();

  static const _key = 'amounts_hidden';
  static const _storage = FlutterSecureStorage();

  Future<bool> read() async {
    try {
      return await _storage.read(key: _key) != null;
    } catch (_) {
      return false; // Never in the way of opening ARTA.
    }
  }

  Future<void> write({required bool hidden}) async {
    try {
      await _storage.write(key: _key, value: hidden ? '1' : null);
    } catch (_) {
      // It holds until ARTA is closed then.
    }
  }
}

/// Whether amounts are hidden. Null until that is known. A provider that writes
/// an amount into a text has to watch this.
final hiddenAmountsProvider = NotifierProvider<HiddenAmounts, bool?>(
  HiddenAmounts.new,
);

class HiddenAmounts extends Notifier<bool?> {
  @override
  bool? build() {
    amountsHidden = false;
    ref.onDispose(() => amountsHidden = false);
    unawaited(_load());
    return null;
  }

  Future<void> _load() async {
    final hidden = await ref.read(hiddenAmountsStoreProvider).read();
    if (ref.mounted && state == null) _set(hidden);
  }

  void toggle() {
    _set(!amountsHidden);
    unawaited(
      ref.read(hiddenAmountsStoreProvider).write(hidden: amountsHidden),
    );
  }

  void _set(bool hidden) => state = amountsHidden = hidden;
}
