import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/format.dart';
import '../../../core/row_type.dart';
import '../../../core/sync/local_row.dart';
import '../../../core/sync/row_actions.dart';
import '../../../core/sync/sync_view_model.dart';
import '../../../shared/amount_text.dart';
import '../../../shared/display.dart';
import '../../../shared/motion.dart';
import '../../../shared/page.dart';
import '../../../shared/surfaces.dart';
import '../../../shared/sync_widgets.dart';
import '../../../shared/theme.dart';
import '../../transactions/state/transactions_view_model.dart';
import '../data/account.dart';
import '../state/accounts_view_model.dart';
import 'account_form.dart';
import 'reconcile_sheet.dart';

class AccountDetailScreen extends ConsumerWidget {
  const AccountDetailScreen(this.id, {super.key});

  final String id;

  Future<void> _archive(
    BuildContext context,
    WidgetRef ref,
    Account account,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final actions = ref.read(rowActionsProvider);
    final archive = !account.archived;
    await actions.change(RowType.account, account.row, {'archived': archive});
    showMessage(
      messenger,
      archive ? '${account.name} diarsipkan.' : '${account.name} dipakai lagi.',
      onUndo: () => actions.changeLatest(RowType.account, account.id, {
        'archived': !archive,
      }),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final account = (ref.watch(accountsProvider).value ?? const <Account>[])
        .where((a) => a.id == id)
        .firstOrNull;
    final uncounted = ref.watch(uncountedProvider(id));
    return ArtaPage(
      title: account?.name ?? 'Dompet',
      amounts: !hasTwoPanes(context),
      backTo: hasTwoPanes(context) ? null : '/dompet',
      onRefresh: ref.read(syncProvider.notifier).sync,
      children: [
        if (account == null)
          WhenReady(
            type: RowType.account,
            builder: (_) => const EmptyPanel(
              icon: Icons.search_off_rounded,
              text: 'Dompet ini tidak ditemukan.',
            ),
          )
        else ...[
          if (account.row.hasProblem)
            ProblemPanel(
              type: RowType.account,
              row: account.row,
              facts: (row) => Account(row).facts,
            ),
          PanelColumns(
            children: [
              Panel(
                child: Column(
                  spacing: 6,
                  children: [
                    GroupLabel(account.isDebt ? 'Sisa utang' : 'Saldo'),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: AmountText(
                        formatRupiah(
                          account.isDebt ? -account.balance : account.balance,
                        ),
                        style: text.displaySmall,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: Wrap(
                        alignment: WrapAlignment.center,
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          InfoChip(icon: account.icon, label: account.about),
                          if (account.archived)
                            const InfoChip(
                              icon: Icons.inventory_2_rounded,
                              label: 'Diarsipkan',
                            ),
                          if (account.row.mark == SyncMark.waiting)
                            InfoChip(
                              icon: markIcon(SyncMark.waiting),
                              label: markLabel(SyncMark.waiting)!,
                            ),
                          if (uncounted > 0)
                            InfoChip(
                              icon: markIcon(SyncMark.waiting),
                              label: '$uncounted catatan belum dihitung',
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Panel(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 10,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final (label, value) in account.facts)
                      if (label != 'Nama' && label != 'Diarsipkan')
                        FactRow(label, value),
                    FactRow(
                      'Terakhir dicocokkan',
                      account.reconciledAt == null
                          ? 'Belum pernah'
                          : formatDate(account.reconciledAt!),
                    ),
                  ],
                ),
              ),
            ],
          ),
          PanelColumns(
            children: [
              Pressable(
                child: FilledButton(
                  // A problem has a white button of its own.
                  style: account.row.hasProblem ? quietButton : null,
                  onPressed: () => showReconcile(context, account),
                  child: const Text('Cocokkan saldo'),
                ),
              ),
              Pressable(
                child: FilledButton(
                  style: quietButton,
                  onPressed: () {
                    ref
                        .read(transactionFilterProvider.notifier)
                        .set(TransactionFilter(accountId: id));
                    context.go('/transaksi');
                  },
                  child: const Text('Lihat transaksi'),
                ),
              ),
              Pressable(
                child: FilledButton(
                  style: quietButton,
                  onPressed: () => showAccountForm(context, account),
                  child: const Text('Ubah'),
                ),
              ),
              Pressable(
                child: FilledButton(
                  style: quietButton,
                  onPressed: () => _archive(context, ref, account),
                  child: Text(account.archived ? 'Pakai lagi' : 'Arsipkan'),
                ),
              ),
            ],
          ),
          if (!account.archived)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text(
                'Dompet yang diarsipkan tidak tampil di Beranda, tetapi '
                'catatannya tetap ada.',
                style: text.bodySmall?.copyWith(
                  color: artaColors.onSurfaceVariant,
                ),
              ),
            ),
        ],
      ],
    );
  }
}
