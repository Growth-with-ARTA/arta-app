import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/fields.dart';
import '../../../app/motion.dart';
import '../../../app/surfaces.dart';
import '../../../app/theme.dart';
import '../../../core/db/local_database.dart';
import '../../../core/format.dart';
import '../../../core/sync/row_actions.dart';
import '../../accounts/data/account.dart';
import '../../accounts/state/accounts_view_model.dart';
import '../../accounts/ui/account_form.dart';
import '../../categories/data/category.dart';
import '../../categories/state/categories_view_model.dart';
import '../data/transaction.dart';
import '../state/transactions_view_model.dart';

/// Records a transaction, or changes [edit]. True once it is saved.
Future<bool> showRecordForm(
  BuildContext context, {
  Transaction? edit,
  TransactionType type = TransactionType.expense,
  String? accountId,
  String? toAccountId,
  int amount = 0,
}) async =>
    await showArtaSheet<bool>(
      context,
      (_) => _RecordForm(
        edit: edit,
        type: edit?.type ?? type,
        accountId: edit?.accountId ?? accountId,
        toAccountId: edit?.toAccountId ?? toAccountId,
        amount: edit?.amount ?? amount,
      ),
    ) ??
    false;

/// The rows that open in place to choose from.
enum _Picker { category, from, to }

class _RecordForm extends ConsumerStatefulWidget {
  const _RecordForm({
    required this.edit,
    required this.type,
    required this.accountId,
    required this.toAccountId,
    required this.amount,
  });

  final Transaction? edit;
  final TransactionType type;
  final String? accountId;
  final String? toAccountId;
  final int amount;

  @override
  ConsumerState<_RecordForm> createState() => _RecordFormState();
}

class _RecordFormState extends ConsumerState<_RecordForm> {
  final _form = GlobalKey<FormState>();
  late final Transaction? _before = widget.edit;
  late final _amount = TextEditingController(
    text: MoneyField.textOf(widget.amount),
  );
  late final _fee = TextEditingController(
    text: MoneyField.textOf(_before?.fee ?? 0),
  );
  late final _merchant = TextEditingController(text: _before?.merchant);
  late final _note = TextEditingController(text: _before?.note);

  late TransactionType _type = widget.type;
  late String? _accountId = widget.accountId ?? _usualAccount();
  late String? _toAccountId = widget.toAccountId;
  late String? _categoryId = _before?.categoryId;
  late DateTime _at = _before?.occurredAt ?? DateTime.now();
  late bool _showMore =
      _merchant.text.isNotEmpty ||
      _note.text.isNotEmpty ||
      _type == TransactionType.expense && _fee.text.isNotEmpty;

  /// The fee is part of the amount that was typed.
  bool _feeInside = false;
  _Picker? _open;
  bool _tried = false;
  bool _busy = false;

  bool get _isTransfer => _type == TransactionType.transfer;

  /// The wallet of the latest transaction, or else the first with money in it.
  String? _usualAccount() {
    final active = [
      for (final a in ref.read(accountsProvider).value ?? const <Account>[])
        if (!a.archived && a.id != widget.toAccountId) a,
    ];
    final last = ref.read(transactionsProvider).value?.firstOrNull?.accountId;
    return (active.where((a) => a.id == last).firstOrNull ??
            active.where((a) => !a.isDebt).firstOrNull ??
            active.firstOrNull)
        ?.id;
  }

  @override
  void dispose() {
    for (final controller in [_amount, _fee, _merchant, _note]) {
      controller.dispose();
    }
    super.dispose();
  }

  int get _typed => MoneyField.amountOf(_amount);
  int get _feeAmount =>
      _type == TransactionType.income ? 0 : MoneyField.amountOf(_fee);
  bool get _deducted => _isTransfer && _feeInside && _feeAmount > 0;

  /// What arrives; the fee comes on top of it (docs/02 of the API).
  int get _net => _deducted ? _typed - _feeAmount : _typed;

  Account? _account(String? id) =>
      ref.read(accountsProvider).value?.where((a) => a.id == id).firstOrNull;

  String? get _categoryError => _type.category != null && _categoryId == null
      ? 'Pilih kategorinya.'
      : null;

  String? get _walletError {
    if (_accountId == null) return 'Pilih dompetnya.';
    if (!_isTransfer) return null;
    if (_toAccountId == null) return 'Pilih dompet tujuannya.';
    return _toAccountId == _accountId
        ? 'Dompet asal dan tujuannya sama.'
        : null;
  }

