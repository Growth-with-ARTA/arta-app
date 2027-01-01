import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/row_type.dart';
import '../core/sync/local_store.dart';
import '../features/transactions/ui/record_form.dart';
import '../shared/mark.dart';
import '../shared/motion.dart';
import '../shared/page.dart';
import '../shared/surfaces.dart';
import '../shared/theme.dart';
import 'amounts_tab.dart';

typedef _Destination = (IconData icon, String label, String to, bool selected);

/// Akun is only in the sidebar: on a phone the avatar of Beranda opens it.
List<_Destination> _destinations(BuildContext context, {required bool wide}) {
  final path = GoRouterState.of(context).uri.path;
  return [
    for (final (icon, label, to) in [
      (Icons.home_rounded, 'Beranda', '/'),
      (Icons.swap_vert_rounded, 'Transaksi', '/transaksi'),
      (Icons.account_balance_wallet_rounded, 'Dompet', '/dompet'),
      (Icons.calendar_month_rounded, 'Rencana', '/rencana'),
      (Icons.insights_rounded, 'Wawasan', '/wawasan'),
      (Icons.forum_rounded, 'Tanya ARTA', '/tanya'),
      if (wide) (Icons.person_rounded, 'Akun', '/akun'),
    ])
      // The charts of prices and the spending open from Beranda.
      (
        icon,
        label,
        to,
        to == '/'
            ? path == '/' ||
                  path.startsWith('/harga') ||
                  path.startsWith('/ke-mana')
            : path.startsWith(to),
      ),
  ];
}

/// Whether amounts of the user are on the screen at [path].
bool _hasAmounts(String path) =>
    path == '/akun/maxxing' ||
    path == '/akun/ingatan' ||
    !path.startsWith('/akun') && !path.startsWith('/harga');

/// Sidebar from [wideWidth] up; below it a single column over a floating pill,
/// where the avatar of Beranda opens Akun.
class AdaptiveShell extends StatelessWidget {
  const AdaptiveShell({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= wideWidth;
    final path = GoRouterState.of(context).uri.path;
    return Scaffold(
      // Pages scroll on behind the pill; ArtaPage leaves room for it.
      extendBody: true,
      bottomNavigationBar: wide ? null : const _PillBar(),
      body: SafeArea(
        bottom: false,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (wide)
              Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const _Sidebar(),
                  Expanded(child: child),
                ],
              )
            else
              child,
            if (_hasAmounts(path)) const AmountsTab(),
          ],
        ),
      ),
    );
  }
}

/// One pill of glass with icons only. Recording is in Transaksi.
class _PillBar extends StatelessWidget {
  const _PillBar();

  static const _height = 60.0;
  static const _marker = 46.0;

  @override
  Widget build(BuildContext context) {
    final items = _destinations(context, wide: false);
    final slots = items.length;
    final selected = items.indexWhere((item) => item.$4);
    // Every slot keeps 48 dp, so a narrow phone gets less room at the sides.
    final side = ((MediaQuery.sizeOf(context).width - slots * 48) / 2).clamp(
      4.0,
      pagePadding,
    );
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
          padding: EdgeInsets.fromLTRB(side, 20, side, 0),
          child: Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: SizedBox(
                height: _height,
                child: Glass(
                  radius: _height / 2,
                  blur: 24,
                  tint: sheetTint,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      SlidingMarker(
                        selected,
                        slots,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 2,
                          vertical: (_height - _marker) / 2,
                        ),
                      ),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (final item in items) Expanded(child: _Tab(item)),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Tab extends StatelessWidget {
  const _Tab(this.item);

  final _Destination item;

  @override
  Widget build(BuildContext context) {
    final (icon, label, to, selected) = item;
    void open() => context.go(to);
    return Tooltip(
      message: label,
      excludeFromSemantics: true,
      child: Semantics(
        button: true,
        selected: selected,
        label: label,
        excludeSemantics: true,
        onTap: open,
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: open,
          child: Center(
            child: Icon(
              icon,
              size: 22,
              color: selected
                  ? artaColors.onSurface
                  : artaColors.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }
}

/// Folds to a rail of icons and back. The icons stay where they are, so only
/// the labels come and go. The choice stays on this device.
class _Sidebar extends ConsumerWidget {
  const _Sidebar();

  static const _folded = 'folded';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final open =
        ref.watch(localFactProvider(FactName.sidebar)).value != _folded;
    // Wide enough for the longest label, also when the text is large.
    final labels = min(MediaQuery.textScalerOf(context).scale(10) * 16, 250.0);
    return Padding(
      padding: const EdgeInsets.all(12),
      child: AnimatedContainer(
        duration: motion(context, 280),
        curve: Curves.easeOutCubic,
        width: 2 * 12 + _SidebarItem.slot + (open ? labels : 0),
        child: Panel(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 4,
            children: [
              Expanded(
                child: ListView(
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 6, bottom: 18),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: SizedBox(
                          width: _SidebarItem.slot,
                          child: Center(child: ArtaMark(size: 36)),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Pressable(
                        child: _SidebarItem(
                          icon: Icons.add_rounded,
                          label: 'Catat',
                          open: open,
                          main: true,
                          onTap: () => showRecordForm(context),
                        ),
                      ),
                    ),
                    for (final (icon, label, to, selected) in _destinations(
                      context,
                      wide: true,
                    ))
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: _SidebarItem(
                          icon: icon,
                          label: label,
                          open: open,
                          selected: selected,
                          onTap: () => context.go(to),
                        ),
                      ),
                  ],
                ),
              ),
              _SidebarItem(
                icon: open
                    ? Icons.keyboard_double_arrow_left_rounded
                    : Icons.keyboard_double_arrow_right_rounded,
                label: open ? 'Tutup sidebar' : 'Buka sidebar',
                open: open,
                onTap: () async {
                  final store = await ref.read(localStoreProvider.future);
                  unawaited(
                    store?.writeFact(FactName.sidebar, open ? _folded : 'open'),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SidebarItem extends StatelessWidget {
  const _SidebarItem({
    required this.icon,
    required this.label,
    required this.open,
    required this.onTap,
    this.selected = false,
    this.main = false,
  });

  /// The square of the icon, which is all that is left when folded.
  static const slot = 48.0;

  final IconData icon;
  final String label;
  final bool open;
  final bool selected;

  /// The white one.
  final bool main;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = switch (null) {
      _ when main => artaColors.onPrimary,
      _ when selected => artaColors.onSurface,
      _ => artaColors.onSurfaceVariant,
    };
    final shape = main ? const StadiumBorder() : smooth(16);
    return Tooltip(
      message: open ? '' : label,
      excludeFromSemantics: true,
      child: Semantics(
        // On its own, or the lowest one would become part of the panel.
        container: true,
        button: true,
        selected: selected,
        label: label,
        excludeSemantics: true,
        onTap: onTap,
        child: Material(
          color: main
              ? artaColors.primary
              : Colors.white.withValues(alpha: selected ? 0.14 : 0),
          shape: shape,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: SizedBox(
              height: slot,
              child: Row(
                children: [
                  SizedBox(
                    width: slot,
                    child: Icon(icon, size: 20, color: color),
                  ),
                  Expanded(
                    child: Text(
                      label,
                      maxLines: 1,
                      softWrap: false,
                      overflow: TextOverflow.fade,
                      style: Theme.of(context).textTheme.labelLarge
                          ?.copyWith(color: color),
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
