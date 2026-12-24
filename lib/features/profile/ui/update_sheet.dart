import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/config.dart';
import '../../../shared/motion.dart';
import '../../../shared/reload.dart'
    if (dart.library.js_interop) '../../../shared/reload_web.dart';
import '../../../shared/surfaces.dart';
import '../../../shared/theme.dart';
import '../state/update_view_model.dart';

/// Says whether there is a newer ARTA, and how to get it.
class UpdateSheet extends ConsumerWidget {
  const UpdateSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final found = ref.watch(updateProvider);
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
        'Yang terpasang versi ${AppConfig.version}. ${update.download == null ? 'Muat ulang halaman untuk memakainya.' : 'APK diunduh lewat browser. Buka filenya setelah selesai untuk '
                  'memasangnya.'} Data Anda tetap ada.',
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
        ),
        const SizedBox(height: 4),
        if (found.isLoading)
          const LinearProgressIndicator(semanticsLabel: 'Memeriksa')
        else if (update != null)
          Pressable(
            child: FilledButton(
              onPressed: () => _get(context, update),
              child: Text(
                update.download == null ? 'Muat ulang' : 'Unduh pembaruan',
              ),
            ),
          )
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

  Future<void> _get(BuildContext context, AppUpdate update) async {
    if (kIsWeb) return reloadPage();
    final messenger = ScaffoldMessenger.of(context);
    try {
      if (await launchUrl(
        update.download!,
        mode: LaunchMode.externalApplication,
      )) {
        return;
      }
    } on Exception {
      // Said below.
    }
    showMessage(messenger, 'Browser tidak bisa dibuka. Coba lagi.');
  }
}
