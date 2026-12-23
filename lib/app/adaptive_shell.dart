import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'glass.dart';
import 'theme.dart';

/// Widths of docs/03-design-guidelines.md.
const mediumWidth = 600.0;
const wideWidth = 900.0;

/// Sidebar from [wideWidth] up, a single column below it. Only features that
/// exist are listed, so for now that is Beranda; the floating pill bar of the
/// narrow layout arrives with the second tab.
class AdaptiveShell extends StatelessWidget {
  const AdaptiveShell({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: AmbientBackground(
      child: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final content = Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: width >= wideWidth
                      ? 960
                      : width >= mediumWidth
                      ? 640
                      : double.infinity,
                ),
                child: child,
              ),
            );
            if (width < wideWidth) return content;
            return Row(
              children: [
                const _Sidebar(),
                Expanded(child: content),
              ],
            );
          },
        ),
      ),
    ),
  );
}

class _Sidebar extends StatelessWidget {
  const _Sidebar();

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 240,
    child: Material(
      color: Colors.white.withValues(alpha: glassFill / 2),
      shape: Border(
        right: BorderSide(color: Colors.white.withValues(alpha: glassBorder)),
      ),
      child: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Text('ARTA', style: Theme.of(context).textTheme.titleLarge),
          ),
          ListTile(
            leading: const Icon(Icons.home_rounded),
            title: const Text('Beranda'),
            shape: const StadiumBorder(),
            selectedTileColor: Colors.white.withValues(alpha: glassBorder),
            selected: GoRouterState.of(context).uri.path == '/',
            onTap: () => context.go('/'),
          ),
        ],
      ),
    ),
  );
}
