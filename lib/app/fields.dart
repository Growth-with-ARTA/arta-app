import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/format.dart';
import 'motion.dart';
import 'surfaces.dart';
import 'theme.dart';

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
          child: Text(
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
    label: parts.join(', '),
    child: child,
  );
}

/// An amount in rupiah that gets its dots while typing. Reads as whole digits
/// through [amountOf].
class MoneyField extends StatelessWidget {
  const MoneyField({
    super.key,
    required this.controller,
    required this.label,
    this.helper,
    this.main = false,
    this.validator,
    this.onChanged,
  });

  final TextEditingController controller;
  final String label;
  final String? helper;

  /// The first thing to fill in: larger, and ready for typing at once.
  final bool main;
  final FormFieldValidator<String>? validator;
  final ValueChanged<String>? onChanged;

  static int amountOf(TextEditingController controller) =>
      int.tryParse(controller.text.replaceAll('.', '')) ?? 0;

  static String textOf(int amount) => amount == 0 ? '' : formatDigits(amount);

  @override
  Widget build(BuildContext context) => TextFormField(
    controller: controller,
    decoration: InputDecoration(
      labelText: label,
      helperText: helper,
      helperMaxLines: 3,
      prefixText: 'Rp',
      hintText: '0',
    ),
    style: main
        ? Theme.of(context).textTheme.displaySmall
        : Theme.of(context).textTheme.headlineSmall,
    autofocus: main,
    validator: validator,
    onChanged: onChanged,
    keyboardType: TextInputType.number,
    textInputAction: TextInputAction.done,
    inputFormatters: [_Thousands()],
  );
}

class _Thousands extends TextInputFormatter {
  /// The server takes up to 15 digits.
  static const _maxDigits = 15;

  static final _notDigit = RegExp(r'\D');

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll(_notDigit, '');
    if (digits.length > _maxDigits) return oldValue;
    if (digits.isEmpty) return TextEditingValue.empty;
    final text = formatDigits(int.parse(digits));
    // The cursor stays behind the same digit.
    final end = newValue.selection.end.clamp(0, newValue.text.length);
    var after = newValue.text.substring(end).replaceAll(_notDigit, '').length;
    var cursor = text.length;
    while (cursor > 0 && after > 0) {
      cursor--;
      if (text[cursor] != '.') after--;
    }
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: cursor),
    );
  }
}

/// A few options of which one holds. Each is a target of its own.
class Choices<T> extends StatelessWidget {
  const Choices({
    super.key,
    required this.label,
    required this.options,
    required this.selected,
    required this.onSelect,
    this.error,
  });

  final String label;
  final List<(T value, String label, IconData? icon)> options;
  final T? selected;
  final ValueChanged<T> onSelect;
  final String? error;

  @override
  Widget build(BuildContext context) {
    // Equal halves; the last of an odd number takes the whole line.
    final perLine = MediaQuery.textScalerOf(context).scale(10) > 14 ? 1 : 2;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        GroupLabel(label),
        for (var i = 0; i < options.length; i += perLine)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 8,
              children: [
                for (final (value, label, icon)
                    in options.skip(i).take(perLine))
                  Expanded(
                    child: _Choice(
                      label: label,
                      icon: icon,
                      selected: value == selected,
                      onTap: () => onSelect(value),
                    ),
                  ),
              ],
            ),
          ),
        if (error case final error?) ErrorLine(error),
      ],
    );
  }
}

/// A few short options in one line; with large text they become [Choices].
class Segments<T> extends StatelessWidget {
  const Segments({
    super.key,
    required this.label,
    required this.options,
    required this.selected,
    required this.onSelect,
  });

