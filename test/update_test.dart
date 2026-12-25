import 'package:arta/core/config.dart';
import 'package:arta/features/profile/state/update_download.dart';
import 'package:arta/features/profile/state/update_view_model.dart';
import 'package:arta/features/profile/ui/update_sheet.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

Reply _release(String version) => (
  200,
  {
    'tag_name': 'v$version',
    'assets': [
      {'name': 'arta.apk.sha256', 'browser_download_url': 'https://x.test/s'},
      {
        'name': 'arta.apk',
        'browser_download_url': 'https://x.test/apk',
        'size': 45147554,
        'digest': 'sha256:0',
      },
    ],
  },
);

void main() {
  test('compares versions by number', () {
    expect(isNewer('0.10.0', '0.9.9'), isTrue);
    expect(isNewer('1.0.0', '0.9.9'), isTrue);
    expect(isNewer('0.3.0', '0.3.0'), isFalse);
    expect(isNewer('0.2.9', '0.3.0'), isFalse);
  });

  testWidgets('says what there is, and tries again', (tester) async {
    final api = FakeApi({
      'latest': [offline, _release(AppConfig.version), _release('99.0.0')],
    });
    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: [
          updateDioProvider.overrideWithValue(Dio()..httpClientAdapter = api),
        ],
        child: const MaterialApp(home: Scaffold(body: UpdateSheet())),
      ),
    );
    expect(find.text('Memeriksa pembaruan…'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('Belum bisa memeriksa'), findsOneWidget);
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(find.text('Sudah yang terbaru'), findsOneWidget);
    await tester.tap(find.text('Periksa lagi'));
    await tester.pumpAndSettle();
    expect(find.text('Versi 99.0.0 tersedia'), findsOneWidget);
    expect(find.text('Unduh pembaruan'), findsOneWidget);
    expect(find.textContaining('45,1 MB'), findsOneWidget);
    // GitHub never sees who is asking.
    for (final request in api.requests) {
      expect(request.headers.keys, isNot(contains('Authorization')));
      expect(request.uri.host, 'api.github.com');
    }
  });

  testWidgets('shows how far it is, and lets it wait', (tester) async {
    final downloader = _Downloader();
    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: [
          updateDioProvider.overrideWithValue(
            Dio()
              ..httpClientAdapter = FakeApi({
                'latest': [_release('99.0.0')],
              }),
          ),
          updateDownloadProvider.overrideWith(() => downloader),
        ],
        child: const MaterialApp(home: Scaffold(body: UpdateSheet())),
      ),
    );
    await tester.pumpAndSettle();
    downloader.show(
      const UpdateDownload(
        DownloadStage.running,
        received: 19500000,
        size: 45147554,
      ),
    );
    await tester.pump();
    expect(find.text('43% · 19,5 dari 45,1 MB'), findsOneWidget);
    await tester.tap(find.text('Jeda'));
    await tester.pump();
    expect(find.text('Dijeda di 43% · 19,5 dari 45,1 MB'), findsOneWidget);
    expect(find.text('Lanjutkan'), findsOneWidget);

    downloader.show(
      const UpdateDownload(DownloadStage.ready, version: '99.0.0'),
    );
    await tester.pumpAndSettle();
    expect(find.text('Versi 99.0.0 siap dipasang'), findsOneWidget);
    expect(find.text('Pasang sekarang'), findsOneWidget);
    expect(find.text('Nanti saja'), findsOneWidget);
  });
}

class _Downloader extends UpdateDownloader {
  @override
  UpdateDownload build() => const UpdateDownload(DownloadStage.none);

  void show(UpdateDownload download) => state = download;

  @override
  Future<void> find([AppUpdate? update]) async {}

  @override
  void pause() => state = UpdateDownload(
    DownloadStage.paused,
    received: state.received,
    size: state.size,
  );
}
