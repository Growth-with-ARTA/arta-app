import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/format.dart';
import '../../../core/row_type.dart';
import '../../../core/sync/local_row.dart';
import '../../../core/sync/row_actions.dart';
import '../../../shared/amount_text.dart';
import '../../../shared/display.dart';
import '../../../shared/inputs.dart';
import '../../../shared/motion.dart';
import '../../../shared/surfaces.dart';
import '../../../shared/sync_widgets.dart';
import '../../../shared/theme.dart';
import '../../accounts/data/account.dart';
import '../../accounts/state/accounts_view_model.dart';
import '../../accounts/ui/account_form.dart';
import '../../overview/state/overview_view_model.dart';
import '../../profile/state/me_view_model.dart';
import '../../profile/ui/living_cost.dart';
import '../../transactions/ui/record_form.dart';
import '../data/goal.dart';
import '../state/goals_view_model.dart';
import 'emergency_form.dart';
import 'goal_form.dart';
import 'goal_section.dart';
import 'saves_rows.dart';

/// One goal: how far it is, and what can be done with it.
class GoalSheet extends ConsumerWidget {
  const GoalSheet(this.id, {super.key});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final goals = ref.watch(goalsProvider).value ?? const <Goal>[];
    final goal = goals.where((g) => g.id == id).firstOrNull;
    if (goal == null) return const Text('Tujuan ini tidak ditemukan.');
    final text = Theme.of(context).textTheme;
    final figures = goal.figures;
    final messenger = ScaffoldMessenger.of(context);
    final actions = ref.read(rowActionsProvider);
    void close() => Navigator.of(context).pop();

    /// Another sheet in place of this one.
    void next(void Function(BuildContext) open) {
      final host = Navigator.of(context, rootNavigator: true).context;
      close();
      open(host);
    }

    Future<void> putFirst() async {
      final order = ref.read(goalOrderProvider);
      close();
      try {
        await order.putFirst(id);
        showMessage(messenger, '${goal.name} didahulukan.');
      } on ApiException catch (error) {
        showMessage(messenger, error.message);
      }
    }

    Future<void> achieve() async {
      close();
      await actions.change(RowType.goal, goal.row, {'status': 'achieved'});
      showMessage(
        messenger,
        '${goal.name} tercapai.',
        onUndo: () =>
            actions.changeLatest(RowType.goal, id, {'status': 'active'}),
      );
    }

    final isActive = goal.status == GoalStatus.active;
    final isThere = isActive && (figures?.percent ?? 0) >= 100;
    // Only the server knows the order, so both have to be in it.
    final before = goals.takeWhile((g) => g.id != id);
    final canGoFirst =
        figures != null &&
        before.any((g) => g.priority == goal.priority && g.figures != null);
    // One white button: that of a problem, or else what is most likely next.
    final problem = goal.shown.hasProblem;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: gap,
      children: [
        Semantics(
          header: true,
          child: Text(goal.name, style: text.headlineSmall),
        ),
        ProblemPanel(
          type: RowType.goal,
          row: goal.row,
          facts: (row) => Goal(row, const [], null).facts,
          onDone: close,
        ),
        for (final entry in goal.entries)
          ProblemPanel(
            type: RowType.goalEntry,
            row: entry.row,
            facts: (row) => GoalEntry(row).facts,
            onDone: close,
          ),
        if (figures != null) GoalProgress(goal, figures),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (figures != null) ...[
              FactRow('Terkumpul', formatRupiah(figures.saved)),
              if (figures.target case final target? when goal.isEmergency)
                FactRow('Target', formatRupiah(target)),
            ],
            for (final (label, value) in goal.facts.skip(1))
              FactRow(label, value),
          ],
        ),
        if (goal.isEmergency)
          const _EmergencyBasis()
        else if (goal.entries.isNotEmpty)
          _Entries(goal.entries),
        if (isThere)
          Pressable(
            child: FilledButton(
              style: problem ? quietButton : null,
              onPressed: achieve,
              child: const Text('Tandai tercapai'),
            ),
          ),
        if (!goal.isEmergency && goal.status != GoalStatus.archived) ...[
          Pressable(
            child: FilledButton(
              style: problem || isThere ? quietButton : null,
              onPressed: () => next((host) => _showMoney(host, goal, false)),
              child: const Text('Tambah uang'),
            ),
          ),
          Pressable(
            child: FilledButton(
              style: quietButton,
              onPressed: () => next((host) => _showMoney(host, goal, true)),
              child: const Text('Pakai uangnya'),
            ),
          ),
        ],
        if (canGoFirst)
          Pressable(
            child: FilledButton(
              style: quietButton,
              onPressed: putFirst,
              child: const Text('Dahulukan'),
            ),
          ),
        Pressable(
          child: FilledButton(
            style: quietButton,
            onPressed: () => next(
              (host) => goal.isEmergency
                  ? showEmergencyForm(host, goal)
                  : showGoalForm(host, goal),
            ),
            child: const Text('Ubah'),
          ),
        ),
      ],
    );
  }
}

