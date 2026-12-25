import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/config.dart';

/// Has nothing of the user in it: the version comes from GitHub or Cloudflare,
/// which must never see the session.
final updateDioProvider = Provider<Dio>((ref) {
  final dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 15),
    ),
  );
  ref.onDispose(dio.close);
  return dio;
});

/// A version that is newer than this one.
class AppUpdate {
  const AppUpdate(this.version, {this.download, this.size = 0, this.digest});

  final String version;

  /// The APK; null on the web, where loading the page again is enough.
  final Uri? download;

  /// Of the APK, in bytes.
  final int size;

  /// "sha256:" and the hash of the APK, as GitHub worked it out.
  final String? digest;
}

/// Looks for a newer version, once each time it is opened. Null when this is
/// the newest.
final updateProvider = FutureProvider.autoDispose<AppUpdate?>((ref) async {
  final dio = ref.watch(updateDioProvider);
  Future<Map<String, dynamic>> read(Uri uri) =>
      guarded(() async => (await dio.getUri<Map<String, dynamic>>(uri)).data!);
  final AppUpdate latest;
  if (kIsWeb) {
    // Written by the build. The query keeps every cache out of it.
    final json = await read(
      Uri.base.resolve(
        'version.json?t=${DateTime.now().millisecondsSinceEpoch}',
      ),
    );
    latest = AppUpdate(json['version'] as String);
  } else {
    final json = await read(Uri.parse('$_releases/latest'));
    final apk = (json['assets'] as List).firstWhere(
      (asset) => (asset['name'] as String).endsWith('.apk'),
    );
    latest = AppUpdate(
      (json['tag_name'] as String).replaceFirst('v', ''),
      download: Uri.parse(apk['browser_download_url'] as String),
      size: apk['size'] as int,
      digest: apk['digest'] as String?,
    );
  }
  return isNewer(latest.version, AppConfig.version) ? latest : null;
});

const _releases =
    'https://api.github.com/repos/Growth-with-ARTA/arta-app/releases';

/// Compares by number, so 0.10.0 comes after 0.9.0.
bool isNewer(String version, String than) {
  final a = version.split('.').map(int.parse).toList();
  final b = than.split('.').map(int.parse).toList();
  for (var i = 0; i < 3; i++) {
    if (a[i] != b[i]) return a[i] > b[i];
  }
  return false;
}
