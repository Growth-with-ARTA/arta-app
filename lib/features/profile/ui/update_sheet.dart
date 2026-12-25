import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config.dart';
import '../../../core/format.dart';
import '../../../shared/display.dart';
import '../../../shared/inputs.dart';
import '../../../shared/motion.dart';
import '../../../shared/reload.dart'
    if (dart.library.js_interop) '../../../shared/reload_web.dart';
import '../../../shared/surfaces.dart';
import '../../../shared/theme.dart';
import '../state/update_download.dart';
import '../state/update_view_model.dart';

/// Says whether there is a newer ARTA, and how to get it.
class UpdateSheet extends ConsumerWidget {
  const UpdateSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final found = ref.watch(updateProvider);
    final waiting = ref.watch(updateDownloadProvider).version;
    // Unless there is one that is newer still.
    if (waiting != null &&
        (found.value == null || found.value!.version == waiting)) {
      return _Ready(waiting);
    }
    final (title, about) = switch (found) {
      AsyncValue(isLoading: true) => (
        'Memeriksa pembaruan…',
        'Versi ${AppConfig.version} terpasang.',
      ),
      AsyncValue(hasError: true) => (
        'Belum bisa memeriksa',
        'Pastikan ada koneksi, lalu coba lagi. ARTA tetap bisa dipakai '
            'seperti biasa.',
      ),
      AsyncValue(value: final update?) => (
        'Versi ${update.version} tersedia',
        'Yang terpasang versi ${AppConfig.version}. ${update.download == null ? 'Muat ulang halaman untuk memakainya.' : 'Unduhannya ${_megabytes(update.size)} MB, bisa dijeda, dan tetap berjalan saat lembar ini ditutup.'} Data Anda tetap ada.',
      ),
      _ => (
        'Sudah yang terbaru',
        'Versi ${AppConfig.version} adalah versi terbaru.',
      ),
    };
    final update = found.isLoading ? null : found.value;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: gap,
      children: [
        Semantics(
          liveRegion: true,
          header: true,
          child: Text(title, style: text.headlineSmall),
        ),
        Text(
          about,
          style: text.bodyMedium?.copyWith(color: artaColors.onSurfaceVariant),
          textAlign: prose(context),
        ),
        const SizedBox(height: 4),
        if (found.isLoading)
          const LinearProgressIndicator(semanticsLabel: 'Memeriksa')
        else if (update != null && update.download == null)
          Pressable(
            child: FilledButton(
              onPressed: reloadPage,
              child: const Text('Muat ulang'),
            ),
          )
        else if (update != null)
          _Download(update)
        else
          Pressable(
            child: FilledButton(
              style: found.hasError ? null : quietButton,
              onPressed: () => ref.invalidate(updateProvider),
              child: Text(found.hasError ? 'Coba lagi' : 'Periksa lagi'),
            ),
          ),
      ],
    );
  }
}

/// 45147554 becomes "45,1".
String _megabytes(int bytes) => formatDecimal((bytes / 100000).round() / 10);

/// An APK that waits on the device until the user wants it.
class _Ready extends ConsumerWidget {
  const _Ready(this.version);

  final String version;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: gap,
      children: [
        Semantics(
          liveRegion: true,
          header: true,
          child: Text(
            'Versi $version siap dipasang',
            style: text.headlineSmall,
          ),
        ),
        Text(
          'Pasang kapan saja, juga tanpa koneksi. Android akan meminta izin '
          'lebih dulu. Data Anda tetap ada.',
          style: text.bodyMedium?.copyWith(color: artaColors.onSurfaceVariant),
          textAlign: prose(context),
        ),
        const SizedBox(height: 4),
        Pressable(
          child: FilledButton(
            onPressed: ref.read(updateDownloadProvider.notifier).install,
            child: const Text('Pasang sekarang'),
          ),
        ),
        Pressable(
          child: FilledButton(
            style: quietButton,
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Nanti saja'),
          ),
        ),
      ],
    );
  }
}

/// Fetches the APK, with a pause whenever the user likes.
class _Download extends ConsumerStatefulWidget {
  const _Download(this.update);

  final AppUpdate update;

  @override
  ConsumerState<_Download> createState() => _DownloadState();
}

class _DownloadState extends ConsumerState<_Download> {
  @override
  void initState() {
    super.initState();
    // Not while the sheet is being built.
    Future.microtask(() {
      if (mounted) {
        ref.read(updateDownloadProvider.notifier).find(widget.update);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final download = ref.watch(updateDownloadProvider);
    final downloader = ref.read(updateDownloadProvider.notifier);
    final (label, onPressed) = switch (download.stage) {
      DownloadStage.none => (
        'Unduh pembaruan',
        () => downloader.start(widget.update),
      ),
      DownloadStage.running => ('Jeda', downloader.pause),
      DownloadStage.paused => (
        'Lanjutkan',
        () => downloader.start(widget.update),
      ),
      DownloadStage.checking => ('Memeriksa berkas…', null),
      // Shown by _Ready.
      DownloadStage.ready => ('Pasang sekarang', downloader.install),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: gap,
      children: [
        if (download.stage != DownloadStage.none) ...[
          LinearProgressIndicator(
            value: download.percent / 100,
            semanticsLabel: 'Unduhan',
          ),
          Text(
            '${download.stage == DownloadStage.paused ? 'Dijeda di ' : ''}'
            '${download.percent}% · ${_megabytes(download.received)} '
            'dari ${_megabytes(download.size)} MB',
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: artaColors.onSurfaceVariant),
          ),
        ],
        if (download.error case final error?) ErrorLine(error),
        Pressable(
          child: FilledButton(
            style: download.stage == DownloadStage.running ? quietButton : null,
            onPressed: onPressed,
            child: Text(label),
          ),
        ),
      ],
    );
  }
}