/// Where the numbers of the emergency fund come from.
class _EmergencyBasis extends ConsumerWidget {
  const _EmergencyBasis();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final fund = ref.watch(overviewProvider)?.emergency;
    final hasWallet = (ref.watch(accountsProvider).value ?? const <Account>[])
        .any((a) => a.role == AccountRole.emergency && !a.archived);
    final asksCost =
        fund != null &&
        fund.average == null &&
        !fund.isIncome &&
        ref.watch(meProvider)?.livingCost == null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: gap,
      children: [
        for (final line in [
          if (fund != null)
            switch (fund.average) {
              null when asksCost =>
                'Target belum bisa dihitung. Isi biaya hidup sebulan dulu.',
              null =>
                'Target belum bisa dihitung. ARTA butuh satu periode yang '
                    'sudah berakhir, dengan '
                    '${fund.isIncome ? 'pendapatan' : 'kebutuhan'} yang '
                    'tercatat.',
              final average =>
                '${fund.multiplier} kali ${fund.basis} '
                    '${formatRupiah(average)} per periode.'
                    '${fund.isPartial ? ' Data belum lengkap, baru '
                              '${fund.periods} dari 3 periode.' : ''}',
            },
          'Yang terkumpul dibaca dari saldo dompet dana darurat. Rp10 juta '
              'pertama dihitung untuk tangga 1; sisanya dana darurat.',
        ])
          AmountText(
            line,
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: artaColors.onSurfaceVariant),
          ),
        if (asksCost)
          Pressable(
            child: FilledButton(
              style: quietButton,
              onPressed: () => showLivingCost(context),
              child: const Text('Isi biaya hidup'),
            ),
          ),
        if (!hasWallet)
          Pressable(
            child: FilledButton(
              onPressed: () {
                final host = Navigator.of(context, rootNavigator: true).context;
                Navigator.of(context).pop();
                showAccountForm(host, null, AccountRole.emergency);
              },
              child: const Text('Buat dompet dana darurat'),
            ),
          ),
      ],
    );
  }
}

class _Entries extends ConsumerWidget {
  const _Entries(this.entries);

  final List<GoalEntry> entries;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final messenger = ScaffoldMessenger.of(context);
    final actions = ref.read(rowActionsProvider);
    Future<void> delete(GoalEntry entry) async {
      await actions.change(RowType.goalEntry, entry.row, {'deleted': true});
      showMessage(
        messenger,
        entry.transactionId == null
            ? 'Catatan tujuan dihapus.'
            : 'Lepas dari tujuan. Transaksinya tetap ada.',
        onUndo: () => actions.changeLatest(RowType.goalEntry, entry.id, {
          'deleted': false,
        }),
      );
    }

