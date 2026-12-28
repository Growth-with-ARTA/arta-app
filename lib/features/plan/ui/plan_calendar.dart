import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/format.dart';
import '../../../core/sync/local_row.dart';
import '../../../shared/display.dart';
import '../../../shared/surfaces.dart';
import '../../../shared/sync_widgets.dart';
import '../../../shared/theme.dart';
import '../../transactions/data/recurring.dart';
import '../../transactions/state/transactions_view_model.dart';
import '../data/goal.dart';
import '../state/goals_view_model.dart';
import '../state/recurring_view_model.dart';
import 'goal_sheet.dart';
import 'occurrence_sheet.dart';

/// A month with what comes round and which goals end in it. A day opens below.
class PlanCalendar extends ConsumerStatefulWidget {
  const PlanCalendar({super.key, required this.onOpen});

  /// Opens a rule that is not due yet.
  final ValueChanged<Recurring> onOpen;

  @override
  ConsumerState<PlanCalendar> createState() => _PlanCalendarState();
}

class _PlanCalendarState extends ConsumerState<PlanCalendar> {
  late DateTime _day = DateUtils.dateOnly(DateTime.now());

  void _move(int months) {
    final today = DateUtils.dateOnly(DateTime.now());
    final month = DateTime(_day.year, _day.month + months);
    setState(() => _day = DateUtils.isSameMonth(month, today) ? today : month);
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final month = DateTime(_day.year, _day.month);
    final rules = {
      for (final r in ref.watch(recurringProvider).value ?? const <Recurring>[])
        if (!r.deleted) r.id: r,
    };
    final known = ref.watch(dueDaysProvider(month));
    final due = <DateTime, List<Recurring>>{};
    void add(Recurring rule, DateTime day) {
      final rules = due[DateUtils.dateOnly(day)] ??= [];
      if (DateUtils.isSameMonth(day, month) && !rules.contains(rule)) {
        rules.add(rule);
      }
    }

    // The next date is on this device, also offline and before a new rule is
    // sent. The dates after it come from the server.
    for (final rule in rules.values) {
      add(rule, rule.nextDue);
    }
    for (final item in known.value ?? const <DueDay>[]) {
      final rule = rules[item.recurringId];
      if (rule != null && rule.row.mark == SyncMark.synced) add(rule, item.day);
    }
    final ending = <DateTime, List<Goal>>{};
    for (final goal in ref.watch(goalsProvider).value ?? const <Goal>[]) {
      if (goal.deadline case final day? when goal.status == GoalStatus.active) {
        (ending[DateUtils.dateOnly(day)] ??= []).add(goal);
      }
    }
    final text = Theme.of(context).textTheme;
    final quiet = text.bodySmall?.copyWith(color: artaColors.onSurfaceVariant);
    final names = ref.watch(namesProvider);
    final today = [...?due[_day]];
    final goals = [...?ending[_day]];

    return Panel(
      padding: const EdgeInsets.only(top: 12, bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 20, right: 8),
            child: Row(
              children: [
                Expanded(
                  child: Semantics(
                    // On its own, or the texts below the days join it.
                    container: true,
                    header: true,
                    liveRegion: true,
                    child: Text(
                      DateFormat('MMMM yyyy', 'id_ID').format(month),
                      style: text.titleMedium,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Bulan sebelumnya',
                  onPressed: () => _move(-1),
                  icon: const Icon(Icons.chevron_left_rounded),
                ),
                IconButton(
                  tooltip: 'Bulan berikutnya',
                  onPressed: () => _move(1),
                  icon: const Icon(Icons.chevron_right_rounded),
                ),
              ],
            ),
          ),
          Padding(
            // Seven days across a small phone need every pixel.
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: _Month(
              month: month,
              selected: _day,
              today: DateUtils.dateOnly(now),
              count: (day) =>
                  (due[day]?.length ?? 0) + (ending[day]?.length ?? 0),
              onSelect: (day) => setState(() => _day = day),
            ),
          ),
          if (known.hasError && !known.isLoading)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
              child: Semantics(
                container: true,
                child: Text(
                  'Sedang tidak tersambung, jadi hanya jatuh tempo terdekat yang '
                  'terlihat.',
                  style: quiet,
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
            child: GroupLabel(formatDay(_day, today: now)),
          ),
          if (today.isEmpty && goals.isEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
              child: Semantics(
                container: true,
                child: Text(
                  'Tidak ada jatuh tempo atau tenggat tujuan.',
                  style: quiet,
                ),
              ),
            ),
          for (final r in today)
            MoneyRow(
              key: ValueKey(r.id),
              row: r.row,
              icon: names.icon(r),
              title: names.title(r),
              about: r.rhythmLabel,
              amount: r.signedAmount,
              onTap: () =>
                  r.isDue(now) &&
                      !r.row.hasProblem &&
                      DateUtils.isSameDay(r.nextDue, _day)
                  ? showOccurrence(context, r)
                  : widget.onOpen(r),
            ),
          for (final goal in goals)
            PanelRow(
              key: ValueKey(goal.id),
              leading: IconTile(goal.kind.icon),
              title: goal.name,
              subtitle: 'Tenggat tujuan',
              onTap: () =>
                  showArtaSheet<void>(context, (_) => GoalSheet(goal.id)),
            ),
        ],
      ),
    );
  }
}

