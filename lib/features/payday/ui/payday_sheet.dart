import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/format.dart';
import '../../../core/row_type.dart';
import '../../../core/sync/row_actions.dart';
import '../../../shared/amount_text.dart';
import '../../../shared/display.dart';
import '../../../shared/inputs.dart';
import '../../../shared/motion.dart';
import '../../../shared/surfaces.dart';
import '../../../shared/theme.dart';
import '../../accounts/data/account.dart';
import '../../accounts/state/accounts_view_model.dart';
import '../../transactions/ui/picker_row.dart';
import '../state/payday_view_model.dart';

/// Suggests to put something aside from a salary that arrived in the wallet
/// [from]. Ask [Paydays.claim] first.
Future<void> showPayday(BuildContext context, String from) =>
    showArtaSheet<void>(context, (_) => _PaydaySheet(from));

class _PaydaySheet extends ConsumerStatefulWidget {
  const _PaydaySheet(this.from);

  final String from;

  @override
  ConsumerState<_PaydaySheet> createState() => _PaydaySheetState();
}

class _PaydaySheetState extends ConsumerState<_PaydaySheet> {
  late final _amount = TextEditingController(
    text: MoneyField.textOf(ref.read(paydayProvider(widget.from)).amount),
  );

  /// The user's own choice, which a later answer of the server leaves alone.
  bool _typed = false;
  String? _to;

  /// Kept, so that trying again makes no second wallet.
  String? _opened;
  bool _choosing = false;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    // The salary that was just recorded can change the plan.
    ref.listenManual(paydayProvider(widget.from), (_, next) {
      if (!_typed && !_busy) _amount.text = MoneyField.textOf(next.amount);
    });
  }

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  Future<void> _save(Payday payday) async {
    if (_busy) return;
    final amount = MoneyField.amountOf(_amount);
    if (amount == 0) return setState(() => _error = 'Isi nominalnya.');
    setState(() {
      _busy = true;
      _error = null;
    });
    final messenger = ScaffoldMessenger.of(context);
    final actions = ref.read(rowActionsProvider);
    final paydays = ref.read(paydaysProvider);
    final String id;
    try {
      final to =
          _to ??
          payday.to?.id ??
          (_opened ??= await paydays.open(actions, payday.role));
      id = await paydays.putAside(
        actions,
        from: widget.from,
        to: to,
        amount: amount,
      );
    } catch (_) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = 'Belum tersimpan. Coba lagi.';
        });
      }
      return;
    }
    HapticFeedback.mediumImpact();
    if (mounted) Navigator.of(context).pop();
    showMessage(
      messenger,
      'Tersimpan: ${formatRupiah(amount)} disisihkan.',
      onUndo: () =>
          actions.changeLatest(RowType.transaction, id, {'deleted': true}),
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final quiet = text.bodyMedium?.copyWith(color: artaColors.onSurfaceVariant);
    final payday = ref.watch(paydayProvider(widget.from));
    final accounts = [
      for (final a in ref.watch(accountsProvider).value ?? const <Account>[])
        if (!a.archived) a,
    ];
    final from = accounts.where((a) => a.id == widget.from).firstOrNull;
    final isNew = _to == null && payday.to == null;
    return AnimatedSize(
      duration: motion(context, 260),
      curve: Curves.easeOutCubic,
      alignment: Alignment.topCenter,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 16,
        children: [
          Semantics(
            header: true,
            child: Text('Sisihkan dulu?', style: text.headlineSmall),
          ),
          AmountText(
            [
              if (payday.fromPlan)
                'Gaji sudah tercatat. Nominal ini saran rencana alokasi untuk '
                    'satu periode.'
              else if (payday.amount > 0)
                'Gaji sudah tercatat. Nominal ini sama dengan yang terakhir '
                    'Anda sisihkan.'
              else
                'Gaji sudah tercatat. Isi berapa yang ingin Anda sisihkan '
                    'sebelum dipakai.',
              if (payday.soFar > 0)
                'Periode ini sudah tercatat ${formatRupiah(payday.soFar)} '
                    'sebagai tabungan.',
            ].join(' '),
            style: quiet,
            textAlign: prose(context),
          ),
          MoneyField(
            controller: _amount,
            label: 'Nominal',
            onChanged: (_) => _typed = true,
          ),
          Panel(
            padding: EdgeInsets.zero,
            radius: 18,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (from != null)
                  PanelRow(
                    leading: IconTile(from.icon),
                    title: from.name,
                    subtitle: 'Dari',
                  ),
                PickerRow<String>(
                  label: isNew ? 'Ke dompet baru' : 'Ke',
                  options: [
                    for (final a in accounts)
                      if (a.id != widget.from) (a.id, a.name, a.icon),
                  ],
                  selected: _to ?? payday.to?.id,
                  other: isNew ? payday.role.label : null,
                  isOpen: _choosing,
                  onToggle: (open) => setState(() => _choosing = open),
                  onSelect: (id) => setState(() {
                    _to = id;
                    _choosing = false;
                  }),
                ),
              ],
            ),
          ),
          if (_error case final error?) ErrorLine(error),
          const IconLine(
            Icons.account_balance_rounded,
            'ARTA hanya mencatat. Pindahkan uangnya lewat aplikasi bank Anda.',
          ),
          Pressable(
            child: FilledButton(
              onPressed: _busy ? null : () => _save(payday),
              child: Text(isNew ? 'Buat dompet dan sisihkan' : 'Sisihkan'),
            ),
          ),
          Pressable(
            child: FilledButton(
              style: quietButton,
              onPressed: _busy ? null : () => Navigator.of(context).pop(),
              child: const Text('Lewati'),
            ),
          ),
        ],
      ),
    );
  }
}
