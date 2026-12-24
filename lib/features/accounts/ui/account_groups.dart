import 'package:flutter/material.dart';

import '../../../core/format.dart';
import '../../../shared/display.dart';
import '../../../shared/motion.dart';
import '../../../shared/surfaces.dart';
import '../../../shared/sync_widgets.dart';
import '../../../shared/theme.dart';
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
  Widget build(BuildContext context) => MoneyRow(
    row: account.row,
    icon: account.icon,
    title: account.name,
    about: account.debtType?.label ?? account.role.label,
    amount: formatRupiah(account.isDebt ? -account.balance : account.balance),
    selected: selected,
    onTap: onTap,
  );
}