/// The days of a month from Monday to Sunday.
class _Month extends StatelessWidget {
  const _Month({
    required this.month,
    required this.selected,
    required this.today,
    required this.count,
    required this.onSelect,
  });

  final DateTime month;
  final DateTime selected;
  final DateTime today;

  /// How much happens on a day.
  final int Function(DateTime day) count;
  final ValueChanged<DateTime> onSelect;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.labelMedium
        ?.copyWith(color: artaColors.onSurfaceVariant);
    final days = DateUtils.getDaysInMonth(month.year, month.month);
    final before = month.weekday - 1;
    return Column(
      children: [
        ExcludeSemantics(
          child: Row(
            children: [
              for (final name in const [
                'Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min', //
              ])
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(name, style: style),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        for (var first = 1 - before; first <= days; first += 7)
          Row(
            children: [
              for (var number = first; number < first + 7; number++)
                Expanded(
                  child: number < 1 || number > days
                      ? const SizedBox.shrink()
                      : _cell(
                          context,
                          DateTime(month.year, month.month, number),
                        ),
                ),
            ],
          ),
      ],
    );
  }

  Widget _cell(BuildContext context, DateTime day) {
    final isSelected = day == selected;
    final events = count(day);
    return Semantics(
      button: true,
      selected: isSelected,
      label:
          '${formatDate(day)}${day == today ? ', hari ini' : ''}'
          '${events == 0 ? '' : ', $events rencana'}',
      excludeSemantics: true,
      onTap: () => onSelect(day),
      child: InkWell(
        customBorder: smooth(14),
        onTap: () => onSelect(day),
        child: Container(
          constraints: const BoxConstraints(minHeight: 48),
          alignment: Alignment.center,
          margin: const EdgeInsets.all(1),
          decoration: ShapeDecoration(
            color: Colors.white.withValues(alpha: isSelected ? 0.16 : 0),
            shape: smooth(14).copyWith(
              side: day == today
                  ? BorderSide(color: Colors.white.withValues(alpha: 0.4))
                  : BorderSide.none,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: 4,
            children: [
              Text(
                '${day.day}',
                maxLines: 1,
                softWrap: false,
                // Seven of them share a line.
                textScaler: MediaQuery.textScalerOf(context)
                    .clamp(maxScaleFactor: 1.4),
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: events > 0 || isSelected || day == today
                      ? artaColors.onSurface
                      : artaColors.onSurfaceVariant,
                ),
              ),
              Container(
                width: events > 1 ? 14 : 5,
                height: 5,
                decoration: ShapeDecoration(
                  color: events > 0 ? artaColors.onSurface : Colors.transparent,
                  shape: const StadiumBorder(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
