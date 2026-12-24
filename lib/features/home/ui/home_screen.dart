import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../app/adaptive_shell.dart';
import '../../../app/fields.dart';
import '../../../app/motion.dart';
import '../../../app/surfaces.dart';
import '../../../app/sync_widgets.dart';
import '../../../app/theme.dart';
import '../../../core/db/local_database.dart';
import '../../../core/sync/sync_view_model.dart';
import '../../account/state/me_view_model.dart';
import '../../accounts/data/account.dart';
import '../../accounts/state/accounts_view_model.dart';
import '../../accounts/ui/account_form.dart';
import '../../accounts/ui/account_groups.dart';
import '../../auth/state/session_view_model.dart';
import 'overview_panels.dart';

/// What the user has, where it went, and the wallets it is in.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(sessionProvider.select((s) => s.user));
    final name = ref.watch(meProvider)?.displayName ?? user?.displayName;
    final accounts = [
      for (final a in ref.watch(accountsProvider).value ?? const <Account>[])
        if (!a.archived) a,
    ];
    return ArtaPage(
      eyebrow: DateFormat('EEEE, d MMMM', 'id_ID').format(DateTime.now()),
      title: name == null ? 'Halo' : 'Halo, $name',
      action: IconButton(
        tooltip: 'Akun',
        // No room around it, or it would miss the edge of the card.
        padding: EdgeInsets.zero,
        onPressed: () => context.go('/akun'),
        icon: Avatar(name ?? '', size: 48),
      ),
      onRefresh: ref.read(syncProvider.notifier).sync,
      status: const SyncStatus(),
      children: [
        WhenReady(
          type: RowType.account,
          builder: (context) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: gap,
            children: [
              if (accounts.isEmpty)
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
                )
              else ...[
                OverviewPanels(accounts: accounts),
                AccountGroups(
                  accounts: accounts,
                  onOpen: (account) => context.go('/dompet/${account.id}'),
                ),
              ],
              Pressable(
                child: FilledButton(
                  style: quietButton,
                  onPressed: () => context.go('/dompet'),
                  child: const Text('Kelola dompet'),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
