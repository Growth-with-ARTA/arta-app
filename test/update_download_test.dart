import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:arta/features/profile/data/update_installer.dart';
import 'package:arta/features/profile/state/update_download.dart';
import 'package:arta/features/profile/state/update_view_model.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _Installer extends UpdateInstaller {
  _Installer(this.path);

  final String path;
  final installed = <String>[];

  @override
  Future<String> directory() async => path;

  @override
  Future<void> install(String path) async => installed.add(path);
}

/// Against a real server and real files, because that is where resuming goes
/// wrong.
void main() {
  final random = Random(1);
  final apk = List.generate(300000, (_) => random.nextInt(256));
  late HttpServer server;
  late Directory folder;
  late _Installer installer;
  late AppUpdate update;

  /// What was asked for, and where the server stops until it may go on.
  late List<String?> ranges;
  late int? stopsAt;
  late bool breaks;
  late bool knowsRanges;
  late Completer<void> goOn;

  setUp(() async {
    ranges = [];
    stopsAt = null;
    breaks = false;
    knowsRanges = true;
    goOn = Completer();
    folder = await Directory.systemTemp.createTemp('arta-update');
    installer = _Installer(folder.path);
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((request) async {
      final range = request.headers.value('range');
      ranges.add(range);
      final from = range == null || !knowsRanges
          ? 0
          : int.parse(range.substring(6, range.length - 1));
      final response = request.response
        ..bufferOutput = false
        ..contentLength = apk.length - from
        ..statusCode = from == 0 ? 200 : 206;
      try {
        final stop = stopsAt;
        if (stop != null) {
          response.add(apk.sublist(from, stop));
          await response.flush();
          if (breaks) {
            // Less than was promised, so the connection is cut.
            await response.close();
            return;
          }
          await goOn.future;
          response.add(apk.sublist(stop));
        } else {
          response.add(apk.sublist(from));
        }
        await response.close();
      } on Exception {
        // The other side has paused.
      }
    });
    update = AppUpdate(
      '9.0.0',
      download: Uri.parse('http://127.0.0.1:${server.port}/arta.apk'),
      size: apk.length,
      digest: 'sha256:${sha256.convert(apk)}',
    );
  });

  tearDown(() async {
    if (!goOn.isCompleted) goOn.complete();
    await server.close(force: true);
    await folder.delete(recursive: true);
  });

  ProviderContainer open() {
    final container = ProviderContainer(
      overrides: [updateInstallerProvider.overrideWithValue(installer)],
    );
    addTearDown(container.dispose);
    return container;
  }

  Future<void> until(bool Function() done) async {
    for (var i = 0; i < 500 && !done(); i++) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    expect(done(), isTrue);
  }

  File part() => File('${folder.path}/arta-9.0.0.part');
  File file() => File('${folder.path}/arta-9.0.0.apk');

  test('pauses, goes on after ARTA was closed, and installs', () async {
    File('${folder.path}/arta-8.0.0.apk').writeAsStringSync('old');
    stopsAt = 120000;
    final first = open();
    UpdateDownload now() => first.read(updateDownloadProvider);
    final running = first.read(updateDownloadProvider.notifier).start(update);
    await until(() => now().received == 120000);
    expect(now().stage, DownloadStage.running);
    expect(now().percent, 40);
    first.read(updateDownloadProvider.notifier).pause();
    await running;
    expect(now().stage, DownloadStage.paused);
    expect(now().error, isNull);
    expect(part().lengthSync(), 120000);
    first.dispose();

    stopsAt = null;
    final second = open();
    final downloader = second.read(updateDownloadProvider.notifier);
    await downloader.find(update);
    expect(second.read(updateDownloadProvider).percent, 40);
    await downloader.start(update);
    expect(ranges, [null, 'bytes=120000-']);
    expect(second.read(updateDownloadProvider).stage, DownloadStage.ready);
    expect(file().readAsBytesSync(), apk);
    expect(folder.listSync(), hasLength(1), reason: 'the old APK is gone');
    expect(installer.installed, isEmpty, reason: 'only when the user says so');
    second.dispose();

    // Days later and without a connection.
    await server.close(force: true);
    final third = open();
    await third.read(updateDownloadProvider.notifier).find();
    expect(third.read(updateDownloadProvider).version, '9.0.0');
    await third.read(updateDownloadProvider.notifier).install();
    expect(installer.installed.single, endsWith('arta-9.0.0.apk'));

    // A newer version takes its place.
    await third
        .read(updateDownloadProvider.notifier)
        .find(const AppUpdate('9.1.0'));
    expect(third.read(updateDownloadProvider).stage, DownloadStage.none);
  });

  test('keeps what it has when the connection breaks', () async {
    stopsAt = 60000;
    breaks = true;
    final container = open();
    final downloader = container.read(updateDownloadProvider.notifier);
    await downloader.start(update);
    final broken = container.read(updateDownloadProvider);
    expect(broken.stage, DownloadStage.paused);
    expect(broken.error, contains('terputus'));

    stopsAt = null;
    await downloader.start(update);
    expect(container.read(updateDownloadProvider).stage, DownloadStage.ready);
    expect(file().readAsBytesSync(), apk);
  });

  test('starts again when the server cannot resume', () async {
    part().writeAsBytesSync(apk.sublist(0, 1000));
    knowsRanges = false;
    final container = open();
    await container.read(updateDownloadProvider.notifier).start(update);
    expect(container.read(updateDownloadProvider).stage, DownloadStage.ready);
    expect(file().readAsBytesSync(), apk);
  });

  test('never installs a file that is not the one of the release', () async {
    part().writeAsBytesSync(List.filled(1000, 0));
    final container = open();
    await container.read(updateDownloadProvider.notifier).start(update);
    final download = container.read(updateDownloadProvider);
    expect(download.stage, DownloadStage.none);
    expect(download.error, contains('rusak'));
    expect(folder.listSync(), isEmpty);
  });
}
