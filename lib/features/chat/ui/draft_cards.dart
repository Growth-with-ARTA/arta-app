import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/format.dart';
import '../../../core/row_type.dart';
import '../../../core/sync/local_store.dart';
import '../../../core/sync/row_actions.dart';
import '../../../shared/display.dart';
import '../../../shared/motion.dart';
import '../../../shared/surfaces.dart';
import '../../accounts/state/accounts_view_model.dart';
import '../../categories/state/categories_view_model.dart';
import '../../payday/state/payday_view_model.dart';
import '../../payday/ui/late_salary_sheet.dart';
import '../../transactions/data/prepared_transaction.dart';
import '../../transactions/data/transaction.dart';
import '../../transactions/state/transaction_draft.dart';
import '../../transactions/state/transactions_view_model.dart';
import '../../transactions/ui/record_form.dart';

/// The transactions that an answer prepared. They only count once the user
/// saves them; what is complete goes in with one tap.
class DraftCards extends ConsumerStatefulWidget {
  const DraftCards(this.drafts, {super.key, required this.replaced});

  final List<PreparedTransaction> drafts;

  /// The ids that a later answer has again.
  final Set<String> replaced;

  @override
  ConsumerState<DraftCards> createState() => _DraftCardsState();
}

class _DraftCardsState extends ConsumerState<DraftCards> {
  bool _busy = false;

