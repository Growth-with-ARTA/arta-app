import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

final tokenStoreProvider = Provider<TokenStore>((ref) => SecureTokenStore());

/// Keeps the refresh token between runs. Browser tabs share it, so read it
/// again before every use.
abstract interface class TokenStore {
  Future<String?> read();

  /// Whose token it is, so that ARTA opens the right data without a connection.
  /// Null for a token that was stored before version 0.2.
  Future<String?> readUserId();
  Future<void> write(String token, {required String userId});
  Future<void> clear();
}

class SecureTokenStore implements TokenStore {
  static const _key = 'refresh_token';
  static const _userKey = 'user_id';
  final _storage = const FlutterSecureStorage();

  @override
  Future<String?> read() => _read(_key);

  @override
  Future<String?> readUserId() => _read(_userKey);

  Future<String?> _read(String key) async {
    try {
      return await _storage.read(key: key);
    } catch (_) {
      // The device key is gone (restored phone, cleared browser data), so the
      // value can never be read again.
      await clear();
      return null;
    }
  }

  @override
  Future<void> write(String token, {required String userId}) async {
    await _storage.write(key: _userKey, value: userId);
    await _storage.write(key: _key, value: token);
  }

  @override
  Future<void> clear() async {
    await _storage.delete(key: _key);
    await _storage.delete(key: _userKey);
  }
}
