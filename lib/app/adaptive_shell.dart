import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../core/api/api_exception.dart';
import '../features/transactions/ui/record_form.dart';
import 'mark.dart';
import 'motion.dart';
import 'surfaces.dart';
import 'theme.dart';

/// From this width up there is a sidebar (docs/03-design-guidelines.md).
const wideWidth = 900.0;

/// From this width up a list and its detail stand side by side.
const twoPaneWidth = 1000.0;

bool hasTwoPanes(BuildContext context) =>
    MediaQuery.sizeOf(context).width >= twoPaneWidth;

/// Keeps [list] in view beside [child] on a wide screen.
class TwoPanes extends StatelessWidget {
  const TwoPanes({super.key, required this.list, required this.child});

  final Widget list;
  final Widget child;

  @override
  Widget build(BuildContext context) => hasTwoPanes(context)
      ? Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(child: PrimaryScrollController.none(child: list)),
            Expanded(child: child),
          ],
        )
      : child;
}

typedef _Destination = (IconData icon, String label, String to, bool selected);

/// Dompet belongs to Beranda, which opens it on a phone.
List<_Destination> _destinations(BuildContext context, {required bool wide}) {
  final path = GoRouterState.of(context).uri.path;
  bool at(String to) => path.startsWith(to);
  return [
    (Icons.home_rounded, 'Beranda', '/', path == '/' || !wide && at('/dompet')),
    (Icons.swap_vert_rounded, 'Transaksi', '/transaksi', at('/transaksi')),
    if (wide) ...[
      (
        Icons.account_balance_wallet_rounded,
        'Dompet',
        '/dompet',
        at('/dompet'),
      ),
      (Icons.person_rounded, 'Akun', '/akun', at('/akun')),
    ],
  ];
}

/// Sidebar from [wideWidth] up; below it a single column over a floating pill,
/// where the avatar of Beranda opens Akun.
class AdaptiveShell extends StatelessWidget {
  const AdaptiveShell({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= wideWidth;
    return Scaffold(
      // Pages scroll on behind the pill; ArtaPage leaves room for it.
      extendBody: true,
      bottomNavigationBar: wide ? null : const _PillBar(),
      body: SafeArea(
        bottom: false,
        child: wide
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const _Sidebar(),
                  Expanded(child: child),
                ],
              )
            : child,
      ),
    );
  }
}

/// The tabs in a pill of glass, and Catat next to it under the thumb.
class _PillBar extends StatelessWidget {
  const _PillBar();

  static const _height = 60.0;

  @override
  Widget build(BuildContext context) {
    final items = _destinations(context, wide: false);
    final selected = items.indexWhere((item) => item.$4);
    final large = MediaQuery.textScalerOf(context).scale(10) > 14;
    return DecoratedBox(
      // What scrolls below fades out instead of ending at an edge.
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            artaColors.surface.withValues(alpha: 0),
            artaColors.surface.withValues(alpha: 0.9),
          ],
        ),
      ),
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.only(bottom: 12),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(pagePadding, 20, pagePadding, 0),
          child: Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Row(
                spacing: 8,
                children: [
                  Expanded(
                    child: SizedBox(
                      height: _height,
                      child: Glass(
                        radius: _height / 2,
                        blur: 24,
                        tint: sheetTint,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            SlidingMarker(selected, items.length),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                for (final item in items)
                                  Expanded(
                                    child: _Tab(item, showLabel: !large),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Pressable(
                    child: SizedBox(
                      height: _height,
                      child: large
                          ? IconButton.filled(
                              tooltip: 'Catat',
                              constraints: const BoxConstraints.tightFor(
                                width: _height,
                              ),
                              onPressed: () => showRecordForm(context),
                              icon: const Icon(Icons.add_rounded),
                            )
                          : FilledButton.icon(
                              onPressed: () => showRecordForm(context),
                              icon: const Icon(Icons.add_rounded, size: 20),
                              label: const Text('Catat'),
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Tab extends StatelessWidget {
  const _Tab(this.item, {required this.showLabel});

  final _Destination item;
  final bool showLabel;

  @override
  Widget build(BuildContext context) {
    final (icon, label, to, selected) = item;
    final color = selected ? artaColors.onSurface : artaColors.onSurfaceVariant;
    void open() => context.go(to);
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      onTap: open,
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: open,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: 8,
          children: [
            Icon(icon, size: 20, color: color),
            if (showLabel)
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.fade,
                  softWrap: false,
                  style: Theme.of(context).textTheme.labelLarge
                      ?.copyWith(color: color),
                ),
              ),
          ],
        ),
      ),
    );
  }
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

  /// Built as they come into view, so a long list belongs in here one by one.
  final List<Widget> children;

  /// How many arrive one after the other; what is further down is just there.
  static const _entering = 8;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final back = backTo;
    final list = ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(
        pagePadding,
        12,
        pagePadding,
        20 + MediaQuery.paddingOf(context).bottom,
      ),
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
            child: index < _entering
                ? Entrance(order: index, child: child)
                : child,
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
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Pressable(
                  child: FilledButton.icon(
                    onPressed: () => showRecordForm(context),
                    icon: const Icon(Icons.add_rounded, size: 20),
                    label: const Text('Catat'),
                  ),
                ),
              ),
              for (final (icon, label, to, selected) in _destinations(
                context,
                wide: true,
              ))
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
