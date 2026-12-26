import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

final introStoreProvider = Provider<IntroStore>((_) => const IntroStore());

/// Whether this device has shown the introduction. Not in the local database:
/// that belongs to an account, and there is none yet.
class IntroStore {
  const IntroStore();

  static const _key = 'intro_seen';
  static const _storage = FlutterSecureStorage();

  Future<bool> isSeen() async {
    try {
      return await _storage.read(key: _key) != null;
    } catch (_) {
      return true; // Never in the way of signing in.
    }
  }

  Future<void> markSeen() async {
    try {
      await _storage.write(key: _key, value: '1');
    } catch (_) {
      // It is shown once more then.
    }
  }
}
