import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/update_installer.dart';
import 'update_view_model.dart';

enum DownloadStage { none, running, paused, checking, ready }

class UpdateDownload {
  const UpdateDownload(
    this.stage, {
    this.version,
    this.received = 0,
    this.size = 0,
    this.error,
  });

  final DownloadStage stage;

  /// Of the APK that is ready.
  final String? version;

  /// In bytes.
  final int received;
  final int size;
  final String? error;

  int get percent => size == 0 ? 0 : received * 100 ~/ size;
}

/// Goes on when the sheet is closed. What was fetched stays on the device, so
/// it can also go on after ARTA was closed.
final updateDownloadProvider =
    NotifierProvider<UpdateDownloader, UpdateDownload>(UpdateDownloader.new);

class UpdateDownloader extends Notifier<UpdateDownload> {
  CancelToken? _cancel;

  @override
  UpdateDownload build() {
    ref.onDispose(() => _cancel?.cancel());
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      Future.microtask(find);
    }
    return const UpdateDownload(DownloadStage.none);
  }

  Future<Directory> _folder() async =>
      Directory(await ref.read(updateInstallerProvider).directory());

  /// Only a file that was checked has this name, so it can be installed at any
  /// time, also without a connection.
  static File _whole(Directory folder, String version) =>
      File('${folder.path}/arta-$version.apk');

  static File _part(Directory folder, String version) =>
      File('${folder.path}/arta-$version.part');

  static final _wholeName = RegExp(r'arta-(\d+\.\d+\.\d+)\.apk$');

  /// Takes up what an earlier visit left: an APK that waits to be installed,
  /// or a part of [update].
  Future<void> find([AppUpdate? update]) async {
    try {
      final folder = await _folder();
      if (!ref.mounted || _cancel != null) return;
      if (state.stage == DownloadStage.none) {
        await for (final file in folder.list()) {
          if (_wholeName.firstMatch(file.path)?[1] case final version?) {
            if (_cancel == null) state = _ready(version);
            break;
          }
        }
      }
      if (update == null || _cancel != null) return;
      // A version that waits is of no use once there is a newer one.
      if (state.stage == DownloadStage.ready &&
          state.version != update.version) {
        state = const UpdateDownload(DownloadStage.none);
      }
      if (state.stage != DownloadStage.none) return;
      final part = _part(folder, update.version);
      final received = await part.exists() ? await part.length() : 0;
      if (received > 0 && _cancel == null) state = _paused(update, received);
    } on Exception {
      // Then it starts from nothing.
    }
  }

  /// Starts, or goes on where it stopped.
  Future<void> start(AppUpdate update) async {
    if (_cancel != null) return;
    final cancel = _cancel = CancelToken();
    var received = state.received;
    state = UpdateDownload(
      DownloadStage.running,
      received: received,
      size: update.size,
    );
    RandomAccessFile? out;
    try {
      final folder = await _folder();
      final file = _part(folder, update.version);
      await for (final other in folder.list()) {
        if (other is File &&
            other.uri.pathSegments.last != file.uri.pathSegments.last) {
          await other.delete();
        }
      }
      received = await file.exists() ? await file.length() : 0;
      if (received < update.size) {
        final response = await ref
            .read(updateDioProvider)
            .getUri<ResponseBody>(
              update.download!,
              options: Options(
                responseType: ResponseType.stream,
                headers: {if (received > 0) 'Range': 'bytes=$received-'},
              ),
              cancelToken: cancel,
            );
        // Anything but 206 is the whole file again.
        if (response.statusCode != HttpStatus.partialContent) received = 0;
        out = await file.open(
          mode: received == 0 ? FileMode.write : FileMode.append,
        );
        await for (final bytes in response.data!.stream) {
          if (cancel.isCancelled) break;
          await out.writeFrom(bytes);
          received += bytes.length;
          final now = UpdateDownload(
            DownloadStage.running,
            received: received,
            size: update.size,
          );
          if (now.percent != state.percent) state = now;
        }
        await out.close();
        out = null;
      }
      if (cancel.isCancelled || received < update.size) {
        state = _paused(
          update,
          received,
          cancel.isCancelled ? null : _interrupted,
        );
      } else {
        await _check(update, file, _whole(folder, update.version));
      }
    } on Exception catch (error) {
      state = _paused(
        update,
        received,
        cancel.isCancelled
            ? null
            : error is FileSystemException
            ? 'Berkas tidak bisa disimpan. Pastikan ruang penyimpanan cukup, '
                  'lalu lanjutkan.'
            : _interrupted,
      );
    } finally {
      try {
        await out?.close();
      } on FileSystemException {
        // Said above.
      }
      _cancel = null;
    }
  }

  void pause() => _cancel?.cancel();

  /// Installs the version that is ready.
  Future<void> install() async {
    try {
      await ref
          .read(updateInstallerProvider)
          .install(_whole(await _folder(), state.version!).path);
    } on PlatformException {
      // The file is gone, or there is no installer to open.
      state = const UpdateDownload(
        DownloadStage.none,
        error: 'Pemasangnya tidak bisa dibuka. Unduh sekali lagi.',
      );
    }
  }

  /// A file that was put together from parts has to be the one of the release.
  Future<void> _check(AppUpdate update, File file, File whole) async {
    state = UpdateDownload(
      DownloadStage.checking,
      received: update.size,
      size: update.size,
    );
    final found = await sha256.bind(file.openRead()).first;
    if ('sha256:$found' == update.digest) {
      await file.rename(whole.path);
      state = _ready(update.version);
    } else {
      await file.delete();
      state = const UpdateDownload(
        DownloadStage.none,
        error: 'Berkas yang terunduh rusak dan sudah dihapus. Unduh lagi.',
      );
    }
  }

  static const _interrupted =
      'Unduhan terputus. Lanjutkan saat koneksi sudah ada.';

  static UpdateDownload _ready(String version) =>
      UpdateDownload(DownloadStage.ready, version: version);

  UpdateDownload _paused(AppUpdate update, int received, [String? error]) =>
      UpdateDownload(
        DownloadStage.paused,
        received: received,
        size: update.size,
        error: error,
      );
}
