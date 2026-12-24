import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/format.dart';
import '../../../core/row_type.dart';
import '../../../core/sync/row_actions.dart';
import '../../../shared/inputs.dart';
import '../../../shared/motion.dart';
import '../../../shared/surfaces.dart';
import '../../../shared/theme.dart';
import '../data/account.dart';

/// Adds a wallet or a debt, or changes [account].
Future<void> showAccountForm(
  BuildContext context, [
  Account? account,
  AccountRole role = AccountRole.daily,
]) => showArtaSheet<void>(context, (_) => _AccountForm(account, role));

class _AccountForm extends ConsumerStatefulWidget {
  const _AccountForm(this.account, this.role);

  final Account? account;

  /// What a new one is for, until the user says otherwise.
  final AccountRole role;

  @override
  ConsumerState<_AccountForm> createState() => _AccountFormState();
}

class _AccountFormState extends ConsumerState<_AccountForm> {
  final _form = GlobalKey<FormState>();
  late final Account? _before = widget.account;
  late final _name = TextEditingController(text: _before?.name);
  late final _amount = TextEditingController(
    text: MoneyField.textOf(_before?.openingBalance.abs() ?? 0),
  );
  late bool _isDebt = _before?.isDebt ?? false;
  late AccountKind _kind = _isDebt || _before == null
      ? AccountKind.bank
      : _before.kind;
  late AccountRole _role = _isDebt || _before == null
      ? widget.role
      : _before.role;
  late DebtType _debtType = _before?.debtType ?? DebtType.creditCard;
  late bool _countsAsNeed = _before?.countsAsNeed ?? false;
  late bool _paidInFull = _before?.paidInFull ?? false;
  late DateTime _date = _before?.openingDate ?? DateUtils.dateOnly(_today);
  bool _busy = false;

  static DateTime get _today => DateTime.now();

  @override
  void dispose() {
    _name.dispose();
    _amount.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: _date.isAfter(_today) ? _date : _today,
      helpText: 'Dicatat mulai',
    );
    if (picked != null && mounted) setState(() => _date = picked);
  }

  Future<void> _save() async {
    if (_busy || !_form.currentState!.validate()) return;
    setState(() => _busy = true);
    final name = _name.text.trim();
    final amount = MoneyField.amountOf(_amount);
    final negative = _isDebt || (_before?.openingBalance ?? 0) < 0;
    final fields = <String, Object?>{
      'name': name,
      'kind': (_isDebt ? AccountKind.debt : _kind).api,
      'role': (_isDebt ? AccountRole.debt : _role).api,
      'opening_balance': negative ? -amount : amount,
      'opening_date': DateFormat('yyyy-MM-dd').format(_date),
      if (_isDebt) ...{
        'debt_type': _debtType.api,
        'counts_as_need': _countsAsNeed,
        'paid_in_full': _paidInFull && _debtType.canBePaidInFull,
      },
    };
    final messenger = ScaffoldMessenger.of(context);
    final actions = ref.read(rowActionsProvider);
    try {
      if (_before case final before?) {
        await actions.change(RowType.account, before.row, fields);
      } else {
        await actions.add(RowType.account, fields);
      }
    } catch (_) {
      if (mounted) setState(() => _busy = false);
      showMessage(messenger, 'Belum tersimpan. Coba lagi.');
      return;
    }
    if (mounted) Navigator.of(context).pop();
    showMessage(messenger, '$name tersimpan.');
  }

  @override
  Widget build(BuildContext context) {
    final isNew = _before == null;
    return Form(
      key: _form,
      child: AnimatedSize(
        duration: motion(context, 260),
        curve: Curves.easeOutCubic,
        alignment: Alignment.topCenter,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 18,
          children: [
            Semantics(
              header: true,
              child: Text(
                isNew ? 'Tambah dompet' : 'Ubah ${_before.name}',
                style: Theme.of(context).textTheme.displaySmall,
              ),
            ),
            if (isNew)
              Choices(
                label: 'Yang dicatat',
                options: const [
                  (false, 'Uang', Icons.account_balance_wallet_rounded),
                  (true, 'Utang', Icons.receipt_long_rounded),
                ],
                selected: _isDebt,
                onSelect: (debt) => setState(() => _isDebt = debt),
              ),
            MoneyField(
              controller: _amount,
              label: switch ((_isDebt, isNew)) {
                (false, true) => 'Saldo saat ini',
                (false, false) => 'Saldo awal',
                (true, true) => 'Sisa utang saat ini',
                (true, false) => 'Utang di awal',
              },
            ),
            TextFormField(
              controller: _name,
              decoration: InputDecoration(
                labelText: 'Nama',
                hintText: _isDebt ? 'Misalnya Kartu kredit' : 'Misalnya BCA',
              ),
              textCapitalization: TextCapitalization.words,
              maxLength: 40,
              buildCounter: (
                _, {
                required currentLength,
                required isFocused,
                required maxLength,
              }) => null,
              validator: (value) =>
                  value!.trim().isEmpty ? 'Isi nama dompet.' : null,
            ),
            if (_isDebt) ...[
              Choices(
                label: 'Jenis utang',
                options: [
                  for (final type in DebtType.values)
                    (type, type.label, type.icon),
                ],
                selected: _debtType,
                onSelect: (type) => setState(() {
                  _debtType = type;
                  _countsAsNeed = type.usuallyCountsAsNeed;
                }),
              ),
              Column(
                children: [
                  SwitchLine(
                    title: 'Pembayaran termasuk kebutuhan',
                    explanation:
                        'Nyalakan bila belanjanya dulu tidak dicatat sebagai '
                        'pengeluaran, seperti cicilan dan KPR.',
                    value: _countsAsNeed,
                    onChanged: (on) => setState(() => _countsAsNeed = on),
                  ),
                  if (_debtType.canBePaidInFull)
                    SwitchLine(
                      title: 'Selalu lunas tiap tagihan',
                      explanation:
                          'Tidak dihitung sebagai utang yang harus dilunasi.',
                      value: _paidInFull,
                      onChanged: (on) => setState(() => _paidInFull = on),
                    ),
                ],
              ),
            ] else ...[
              Choices(
                label: 'Jenis',
                options: [
                  for (final kind in AccountKind.money)
                    (kind, kind.label, kind.icon),
                ],
                selected: _kind,
                onSelect: (kind) => setState(() {
                  _kind = kind;
                  if (kind == AccountKind.investment) {
                    _role = AccountRole.investment;
                  }
                }),
              ),
              Choices(
                label: 'Dipakai untuk',
                options: [
                  for (final role in AccountRole.money)
                    (role, role.label, null),
                ],
                selected: _role,
                onSelect: (role) => setState(() => _role = role),
              ),
              Text(
                _role.explanation,
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: artaColors.onSurfaceVariant),
              ),
            ],
            Panel(
              padding: EdgeInsets.zero,
              radius: 18,
              child: PanelRow(
                leading: const IconTile(Icons.event_rounded),
                title: formatDate(_date),
                subtitle: 'Dicatat mulai',
                onTap: _pickDate,
              ),
            ),
            Pressable(
              child: FilledButton(
                onPressed: _busy ? null : _save,
                child: const Text('Simpan'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
