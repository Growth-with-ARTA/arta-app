import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/format.dart';
import '../../../core/row_type.dart';
import '../../../core/session/session_view_model.dart';
import '../../../core/sync/sync_view_model.dart';
import '../../../shared/display.dart';
import '../../../shared/motion.dart';
import '../../../shared/page.dart';
import '../../../shared/surfaces.dart';
import '../../../shared/sync_widgets.dart';
import '../../../shared/theme.dart';
import '../../accounts/data/account.dart';
import '../../accounts/state/accounts_view_model.dart';
import '../../accounts/ui/account_form.dart';
import '../../accounts/ui/account_groups.dart';
import '../../insights/state/allocation_view_model.dart';
import '../../overview/state/overview_view_model.dart';
import '../../payday/state/payday_view_model.dart';
import '../../plan/ui/due_panel.dart';
import '../../profile/data/profile_repository.dart';
import '../../profile/state/me_view_model.dart';
import 'home_card.dart';
import 'market_panel.dart';
import 'overview_panels.dart';

/// What the user has, where it went, and the wallets it is in.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(sessionProvider.select((s) => s.user));
    final me = ref.watch(meProvider);
    final name = me?.displayName ?? user?.displayName;
    final prices = ref.watch(overviewProvider.select((o) => o?.market));
    final accounts = [
      for (final a in ref.watch(accountsProvider).value ?? const <Account>[])
        if (!a.archived) a,
    ];
    return ArtaPage(
      header: HomeCard(
        name: name,
        greeting: me?.greeting ?? (name == null ? 'Halo' : greet(name)),
        hasWallet: accounts.isNotEmpty,
      ),
      onRefresh: ref.read(syncProvider.notifier).sync,
      children: [
        WhenReady(
          type: RowType.account,
          builder: (context) {
            final manage = Pressable(
              child: FilledButton(
                style: quietButton,
                onPressed: () => context.go('/dompet'),
                child: const Text('Kelola dompet'),
              ),
            );
            if (accounts.isEmpty) {
              return PanelColumns(
                children: [
                  EmptyPanel(
                    icon: Icons.account_balance_wallet_rounded,
                    text:
                        'Belum ada dompet. Mulai dengan rekening atau e-wallet '
                        'yang paling sering Anda pakai.',
                    action: Pressable(
                      child: FilledButton(
                        onPressed: () => showAccountForm(context),
                        child: const Text('Tambah dompet'),
                      ),
                    ),
                  ),
                  manage,
                ],
              );
            }
            final ready = ref.watch(currentAllocationProvider);
            final hasShare =
                ready?.plan?.income.arrived == true &&
                (ready?.plan?.movable?.suggested ?? 0) > 0;
            return PanelColumns(
              two: [0, if (prices != null) 1, 1],
              children: [
                DuePanel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: gap,
                    children: [
                      if (hasShare) _ReadyToShare(ready!),
                      OverviewPanels(accounts: accounts),
                    ],
                  ),
                ),
                if (prices != null) MarketPanel(prices),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: gap,
                  children: [
                    AccountGroups(
                      accounts: accounts,
                      onOpen: (account) => context.go('/dompet/${account.id}'),
                    ),
                    manage,
                  ],
                ),
              ],
            );
          },
        ),
      ],
    );
  }
}

/// The salary is there and part of it can still be put aside. Gone once that is
/// done.
class _ReadyToShare extends ConsumerWidget {
  const _ReadyToShare(this.allocation);

  final Allocation allocation;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final payday = ref.watch(paydayProvider(null));
    final amount = formatRupiah(payday.amount);
    return Panel(
      padding: EdgeInsets.zero,
      child: PanelRow(
        leading: const IconTile(Icons.call_split_rounded),
        title: 'Gaji ${monthOf(allocation.start) ?? 'periode ini'} siap dibagi',
        subtitle: switch (payday.line) {
          final line? when line.kind == AllocationKind.debt =>
            '${line.needed - line.paid > payday.amount ? 'Bayar' : 'Lunasi'} '
                '${payday.to?.name ?? 'utang'} $amount dulu',
          _? => 'Sisihkan $amount dulu',
          null =>
            'Bisa dipindahkan '
                '${formatRupiah(allocation.plan!.movable!.suggested)}',
        },
        onTap: () => context.go('/wawasan/rencana-alokasi'),
      ),
    );
  }
}
