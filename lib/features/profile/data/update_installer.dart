import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final updateInstallerProvider = Provider((_) => const UpdateInstaller());

/// The part of an update that only Android can do. See MainActivity.kt.
class UpdateInstaller {
  const UpdateInstaller();

  static const _channel = MethodChannel('app.arta.finance/update');

  /// Where the APK is kept until the update is installed.
  Future<String> directory() async =>
      (await _channel.invokeMethod<String>('directory'))!;

  /// Opens the installer of Android, which asks the user.
  Future<void> install(String path) =>
      _channel.invokeMethod<void>('install', path);
}
