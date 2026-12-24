import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/format.dart';
import '../../../shared/display.dart';
import '../../../shared/motion.dart';
import '../../../shared/surfaces.dart';
import '../../../shared/sync_widgets.dart';
import '../../../shared/theme.dart';
import '../../overview/data/overview.dart';
import '../data/goal.dart';
import '../state/goals_view_model.dart';
import 'emergency_form.dart';
import 'goal_form.dart';
import 'goal_sheet.dart';

/// What the user saves for, the most important first.
class GoalSection extends ConsumerStatefulWidget {
  const GoalSection({super.key});

  @override
  ConsumerState<GoalSection> createState() => _GoalSectionState();
}

class _GoalSectionState extends ConsumerState<GoalSection> {
  bool _showArchived = false;

  @override
  Widget build(BuildContext context) {
    final goals = ref.watch(goalsProvider).value ?? const <Goal>[];
    final open = [
      for (final g in goals)
        if (g.status != GoalStatus.archived) g,
    ];
    final archived = [
      for (final g in goals)
        if (g.status == GoalStatus.archived) g,
    ];
    final hasFund = open.any((g) => g.isEmergency);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: gap,
      children: [
        if (open.isEmpty)
          EmptyPanel(
            icon: Icons.flag_rounded,
            text:
                'Tulis yang ingin Anda capai dan lihat sudah sejauh mana. '
                'Dana darurat bisa jadi yang pertama.',
            action: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: gap,
              children: [
                Pressable(
                  child: FilledButton(
                    onPressed: () => showEmergencyForm(context),
                    child: const Text('Siapkan dana darurat'),
                  ),
                ),
                Pressable(
                  child: FilledButton(
                    style: quietButton,
                    onPressed: () => showGoalForm(context),
                    child: const Text('Tambah tujuan'),
                  ),
                ),
              ],
            ),
          )
        else
          PanelGroup(
            'Tujuan',
            children: [
              for (final g in open) _GoalRow(g, key: ValueKey(g.id)),
              if (!hasFund)
                PanelRow(
                  leading: const IconTile(Icons.health_and_safety_rounded),
                  title: 'Siapkan dana darurat',
                  opensPage: false,
                  onTap: () => showEmergencyForm(context),
                ),
              PanelRow(
                leading: const IconTile(Icons.add_rounded),
                title: 'Tambah tujuan',
                opensPage: false,
                onTap: () => showGoalForm(context),
              ),
            ],
          ),
        if (archived.isNotEmpty)
          Panel(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                PanelRow(
                  leading: const IconTile(Icons.inventory_2_rounded),
                  title: 'Arsip tujuan',
                  subtitle: _showArchived
                      ? 'Ketuk untuk menutup'
                      : '${archived.length} tujuan',
                  opensPage: false,
                  onTap: () => setState(() => _showArchived = !_showArchived),
                ),
                if (_showArchived)
                  for (final g in archived) _GoalRow(g, key: ValueKey(g.id)),
              ],
            ),
          ),
      ],
    );
  }
}

class _GoalRow extends StatelessWidget {
  const _GoalRow(this.goal, {super.key});

  final Goal goal;

  @override
  Widget build(BuildContext context) {
    final figures = goal.figures;
    final percent = figures?.percent;
    return MoneyRow(
      row: goal.shown,
      icon: goal.kind.icon,
      title: goal.name,
      about: [
        goal.priority.label,
        if (figures != null)
          figures.target == null
              ? 'Terkumpul ${formatRupiah(figures.saved)}'
              : '${formatRupiah(figures.saved)} dari '
                    '${formatRupiah(figures.target!)}',
      ].join(' · '),
      amount: percent == null ? '' : '$percent%',
      below: figures == null ? null : GoalProgress(goal, figures),
      onTap: () => showArtaSheet<void>(context, (_) => GoalSheet(goal.id)),
    );
  }
}

/// The bar, and what is next in words.
class GoalProgress extends StatelessWidget {
  const GoalProgress(this.goal, this.figures, {super.key});

  final Goal goal;
  final GoalFigures figures;

  @override
  Widget build(BuildContext context) {
    final line = switch (figures) {
      _ when goal.status != GoalStatus.active => (
        goal.status.icon,
        goal.status.label,
      ),
      GoalFigures(target: null) => (
        Icons.hourglass_empty_rounded,
        'Target belum bisa dihitung',
      ),
      GoalFigures(percent: final p?) when p >= 100 => (
        GoalStatus.achieved.icon,
        'Sudah terkumpul',
      ),
      GoalFigures(periodsLeft: 0) => (
        Icons.event_busy_rounded,
        'Tenggatnya sudah lewat',
      ),
      GoalFigures(perPeriod: final each?) => (
        Icons.event_rounded,
        'Estimasi ${formatRupiah(each)} per periode sampai '
            '${formatDate(goal.deadline!)}',
      ),
      _ => null,
    };
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 6,
        children: [
          if (figures.percent case final percent?)
            ShareBar(
              percent,
              color: percent >= 100 ? artaColors.tertiary : null,
            ),
          if (line case (final icon, final text)) IconLine(icon, text),
        ],
      ),
    );
  }
}