  final String label;
  final List<(T value, String label, IconData? icon)> options;
  final T selected;
  final ValueChanged<T> onSelect;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.textScalerOf(context).scale(10) > 12) {
      return Choices(
        label: label,
        options: options,
        selected: selected,
        onSelect: onSelect,
      );
    }
    return Container(
      height: 52,
      decoration: ShapeDecoration(
        color: Colors.white.withValues(alpha: 0.06),
        shape: const StadiumBorder(),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          SlidingMarker(
            options.indexWhere((option) => option.$1 == selected),
            options.length,
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (value, label, _) in options)
                Expanded(
                  child: Semantics(
                    button: true,
                    selected: value == selected,
                    label: label,
                    excludeSemantics: true,
                    onTap: () => onSelect(value),
                    child: InkWell(
                      customBorder: const StadiumBorder(),
                      onTap: () => onSelect(value),
                      child: Center(
                        child: Text(
                          label,
                          style: Theme.of(context).textTheme.labelLarge
                              ?.copyWith(
                                color: value == selected
                                    ? artaColors.onSurface
                                    : artaColors.onSurfaceVariant,
                              ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// What is wrong with the choice above it.
class ErrorLine extends StatelessWidget {
  const ErrorLine(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Text(
      message,
      style: Theme.of(context).textTheme.bodySmall
          ?.copyWith(color: artaColors.error),
    ),
  );
}

class _Choice extends StatelessWidget {
  const _Choice({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
    this.dense = false,
  });

  final String label;

  /// For a number in a cell of a grid.
  final bool dense;
  final IconData? icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? artaColors.onSurface : artaColors.onSurfaceVariant;
    return Semantics(
      button: true,
      inMutuallyExclusiveGroup: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: Pressable(
        child: AnimatedContainer(
          duration: motion(context, 180),
          curve: Curves.easeOutCubic,
          decoration: ShapeDecoration(
            color: Colors.white.withValues(alpha: selected ? 0.24 : 0.07),
            shape: smooth(
              16,
              side: BorderSide(
                color: Colors.white.withValues(alpha: selected ? 0.55 : 0.10),
              ),
            ),
          ),
          child: Material(
            type: MaterialType.transparency,
            shape: smooth(16),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: dense ? 4 : 12,
                    vertical: 10,
                  ),
                  child: Row(
                    // Icons line up below each other.
                    mainAxisAlignment: icon == null
                        ? MainAxisAlignment.center
                        : MainAxisAlignment.start,
                    spacing: 8,
                    children: [
                      if (icon case final icon?)
                        Icon(icon, size: 18, color: color),
                      Flexible(
                        child: Text(
                          label,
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
        ),
      ),
    );
  }
}

/// The day a period starts: 1 to 28, so that every month has it.
class PeriodDayField extends StatelessWidget {
  const PeriodDayField({
    super.key,
    required this.selected,
    required this.onSelect,
  });

  final int selected;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 12,
    children: [
      const GroupLabel('Periode mulai tanggal'),
      LayoutBuilder(
        builder: (context, constraints) {
          const space = 8.0;
          // As many as fit at a comfortable size, up to a week.
          final least = max(48, MediaQuery.textScalerOf(context).scale(30));
          final width = constraints.maxWidth;
          final columns = ((width + space) / (least + space)).floor().clamp(
            1,
            7,
          );
          return Wrap(
            spacing: space,
            runSpacing: space,
            children: [
              for (var day = 1; day <= 28; day++)
                SizedBox(
                  // Rounded down, or the last one may not fit its line.
                  width: ((width - space * (columns - 1)) / columns)
                      .floorToDouble(),
                  child: _Choice(
                    label: '$day',
                    icon: null,
                    dense: true,
                    selected: day == selected,
                    onTap: () => onSelect(day),
                  ),
                ),
            ],
          );
        },
      ),
      Text(
        selected == 1
            ? 'Satu periode: tanggal 1 sampai akhir bulan.'
            : 'Satu periode: tanggal $selected sampai ${selected - 1} bulan '
                  'berikutnya.',
        style: Theme.of(context).textTheme.bodySmall
            ?.copyWith(color: artaColors.onSurfaceVariant),
      ),
    ],
  );
}

/// A day that can be left out, and taken away again.
class DayRow extends StatelessWidget {
  const DayRow(
    this.day, {
    super.key,
    required this.label,
    required this.empty,
    required this.first,
    required this.last,
    this.start,
    this.byYear = false,
    required this.onChanged,
  });

  final DateTime? day;
  final String label;

  /// Shown while there is no day.
  final String empty;
  final DateTime first;
  final DateTime last;

  /// Where the calendar opens without a day; today when null.
  final DateTime? start;

  /// Asks for the year first, for a day that is long ago.
  final bool byYear;
  final ValueChanged<DateTime?> onChanged;

  Future<void> _pick(BuildContext context) async {
    final from = day ?? start ?? DateUtils.dateOnly(DateTime.now());
    final picked = await showDatePicker(
      context: context,
      initialDate: from,
      // A day that was chosen earlier may be out of range by now.
      firstDate: from.isBefore(first) ? from : first,
      lastDate: last,
      helpText: label,
      initialDatePickerMode: byYear ? DatePickerMode.year : DatePickerMode.day,
    );
    if (picked != null) onChanged(picked);
  }

  @override
  Widget build(BuildContext context) => Panel(
    padding: EdgeInsets.zero,
    radius: 18,
    child: PanelRow(
      leading: const IconTile(Icons.event_rounded),
      title: day == null ? empty : formatDate(day!),
      subtitle: label,
      opensPage: day == null,
      trailing: day == null
          ? null
          : IconButton(
              tooltip: 'Hapus tanggal',
              onPressed: () => onChanged(null),
              icon: const Icon(Icons.close_rounded),
            ),
      onTap: () => _pick(context),
    ),
  );
}

/// A yes or no with its explanation; the whole line switches it.
class SwitchLine extends StatelessWidget {
  const SwitchLine({
    super.key,
    required this.title,
    required this.explanation,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final String explanation;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: InkWell(
      customBorder: smooth(16),
      onTap: () => onChanged(!value),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          spacing: 12,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 2,
                children: [
                  Text(title, style: Theme.of(context).textTheme.titleMedium),
                  Text(
                    explanation,
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: artaColors.onSurfaceVariant),
                  ),
                ],
              ),
            ),
            Switch(value: value, onChanged: onChanged),
          ],
        ),
      ),
    ),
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
            Text(value, style: text.titleMedium),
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
  Widget build(BuildContext context) => Panel(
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
  );
}
