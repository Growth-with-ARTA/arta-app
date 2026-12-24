import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/api/api_exception.dart';
import '../features/account/state/me_view_model.dart';
import 'mark.dart';
import 'motion.dart';
import 'surfaces.dart';
import 'theme.dart';

/// From this width up there is a sidebar (docs/03-design-guidelines.md).
const wideWidth = 900.0;

/// Sidebar from [wideWidth] up, a single column below it, where the avatar of
/// Beranda opens Akun. The floating pill bar arrives with the second tab.
class AdaptiveShell extends ConsumerStatefulWidget {
  const AdaptiveShell({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<AdaptiveShell> createState() => _AdaptiveShellState();
}

class _AdaptiveShellState extends ConsumerState<AdaptiveShell> {
  /// Coming back to ARTA asks the server again, so access that was taken away
  /// in the meantime ends here too.
  late final _lifecycle = AppLifecycleListener(
    onResume: () => ref.invalidate(meProvider),
  );

  @override
  void initState() {
    super.initState();
    _lifecycle;
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: LayoutBuilder(
        builder: (context, constraints) => constraints.maxWidth < wideWidth
            ? widget.child
            : Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const _Sidebar(),
                  Expanded(child: widget.child),
                ],
              ),
      ),
    ),
  );
}

/// A scrolling page with its title. Every screen inside the shell uses it.
class ArtaPage extends StatelessWidget {
  const ArtaPage({
    super.key,
    this.eyebrow,
    required this.title,
    this.backTo,
    this.action,
    this.onRefresh,
    required this.children,
  });

  final String? eyebrow;
  final String title;

  /// Where the back button goes; none when null.
  final String? backTo;
  final Widget? action;
  final Future<void> Function()? onRefresh;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final back = backTo;
    final list = ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(pagePadding, 12, pagePadding, 32),
      children: [
        for (final (index, child) in [
          if (back != null)
            Align(
              alignment: Alignment.centerLeft,
              child: IconButton.filled(
                tooltip: 'Kembali',
                onPressed: () => context.go(back),
                style: IconButton.styleFrom(
                  fixedSize: const Size.square(48),
                  backgroundColor: Colors.white.withValues(alpha: 0.10),
                  foregroundColor: artaColors.onSurface,
                  side: BorderSide(color: Colors.white.withValues(alpha: 0.16)),
                ),
                icon: const Icon(Icons.arrow_back_rounded, size: 20),
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 4, 0, 8),
            child: Row(
              spacing: 12,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 2,
                    children: [
                      if (eyebrow case final eyebrow?)
                        Text(
                          eyebrow,
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: artaColors.onSurfaceVariant,
                          ),
                        ),
                      Semantics(
                        header: true,
                        child: Text(title, style: theme.textTheme.displaySmall),
                      ),
                    ],
                  ),
                ),
                ?action,
              ],
            ),
          ),
          ...children,
        ].indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: gap),
            child: Entrance(order: index, child: child),
          ),
      ],
    );
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: onRefresh == null
            ? list
            : RefreshIndicator(
                onRefresh: () async {
                  try {
                    await onRefresh!();
                  } on ApiException {
                    // The page itself shows what went wrong.
                  }
                },
                color: artaColors.onPrimary,
                backgroundColor: artaColors.primary,
                child: list,
              ),
      ),
    );
  }
}

class _Sidebar extends StatelessWidget {
  const _Sidebar();

  @override
  Widget build(BuildContext context) {
    final path = GoRouterState.of(context).uri.path;
    return Padding(
      padding: const EdgeInsets.all(12),
      child: SizedBox(
        width: 232,
        child: Panel(
          padding: const EdgeInsets.all(12),
          child: ListView(
            children: [
              const Align(
                alignment: Alignment.centerLeft,
                child: Padding(
                  padding: EdgeInsets.fromLTRB(12, 12, 12, 24),
                  child: ArtaMark(size: 40),
                ),
              ),
              for (final (icon, label, to, selected) in [
                (Icons.home_rounded, 'Beranda', '/', path == '/'),
                (
                  Icons.person_rounded,
                  'Akun',
                  '/akun',
                  path.startsWith('/akun'),
                ),
              ])
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: ListTile(
                    leading: Icon(icon, size: 20),
                    title: Text(label),
                    titleTextStyle: Theme.of(context).textTheme.labelLarge,
                    shape: smooth(16),
                    iconColor: artaColors.onSurfaceVariant,
                    textColor: artaColors.onSurfaceVariant,
                    selectedColor: artaColors.onSurface,
                    selectedTileColor: Colors.white.withValues(alpha: 0.14),
                    selected: selected,
                    onTap: () => context.go(to),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
