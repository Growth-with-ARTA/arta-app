import 'dart:math';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../core/api/api_exception.dart';
import 'amount_text.dart';
import 'display.dart';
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
  const TwoPanes({
    super.key,
    required this.list,
    this.listWidth,
    required this.child,
  });

  final Widget list;

  /// Half of the room when null, and never more than two fifths of it.
  final double? listWidth;
  final Widget child;

  @override
  Widget build(BuildContext context) => hasTwoPanes(context)
      ? LayoutBuilder(
          builder: (context, constraints) => Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (listWidth case final width?)
                SizedBox(
                  width: min(width, constraints.maxWidth * 0.4),
                  child: PrimaryScrollController.none(child: list),
                )
              else
                Expanded(child: PrimaryScrollController.none(child: list)),
              Expanded(child: child),
            ],
          ),
        )
      : child;
}

/// Cards side by side, as many as there is room for, so that a wide screen is
/// used in full. On a phone they lie one below the other in the same order.
class PanelColumns extends StatelessWidget {
  const PanelColumns({super.key, this.two, required this.children});

  /// The column of each child when there are two, for cards of very different
  /// heights. They take turns when null.
  final List<int>? two;
  final List<Widget> children;

  /// The least a card needs for a name beside an amount.
  static const _least = 380.0;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final columns = min(
        ((constraints.maxWidth + gap) / (_least + gap)).floor().clamp(1, 3),
        max(children.length, 1),
      );
      Widget column(int number) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: gap,
        children: [
          for (final (index, child) in children.indexed)
            if (number ==
                switch (two) {
                  final two? when columns == 2 => two[index],
                  _ => index % columns,
                })
              child,
        ],
      );
      if (columns == 1) return column(0);
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: gap,
        children: [
          for (var number = 0; number < columns; number++)
            Expanded(child: column(number)),
        ],
      );
    },
  );
}

/// The round back button of a page.
class BackTo extends StatelessWidget {
  const BackTo(this.onPressed, {super.key});

  final VoidCallback onPressed;

  static const size = 48.0;

  @override
  Widget build(BuildContext context) => IconButton.filled(
    tooltip: 'Kembali',
    onPressed: onPressed,
    style: IconButton.styleFrom(
      fixedSize: const Size.square(size),
      backgroundColor: Colors.white.withValues(alpha: 0.10),
      foregroundColor: artaColors.onSurface,
      side: BorderSide(color: Colors.white.withValues(alpha: 0.16)),
    ),
    icon: const Icon(Icons.arrow_back_rounded, size: 20),
  );
}

/// A scrolling page under a card with its title. Every screen inside the shell
/// uses it.
class ArtaPage extends StatelessWidget {
  const ArtaPage({
    super.key,
    this.eyebrow,
    this.title = '',
    this.header,
    this.backTo,
    this.onBack,
    this.amounts = false,
    this.action,
    this.note,
    this.status,
    this.onRefresh,
    required this.children,
  });

  final String? eyebrow;
  final String title;

  /// In place of the card with the title, the back button and the action.
  final Widget? header;

  /// Where the back button goes; none when null.
  final String? backTo;

  /// Instead of [backTo], for a page that opens from more than one place.
  final VoidCallback? onBack;

  /// Whether amounts of the user are on this page, so that it gets the button
  /// that hides them. Next to a list that has it, a detail goes without.
  final bool amounts;
  final Widget? action;

  /// What to know about this page, right under its title.
  final String? note;

  /// Closes the header, over its full width: how current this page is.
  final Widget? status;
  final Future<void> Function()? onRefresh;

  /// Built as they come into view, so a long list belongs in here one by one.
  final List<Widget> children;

  /// How many arrive one after the other; what is further down is just there.
  static const _entering = 8;

  static const _besideBack = 14.0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final back =
        onBack ??
        switch (backTo) {
          final path? => () => context.go(path),
          null => null,
        };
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
          header ??
              Panel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      spacing: _besideBack,
                      children: [
                        if (back != null) BackTo(back),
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
                                child: Text(
                                  title,
                                  style: theme.textTheme.displaySmall,
                                  // Large already; more breaks its words.
                                  textScaler: MediaQuery.textScalerOf(context)
                                      .clamp(maxScaleFactor: 1.5),
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (amounts) const AmountsEye(),
                        ?action,
                      ],
                    ),
                    if (note case final note?)
                      Padding(
                        // Starts where the title does.
                        padding: EdgeInsets.only(
                          left: back == null ? 0 : BackTo.size + _besideBack,
                        ),
                        child: IconLine(Icons.info_outline_rounded, note),
                      ),
                    ?status,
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
    if (onRefresh == null) return list;
    return RefreshIndicator(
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
    );
  }
}
