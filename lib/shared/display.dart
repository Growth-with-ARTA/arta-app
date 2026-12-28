import 'package:flutter/material.dart';

import '../core/format.dart';
import 'amount_text.dart';
import 'motion.dart';
import 'surfaces.dart';
import 'theme.dart';

/// Even on both sides, for a paragraph of three lines or more that has the
/// full width of a card. Labels, rows, errors and chat stay on the left, and so
/// does everything where few words fit on a line, or the gaps get too wide.
TextAlign prose(BuildContext context) =>
    MediaQuery.sizeOf(context).width < 340 ||
        MediaQuery.textScalerOf(context).scale(10) > 12
    ? TextAlign.start
    : TextAlign.justify;

/// A small grey label above a group of choices or rows.
class GroupLabel extends StatelessWidget {
  const GroupLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Semantics(
    // On its own, or a single row below it would become part of the heading.
    container: true,
    header: true,
    child: Text(
      text,
      style: Theme.of(context).textTheme.labelMedium
          ?.copyWith(color: artaColors.onSurfaceVariant),
    ),
  );
}

/// Rows that belong together, under one label.
class PanelGroup extends StatelessWidget {
  const PanelGroup(this.label, {super.key, required this.children});

  final String label;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Panel(
    padding: const EdgeInsets.only(top: 16, bottom: 6),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 4),
          child: GroupLabel(label),
        ),
        ...children,
      ],
    ),
  );
}

/// How much of a whole there is; the numbers are always written next to it.
class ShareBar extends StatelessWidget {
  const ShareBar(this.percent, {super.key, this.color, this.mark});

  final int percent;
  final Color? color;

  /// A line across the bar at this percentage, to compare with.
  final int? mark;

  @override
  Widget build(BuildContext context) {
    final mark = this.mark;
    if (mark == null) return _bar(context);
    return Stack(
      alignment: Alignment.center,
      children: [
        _bar(context),
        Align(
          alignment: Alignment(mark / 50 - 1, 0),
          heightFactor: 1,
          // Its dark rim keeps it apart from the bar that it crosses.
          child: Container(
            width: 7,
            height: 18,
            decoration: BoxDecoration(
              color: artaColors.onSurface,
              border: Border.all(color: artaColors.surface, width: 2),
              borderRadius: BorderRadius.circular(3.5),
            ),
          ),
        ),
      ],
    );
  }

  Widget _bar(BuildContext context) => TweenAnimationBuilder(
    tween: Tween(begin: 0.0, end: (percent / 100).clamp(0.0, 1.0)),
    duration: motion(context, 420),
    curve: Curves.easeOutCubic,
    builder: (context, value, _) => ExcludeSemantics(
      child: LinearProgressIndicator(
        value: value,
        minHeight: 6,
        borderRadius: BorderRadius.circular(3),
        color: color ?? artaColors.onSurface,
        backgroundColor: Colors.white.withValues(alpha: 0.10),
      ),
    ),
  );
}

/// A small icon with what it says, so no meaning hangs on colour alone.
class IconLine extends StatelessWidget {
  const IconLine(this.icon, this.text, {super.key, this.color});

  final IconData icon;
  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final shown = color ?? artaColors.onSurfaceVariant;
    return Row(
      spacing: 6,
      children: [
        Icon(icon, size: 16, color: shown),
        Expanded(
          child: AmountText(
            text,
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: shown),
          ),
        ),
      ],
    );
  }
}

/// Lets a screen reader say what an amount is of before what it is compared to.
class ReadAs extends StatelessWidget {
  const ReadAs(this.parts, {super.key, required this.child});

  final List<String> parts;
  final Widget child;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    excludeSemantics: true,
    label: spoken(parts.join(', ')),
    child: child,
  );
}

/// Label on the left, value on the right; below each other when the text is
/// large.
class FactRow extends StatelessWidget {
  const FactRow(this.label, this.value, {super.key});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: 16,
          runSpacing: 2,
          children: [
            Text(
              label,
              style: text.bodyMedium?.copyWith(
                color: artaColors.onSurfaceVariant,
              ),
            ),
            AmountText(value, style: text.titleMedium),
          ],
        ),
      ),
    );
  }
}

/// Nothing here yet, and how to begin.
class EmptyPanel extends StatelessWidget {
  const EmptyPanel({
    super.key,
    required this.icon,
    required this.text,
    this.action,
  });

  final IconData icon;
  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Semantics(
    // On its own, or a screen reader reads several of them as one long text.
    container: true,
    child: Panel(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 14,
        children: [
          Center(child: IconTile(icon)),
          Text(
            text,
            textAlign: TextAlign.center,
            style: TextStyle(color: artaColors.onSurfaceVariant),
          ),
          ?action,
        ],
      ),
    ),
  );
}

/// What stands behind a text of AI, closed until somebody wants to check it.
class Fold extends StatefulWidget {
  const Fold(this.label, {super.key, required this.children});

  final String label;
  final List<Widget> children;

  @override
  State<Fold> createState() => _FoldState();
}

class _FoldState extends State<Fold> {
  bool _open = false;

  void _toggle() => setState(() => _open = !_open);

  @override
  Widget build(BuildContext context) => AnimatedSize(
    duration: motion(context, 280),
    curve: Curves.easeOutCubic,
    alignment: Alignment.topCenter,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          container: true,
          button: true,
          expanded: _open,
          label: widget.label,
          excludeSemantics: true,
          onTap: _toggle,
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: _toggle,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Row(
                spacing: 8,
                children: [
                  Expanded(
                    child: Text(
                      widget.label,
                      style: Theme.of(context).textTheme.bodySmall
                          ?.copyWith(color: artaColors.onSurfaceVariant),
                    ),
                  ),
                  AnimatedRotation(
                    turns: _open ? 0.5 : 0,
                    duration: motion(context, 280),
                    curve: Curves.easeOutCubic,
                    child: Icon(
                      Icons.expand_more_rounded,
                      size: 20,
                      color: artaColors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (_open) ...widget.children,
      ],
    ),
  );
}
