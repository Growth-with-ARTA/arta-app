import 'package:flutter/material.dart';

import '../../../app/fields.dart';
import '../../../app/motion.dart';
import '../../../app/surfaces.dart';
import '../../../app/sync_widgets.dart';
import '../../../app/theme.dart';
import '../../../core/format.dart';
import '../../../core/sync/local_store.dart';
import '../data/account.dart';

/// Money and debts in cards of their own: what is owed is never shown as
/// something one has.
class AccountGroups extends StatelessWidget {
  const AccountGroups({
    super.key,
    required this.accounts,
    required this.onOpen,
    this.selectedId,
  });

  final List<Account> accounts;
  final ValueChanged<Account> onOpen;
  final String? selectedId;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: gap,
    children: [
      for (final (label, items) in [
        ('Uang Anda', accounts.where((a) => !a.isDebt)),
        ('Utang', accounts.where((a) => a.isDebt)),
      ])
        if (items.isNotEmpty)
          Panel(
            padding: const EdgeInsets.only(top: 16, bottom: 6),
            child: AnimatedSize(
              duration: motion(context, 280),
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 4),
                    child: GroupLabel(label),
                  ),
                  for (final account in items)
                    AccountRow(
                      account,
                      key: ValueKey(account.id),
                      selected: account.id == selectedId,
                      onTap: () => onOpen(account),
                    ),
                ],
              ),
            ),
          ),
    ],
  );
}

class AccountRow extends StatelessWidget {
  const AccountRow(
    this.account, {
    super.key,
    required this.onTap,
    this.selected = false,
  });

  final Account account;
  final VoidCallback onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final mark = account.row.mark;
    final amount = formatRupiah(
      account.isDebt ? -account.balance : account.balance,
    );
    // Beside a long name there is no room for a large amount.
    final large = MediaQuery.textScalerOf(context).scale(10) > 14;
    return Semantics(
      selected: selected,
      child: ColoredBox(
        color: Colors.white.withValues(alpha: selected ? 0.10 : 0),
        child: PanelRow(
          leading: IconTile(
            mark == SyncMark.synced ? account.icon : markIcon(mark),
            color: account.row.hasProblem ? artaColors.secondary : null,
          ),
          title: account.name,
          subtitle: [
            if (large) amount,
            markLabel(mark) ?? account.debtType?.label ?? account.role.label,
          ].join('\n'),
          trailing: large
              ? null
              : ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 170),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      amount,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                ),
          onTap: onTap,
        ),
      ),
    );
  }
}