    return PanelGroup(
      'Riwayat',
      children: [
        for (final entry in entries)
          PanelRow(
            key: ValueKey(entry.id),
            leading: IconTile(
              entry.row.mark != SyncMark.synced
                  ? markIcon(entry.row.mark)
                  : entry.amount < 0
                  ? Icons.north_east_rounded
                  : Icons.south_west_rounded,
            ),
            title: entry.signedAmount,
            subtitle:
                '${markLabel(entry.row.mark) ?? entry.about} · '
                '${formatDate(entry.day)}',
            trailing: IconButton(
              tooltip: spoken('Hapus ${entry.signedAmount}'),
              onPressed: () => delete(entry),
              icon: const Icon(Icons.close_rounded),
            ),
          ),
      ],
    );
  }
}

Future<void> _showMoney(BuildContext context, Goal goal, bool take) =>
    showArtaSheet<void>(context, (_) => _GoalMoney(goal, take: take));

/// Puts money aside for a goal or takes it out, with or without moving it.
class _GoalMoney extends ConsumerStatefulWidget {
  const _GoalMoney(this.goal, {required this.take});

  final Goal goal;
  final bool take;

  @override
  ConsumerState<_GoalMoney> createState() => _GoalMoneyState();
}

class _GoalMoneyState extends ConsumerState<_GoalMoney> with SavesRows {
  final _form = GlobalKey<FormState>();
  final _amount = TextEditingController();

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  void _setAside() {
    if (!_form.currentState!.validate()) return;
    final amount = MoneyField.amountOf(_amount);
    final actions = ref.read(rowActionsProvider);
    String? added;
    save(
      (_) async => added = await actions.add(RowType.goalEntry, {
        'goal_id': widget.goal.id,
        'amount': widget.take ? -amount : amount,
        'occurred_on': apiDate(DateTime.now()),
      }),
      '${formatRupiah(amount)} '
      '${widget.take ? 'diambil dari' : 'disisihkan untuk'} '
      '${widget.goal.name}.',
      onUndo: () =>
          actions.changeLatest(RowType.goalEntry, added!, {'deleted': true}),
    );
  }

  void _move() {
    final host = Navigator.of(context, rootNavigator: true).context;
    final amount = MoneyField.amountOf(_amount);
    Navigator.of(context).pop();
    showGoalTransaction(
      host,
      (id: widget.goal.id, name: widget.goal.name),
      take: widget.take,
      amount: amount,
    );
  }

  @override
  Widget build(BuildContext context) {
    final take = widget.take;
    final text = Theme.of(context).textTheme;
    return Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 16,
        children: [
          Semantics(
            header: true,
            child: Text(
              take
                  ? 'Pakai uang ${widget.goal.name}'
                  : 'Tambah uang untuk ${widget.goal.name}',
              style: text.headlineSmall,
            ),
          ),
          MoneyField(
            controller: _amount,
            label: 'Nominal',
            main: true,
            validator: (_) =>
                MoneyField.amountOf(_amount) == 0 ? 'Isi nominalnya.' : null,
          ),
          Pressable(
            child: FilledButton(
              onPressed: busy ? null : _move,
              child: Text(take ? 'Catat transaksinya' : 'Pindahkan uang'),
            ),
          ),
          Pressable(
            child: FilledButton(
              style: quietButton,
              onPressed: busy ? null : _setAside,
              child: Text(take ? 'Ambil saja' : 'Sisihkan saja'),
            ),
          ),
          Text(
            take
                ? 'Mencatat transaksi mengurangi saldo dompet dan tujuan ini '
                      'sekaligus. "Ambil saja" hanya mengubah tujuan ini.'
                : 'Memindahkan uang mencatat transfer ke dompet lain. '
                      '"Sisihkan saja" bila uangnya tetap di dompet yang sama.',
            style: text.bodySmall?.copyWith(color: artaColors.onSurfaceVariant),
            textAlign: prose(context),
          ),
        ],
      ),
    );
  }
}