  String? get _dateError {
    for (final id in [_accountId, if (_isTransfer) _toAccountId]) {
      final account = _account(id);
      if (account != null &&
          DateUtils.dateOnly(_at).isBefore(account.openingDate)) {
        return '${account.name} dicatat mulai '
            '${formatDate(account.openingDate)}. Pilih tanggal itu atau '
            'sesudahnya.';
      }
    }
    return null;
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _at,
      firstDate: DateTime(2000),
      lastDate: _at.isAfter(now) ? _at : now,
      helpText: 'Tanggal transaksi',
    );
    if (picked == null || !mounted) return;
    // The time of day keeps the order in which things were recorded.
    final time = _before?.occurredAt ?? now;
    final at = DateTime(
      picked.year,
      picked.month,
      picked.day,
      time.hour,
      time.minute,
      time.second,
    );
    setState(() => _at = at.isAfter(now) ? now : at);
  }

  Future<void> _save() async {
    if (_busy) return;
    setState(() => _tried = true);
    final valid = _form.currentState!.validate();
    if (!valid ||
        _categoryError != null ||
        _walletError != null ||
        _dateError != null) {
      return;
    }
    setState(() => _busy = true);
    final fields = <String, Object?>{
      if (_before == null) 'type': _type.name,
      'account_id': _accountId,
      if (_isTransfer)
        'to_account_id': _toAccountId
      else
        'category_id': _categoryId,
      'amount': _net,
      'fee': _feeAmount,
      'occurred_at': apiMoment(_at),
      'merchant': _isTransfer ? '' : _merchant.text.trim(),
      'note': _note.text.trim(),
    };
    final messenger = ScaffoldMessenger.of(context);
    final actions = ref.read(rowActionsProvider);
    String? added;
    try {
      if (_before case final before?) {
        await actions.change(RowType.transaction, before.row, fields);
      } else {
        added = await actions.add(RowType.transaction, fields);
      }
    } catch (_) {
      if (mounted) setState(() => _busy = false);
      showMessage(messenger, 'Belum tersimpan. Coba lagi.');
      return;
    }
    HapticFeedback.mediumImpact();
    if (mounted) Navigator.of(context).pop(true);
    showMessage(
      messenger,
      'Tersimpan: ${_type.label.toLowerCase()} ${formatRupiah(_net)}.',
      onUndo: added == null
          ? null
          : () => actions.changeLatest(RowType.transaction, added!, {
              'deleted': true,
            }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final accounts = [
      for (final a in ref.watch(accountsProvider).value ?? const <Account>[])
        if (!a.archived ||
            a.id == _before?.accountId ||
            a.id == _before?.toAccountId)
          a,
    ];
    if (accounts.isEmpty) return const _NoWallet();
    final categories = [
      for (final c in ref.watch(categoriesProvider).value ?? const <Category>[])
        if (c.type == _type.category &&
            (!c.archived || c.id == _before?.categoryId))
          c,
    ];
    final categoryOptions = [
      for (final c in categories) (c.id, c.name, c.icon),
    ];
    final category = categories.where((c) => c.id == _categoryId).firstOrNull;
    List<(String, String, IconData)> wallets(Iterable<Account> of) => [
      for (final a in of) (a.id, a.name, a.icon),
    ];
    final names = ref.watch(namesProvider);

    final feeField = MoneyField(
      controller: _fee,
      label: '${names.feeLabel(_isTransfer ? _toAccountId : null)} (opsional)',
      onChanged: (_) => setState(() {}),
      validator: (_) =>
          _deducted && _net <= 0 ? 'Harus lebih kecil dari nominalnya.' : null,
    );

    return Form(
      key: _form,
      autovalidateMode: _tried
          ? AutovalidateMode.always
          : AutovalidateMode.disabled,
      child: AnimatedSize(
        duration: motion(context, 260),
        curve: Curves.easeOutCubic,
        alignment: Alignment.topCenter,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 16,
          children: [
            if (_before == null)
              Segments(
                label: 'Catat',
                options: [
                  for (final type in TransactionType.recordable)
                    (type, type.label, type.icon),
                ],
                selected: _type,
                onSelect: (type) => setState(() {
                  _type = type;
                  _categoryId = null;
                  // Its field may be out of sight for the other type.
                  _fee.clear();
                  _feeInside = false;
                  _tried = false;
                  _open = null;
                }),
              )
            else
              Semantics(
                header: true,
                child: Text(
                  'Ubah ${_type.label.toLowerCase()}',
                  style: text.headlineSmall,
                ),
              ),
            MoneyField(
              controller: _amount,
              label: 'Nominal',
              main: true,
              onChanged: (_) => setState(() {}),
              validator: (_) => _typed == 0 ? 'Isi nominalnya.' : null,
            ),
            // Once chosen it shrinks to a row, which brings Simpan into view.
            if (_type.category != null && category == null)
              Choices(
                label: 'Kategori',
                options: categoryOptions,
                selected: _categoryId,
                error: _tried ? _categoryError : null,
                onSelect: (id) {
                  FocusScope.of(context).unfocus();
                  setState(() => _categoryId = id);
                },
              ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 8,
              children: [
                Panel(
                  padding: EdgeInsets.zero,
                  radius: 18,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (category != null)
                        _picker(
                          _Picker.category,
                          'Kategori',
                          categoryOptions,
                          _categoryId,
                          (id) => _categoryId = id,
                        ),
                      _picker(
                        _Picker.from,
                        switch (_type) {
                          TransactionType.income => 'Masuk ke',
                          _ => 'Dari',
                        },
                        wallets(accounts),
                        _accountId,
                        (id) => _accountId = id,
                      ),
                      if (_isTransfer)
                        _picker(
                          _Picker.to,
                          'Ke',
                          wallets(accounts.where((a) => a.id != _accountId)),
                          _toAccountId,
                          (id) => _toAccountId = id,
                        ),
                      PanelRow(
                        leading: const IconTile(Icons.event_rounded),
                        title: formatDay(_at, today: DateTime.now()),
                        subtitle: 'Tanggal',
                        onTap: _pickDate,
                      ),
                      if (!_showMore)
                        PanelRow(
                          leading: const IconTile(Icons.notes_rounded),
                          title: 'Tambah keterangan',
                          subtitle: switch (_type) {
                            TransactionType.expense =>
                              'Tempat, catatan, biaya admin',
                            TransactionType.income => 'Dari siapa, catatan',
                            _ => 'Catatan',
                          },
                          opensPage: false,
                          onTap: () => setState(() => _showMore = true),
                        ),
                    ],
                  ),
                ),
                if (_walletError ?? _dateError case final error? when _tried)
                  ErrorLine(error),
              ],
            ),
            if (_isTransfer) ...[
              feeField,
              if (_feeAmount > 0)
                SwitchLine(
                  title: 'Dipotong dari nominal',
                  explanation:
                      'Nyalakan bila nominal di atas sudah termasuk biayanya.',
                  value: _feeInside,
                  onChanged: (on) => setState(() => _feeInside = on),
                ),
              if (_walletError == null && _net > 0)
                Semantics(
                  liveRegion: true,
                  child: Text(
                    'Keluar dari ${names.account(_accountId)} '
                    '${formatRupiah(_net + _feeAmount)}, masuk ke '
                    '${names.account(_toAccountId)} ${formatRupiah(_net)}.',
                    style: text.bodyMedium?.copyWith(
                      color: artaColors.onSurfaceVariant,
                    ),
                  ),
                ),
            ],
            if (_showMore) ...[
              if (!_isTransfer)
                TextFormField(
                  controller: _merchant,
                  decoration: InputDecoration(
                    labelText: _type == TransactionType.income
                        ? 'Dari siapa (opsional)'
                        : 'Tempat (opsional)',
                  ),
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  inputFormatters: [LengthLimitingTextInputFormatter(80)],
                ),
              TextFormField(
                controller: _note,
                decoration: const InputDecoration(
                  labelText: 'Catatan (opsional)',
                ),
                textCapitalization: TextCapitalization.sentences,
                inputFormatters: [LengthLimitingTextInputFormatter(500)],
              ),
              if (_type == TransactionType.expense) feeField,
            ],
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

  /// A row with the choice that opens in place.
  Widget _picker(
    _Picker picker,
    String label,
    List<(String, String, IconData)> options,
    String? selected,
    ValueChanged<String> choose,
  ) {
    final current = options.where((o) => o.$1 == selected).firstOrNull;
    final open = _open == picker || current == null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PanelRow(
          leading: IconTile(
            current?.$3 ?? Icons.account_balance_wallet_rounded,
          ),
          title: current?.$2 ?? 'Pilih dompet',
          subtitle: label,
          opensPage: false,
          trailing: Icon(
            open ? Icons.expand_less_rounded : Icons.expand_more_rounded,
            size: 20,
            color: artaColors.outline,
          ),
          onTap: () => setState(() => _open = open ? null : picker),
        ),
        if (open)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
            child: options.isEmpty
                ? Text(
                    'Transfer butuh dua dompet. Tambahkan satu lagi dulu.',
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: artaColors.onSurfaceVariant),
                  )
                : Choices(
                    label: label,
                    options: options,
                    selected: selected,
                    onSelect: (id) => setState(() {
                      choose(id);
                      _open = null;
                    }),
                  ),
          ),
      ],
    );
  }
}

class _NoWallet extends StatelessWidget {
  const _NoWallet();

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 16,
    children: [
      Semantics(
        header: true,
        child: Text(
          'Tambah dompet dulu',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
      ),
      const Text(
        'Setiap catatan masuk atau keluar dari sebuah dompet, misalnya '
        'rekening atau uang tunai.',
      ),
      Pressable(
        child: FilledButton(
          onPressed: () => showAccountForm(context),
          child: const Text('Tambah dompet'),
        ),
      ),
    ],
  );
}