  Future<void> _save(List<PreparedTransaction> drafts) async {
    if (_busy) return;
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    final actions = ref.read(rowActionsProvider);
    final saved = <String>[];
    final paydays = ref.read(paydaysProvider);
    final incomes = <(String, TransactionDraft)>[];
    try {
      for (final draft in drafts) {
        final fields = TransactionDraft.of(draft, DateTime.now());
        saved.add(
          await actions.add(
            RowType.transaction,
            fields.fields(isNew: true),
            id: draft.id,
          ),
        );
        if (draft.type == TransactionType.income) {
          incomes.add((saved.last, fields));
        }
      }
      HapticFeedback.mediumImpact();
    } catch (_) {
      // What did go in shows as saved.
      showMessage(messenger, 'Belum semuanya tersimpan. Coba lagi.');
      return;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
    showMessage(
      messenger,
      drafts.length == 1
          ? '${drafts.single.type.label} '
                '${formatRupiah(drafts.single.amount!)} tersimpan.'
          : '${drafts.length} transaksi tersimpan.',
      onUndo: () async {
        for (final id in saved) {
          await actions.changeLatest(RowType.transaction, id, {
            'deleted': true,
          });
        }
      },
    );
    for (final (id, income) in incomes) {
      if (!mounted) return;
      await afterIncome(
        context,
        paydays,
        id: id,
        accountId: income.accountId!,
        categoryId: income.categoryId,
        day: income.at,
        amount: income.net,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    // With what was undone, which transactionsProvider leaves out.
    final rows = ref.watch(localRowsProvider(RowType.transaction)).value;
    final accounts = ref.watch(accountsProvider).value ?? const [];
    final categories = ref.watch(categoriesProvider).value ?? const [];
    final recorded = {
      for (final draft in widget.drafts)
        draft.id: switch (rows?.where((r) => r.id == draft.id).firstOrNull) {
          final row? => Transaction(row),
          _ => null,
        },
    };
    // Until the rows are here it may have been saved already.
    final ready = [
      if (rows != null)
        for (final draft in widget.drafts)
          if (!widget.replaced.contains(draft.id) &&
              (recorded[draft.id]?.deleted ?? true) &&
              // A type stays, also after undoing.
              (recorded[draft.id]?.type ?? draft.type) == draft.type &&
              TransactionDraft.of(
                draft,
                DateTime.now(),
              ).isReady(accounts, categories))
            draft,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final draft in widget.drafts) ...[
          const Divider(height: 17),
          if (widget.replaced.contains(draft.id))
            const IconLine(
              Icons.edit_note_rounded,
              'Draf ini diganti yang di bawah.',
            )
          else
            _Draft(
              draft,
              recorded: recorded[draft.id],
              onSave: !_busy && ready.contains(draft)
                  ? () => unawaited(_save([draft]))
                  : null,
              isReady: ready.contains(draft),
              isMain: ready.length < 2,
              canOpen: rows != null && !_busy,
            ),
        ],
        if (ready.length > 1) ...[
          const Divider(height: 25),
          Pressable(
            child: FilledButton(
              onPressed: _busy ? null : () => unawaited(_save(ready)),
              child: Text(
                ready.length == widget.drafts.length
                    ? 'Simpan semua'
                    : 'Simpan ${ready.length} yang lengkap',
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// One of them, or what became of it.
class _Draft extends ConsumerWidget {
  const _Draft(
    this.draft, {
    required this.recorded,
    required this.onSave,
    required this.isReady,
    required this.isMain,
    required this.canOpen,
  });

  final PreparedTransaction draft;

  /// Also when that was undone.
  final Transaction? recorded;
  final VoidCallback? onSave;

  /// Whether nothing is left to fill in.
  final bool isReady;

  /// Whether no other button matters more.
  final bool isMain;
  final bool canOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final names = ref.watch(namesProvider);
    final saved = recorded?.deleted ?? true ? null : recorded;
    const missing = 'Belum diisi';
    String usual(String field, String value) =>
        draft.suggested.contains(field) ? '$value (biasanya)' : value;
    final account = draft.accountId == null
        ? missing
        : usual('account', names.account(draft.accountId));
    final facts = saved != null
        ? names.facts(saved)
        : [
            (
              draft.type.label,
              draft.amount == null ? missing : formatRupiah(draft.amount!),
            ),
            if (draft.fee > 0)
              (names.feeLabel(draft.toAccountId), formatRupiah(draft.fee)),
            if (draft.type == TransactionType.transfer) ...[
              ('Dari', account),
              (
                'Ke',
                draft.toAccountId == null
                    ? missing
                    : names.account(draft.toAccountId),
              ),
            ] else ...[
              (
                'Kategori',
                draft.categoryId == null
                    ? missing
                    : usual('category', names.category(draft.categoryId)),
              ),
              ('Dompet', account),
            ],
            ('Tanggal', formatDate(draft.day)),
            if (draft.merchant.isNotEmpty) ('Tempat', draft.merchant),
            if (draft.note.isNotEmpty) ('Catatan', draft.note),
          ];
    void edit() =>
        unawaited(showPreparedForm(context, draft, only: recorded?.type));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        IconLine(
          saved == null
              ? Icons.edit_note_rounded
              : Icons.check_circle_outline_rounded,
          saved == null ? 'Draf, belum tersimpan' : 'Tersimpan di Transaksi',
        ),
        for (final (label, value) in facts) FactRow(label, value),
        const SizedBox(height: 8),
        if (saved != null)
          Pressable(
            child: FilledButton(
              style: quietButton,
              onPressed: () => context.go('/transaksi/${saved.id}'),
              child: const Text('Buka transaksi'),
            ),
          )
        else if (isReady)
          Row(
            spacing: 8,
            children: [
              Expanded(
                child: Pressable(
                  child: FilledButton(
                    style: quietButton,
                    onPressed: canOpen ? edit : null,
                    child: const Text('Ubah'),
                  ),
                ),
              ),
              Expanded(
                child: Pressable(
                  child: FilledButton(
                    style: isMain ? null : quietButton,
                    onPressed: onSave,
                    child: const Text('Simpan'),
                  ),
                ),
              ),
            ],
          )
        else
          Pressable(
            child: FilledButton(
              style: isMain ? null : quietButton,
              onPressed: canOpen ? edit : null,
              child: const Text('Periksa dan simpan'),
            ),
          ),
      ],
    );
  }
}
