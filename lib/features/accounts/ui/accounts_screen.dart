import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/adaptive_shell.dart';
import '../../../app/fields.dart';
import '../../../app/motion.dart';
import '../../../app/surfaces.dart';
import '../../../app/sync_widgets.dart';
import '../../../app/theme.dart';
import '../../../core/db/local_database.dart';
import '../../../core/sync/sync_view_model.dart';
import '../data/account.dart';
import '../state/accounts_view_model.dart';
import 'account_detail_screen.dart';
import 'account_form.dart';
import 'account_groups.dart';

bool _twoPanes(BuildContext context) =>
    MediaQuery.sizeOf(context).width >= twoPaneWidth;

/// The first one that is in use; what a wide screen shows beside the list.
String? _firstId(List<Account> accounts) {
  final active = accounts.where((a) => !a.archived);
  return active.where((a) => !a.isDebt).firstOrNull?.id ??
      active.firstOrNull?.id;
}

/// Keeps the list in view beside the detail on a wide screen.
class AccountsLayout extends ConsumerWidget {
  const AccountsLayout({
    super.key,
    required this.selectedId,
    required this.child,
  });

  final String? selectedId;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!_twoPanes(context)) return child;
    final accounts = ref.watch(accountsProvider).value ?? const [];
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: PrimaryScrollController.none(
            child: _AccountList(selectedId: selectedId ?? _firstId(accounts)),
          ),
        ),
        Expanded(child: child),
      ],
    );
  }
}

/// /dompet: the list, or on a wide screen the first wallet beside it.
class AccountsScreen extends ConsumerWidget {
  const AccountsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!_twoPanes(context)) return const _AccountList();
    final id = _firstId(ref.watch(accountsProvider).value ?? const []);
    return id == null ? const SizedBox.shrink() : AccountDetailScreen(id);
  }
}

class _AccountList extends ConsumerStatefulWidget {
  const _AccountList({this.selectedId});

  final String? selectedId;

  @override
  ConsumerState<_AccountList> createState() => _AccountListState();
}

class _AccountListState extends ConsumerState<_AccountList> {
  bool _showArchived = false;

  @override
  Widget build(BuildContext context) {
    final accounts = ref.watch(accountsProvider).value ?? const <Account>[];
    final active = [
      for (final a in accounts)
        if (!a.archived) a,
    ];
    final archived = [
      for (final a in accounts)
        if (a.archived) a,
    ];
    void open(Account account) => context.go('/dompet/${account.id}');
    final add = Pressable(
      child: FilledButton(
        onPressed: () => showAccountForm(context),
        child: const Text('Tambah dompet'),
      ),
    );
    return ArtaPage(
      title: 'Dompet',
      backTo: MediaQuery.sizeOf(context).width < wideWidth ? '/' : null,
      onRefresh: ref.read(syncProvider.notifier).sync,
      children: [
        const SyncStatus(),
        WhenReady(
          type: RowType.account,
          builder: (context) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: gap,
            children: [
              if (active.isEmpty)
                EmptyPanel(
                  icon: Icons.account_balance_wallet_rounded,
                  text:
                      'Catat tempat uang Anda berada: rekening, e-wallet, '
                      'tunai, juga utang bila ada.',
                  action: add,
                )
              else ...[
                AccountGroups(
                  accounts: active,
                  onOpen: open,
                  selectedId: widget.selectedId,
                ),
                add,
              ],
              if (archived.isNotEmpty)
                Panel(
                  padding: EdgeInsets.zero,
                  child: AnimatedSize(
                    duration: motion(context, 280),
                    curve: Curves.easeOutCubic,
                    alignment: Alignment.topCenter,
                    child: Column(
                      children: [
                        PanelRow(
                          leading: const IconTile(Icons.inventory_2_rounded),
                          title: 'Arsip',
                          subtitle: _showArchived
                              ? 'Ketuk untuk menutup'
                              : '${archived.length} dompet',
                          opensPage: false,
                          onTap: () =>
                              setState(() => _showArchived = !_showArchived),
                        ),
                        if (_showArchived)
                          for (final account in archived)
                            AccountRow(
                              account,
                              key: ValueKey(account.id),
                              selected: account.id == widget.selectedId,
                              onTap: () => open(account),
                            ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
