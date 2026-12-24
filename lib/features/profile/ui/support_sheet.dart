import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../../core/config.dart';
import '../../../shared/motion.dart';
import '../../../shared/popup.dart'
    if (dart.library.js_interop) '../../../shared/popup_web.dart';
import '../../../shared/surfaces.dart';
import '../../../shared/theme.dart';

/// Opens the page for a tip without leaving ARTA. Saweria refuses to be part of
/// another page, so the web gets a small window and Android a sheet.
void openSupport(BuildContext context) {
  if (!kIsWeb) {
    showArtaSheet<void>(context, (_) => const SupportSheet());
  } else if (!openPopup(AppConfig.support)) {
    showMessage(
      ScaffoldMessenger.of(context),
      'Popup diblokir browser. Izinkan popup untuk ARTA, lalu coba lagi.',
    );
  }
}

/// The page of Saweria inside ARTA. What is typed there goes to Saweria, so its
/// address stays in sight.
class SupportSheet extends StatefulWidget {
  const SupportSheet({super.key});

  @override
  State<SupportSheet> createState() => _SupportSheetState();
}

class _SupportSheetState extends State<SupportSheet> {
  late final WebViewController _page;
  String _host = AppConfig.support.host;
  bool _loading = true;
  bool _failed = false;
  bool _noApp = false;

  @override
  void initState() {
    super.initState();
    _page = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.white)
      ..setNavigationDelegate(
        NavigationDelegate(
          onNavigationRequest: _follow,
          onPageStarted: (address) => _show(() {
            _host = Uri.tryParse(address)?.host ?? _host;
            _loading = true;
            _noApp = false;
          }),
          onPageFinished: (_) => _show(() => _loading = false),
          onWebResourceError: (error) {
            if (error.isForMainFrame ?? false) _show(() => _failed = true);
          },
        ),
      )
      ..loadRequest(AppConfig.support);
  }

  void _show(VoidCallback change) {
    if (mounted) setState(change);
  }

  /// Payment apps have addresses of their own, which no page can open.
  Future<NavigationDecision> _follow(NavigationRequest request) async {
    final address = Uri.tryParse(request.url);
    if (address == null || address.scheme == 'https') {
      return NavigationDecision.navigate;
    }
    if (address.scheme == 'about') return NavigationDecision.navigate;
    try {
      if (await launchUrl(address, mode: LaunchMode.externalApplication)) {
        return NavigationDecision.prevent;
      }
    } on Exception {
      // The sheet says it.
    }
    _show(() => _noApp = true);
    return NavigationDecision.prevent;
  }

  void _retry() {
    setState(() {
      _failed = false;
      _loading = true;
    });
    _page.loadRequest(AppConfig.support);
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    header: true,
                    child: Text('Traktir kopi', style: text.headlineSmall),
                  ),
                  Text(
                    _host,
                    style: text.bodySmall?.copyWith(
                      color: artaColors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Tutup',
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.close_rounded),
            ),
          ],
        ),
        if (_noApp)
          Semantics(
            liveRegion: true,
            child: Text(
              'Aplikasi pembayarannya tidak bisa dibuka. Coba bayar dengan '
              'QRIS.',
              style: text.bodyMedium,
            ),
          ),
        if (_failed) ...[
          Text(
            'Halaman Saweria belum bisa dibuka. Pastikan ada koneksi, lalu '
            'coba lagi.',
            style: text.bodyMedium?.copyWith(
              color: artaColors.onSurfaceVariant,
            ),
          ),
          Pressable(
            child: FilledButton(
              onPressed: _retry,
              child: const Text('Coba lagi'),
            ),
          ),
        ] else
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: SizedBox(
              height: MediaQuery.sizeOf(context).height * 0.7,
              child: Stack(
                children: [
                  WebViewWidget(
                    controller: _page,
                    // Or the sheet would take every drag for itself.
                    gestureRecognizers: {
                      Factory<OneSequenceGestureRecognizer>(
                        EagerGestureRecognizer.new,
                      ),
                    },
                  ),
                  if (_loading)
                    const LinearProgressIndicator(
                      minHeight: 3,
                      semanticsLabel: 'Memuat Saweria',
                    ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
