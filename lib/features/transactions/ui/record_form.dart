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
import '../../accounts/ui/no_wallet.dart';
import '../../categories/data/category.dart';
import '../../categories/state/categories_view_model.dart';
import '../../payday/state/late_salary.dart';
import '../../payday/state/payday_view_model.dart';
import '../../payday/ui/late_salary_sheet.dart';
import '../../payday/ui/payday_sheet.dart';
import '../../profile/state/me_view_model.dart';
import '../data/prepared_transaction.dart';
import '../data/recurring.dart';
import '../data/transaction.dart';
import '../state/transaction_draft.dart';
import '../state/transactions_view_model.dart';
import 'picker_row.dart';

/// Records a transaction, or changes [edit]. True once it is saved.
Future<bool> showRecordForm(
  BuildContext context, {
  Transaction? edit,
  TransactionType type = TransactionType.expense,
  String? accountId,
  String? toAccountId,
  int amount = 0,
  String note = '',
}) async =>
    await showArtaSheet<bool>(
      context,
      (_) => _RecordForm(
        edit: edit,
        type: edit?.type ?? type,
        accountId: edit?.accountId ?? accountId,
        toAccountId: edit?.toAccountId ?? toAccountId,
        amount: edit?.amount ?? amount,
        note: note,
      ),
    ) ??
    false;

/// Lets the user look at [prepared], fill in the rest, and save it. [only] is
/// the type it was recorded with before that was undone: a type stays.
Future<void> showPreparedForm(
  BuildContext context,
  PreparedTransaction prepared, {
  TransactionType? only,
}) => showArtaSheet<bool>(
  context,
  (_) => _RecordForm(
    edit: null,
    prepared: prepared,
    types: only == null ? TransactionType.recordable : [only],
    type: only ?? prepared.type,
    accountId: prepared.accountId,
    toAccountId: prepared.toAccountId,
    amount: prepared.amount ?? 0,
  ),
);

/// The goal that a transaction is for.
typedef GoalRef = ({String id, String name});

/// Records a transaction that puts money aside for [goal], or with [take] uses
/// what was put aside.
Future<void> showGoalTransaction(
  BuildContext context,
  GoalRef goal, {
  required bool take,
  int amount = 0,
}) => showArtaSheet<bool>(
  context,
  (_) => _RecordForm(
    edit: null,
    goal: goal,
    types: take
        ? const [TransactionType.expense, TransactionType.transfer]
        : const [TransactionType.transfer],
    type: take ? TransactionType.expense : TransactionType.transfer,
    accountId: null,
    toAccountId: null,
    amount: amount,
  ),
);

/// Plans a transaction that comes back, or changes [edit].
Future<void> showRecurringForm(
  BuildContext context, {
  Recurring? edit,
  TransactionType type = TransactionType.expense,
}) => showArtaSheet<bool>(
  context,
  (_) => _RecordForm(
    edit: edit,
    repeats: true,
    type: edit?.type ?? type,
    accountId: edit?.accountId,
    toAccountId: edit?.toAccountId,
    amount: edit?.amount ?? 0,
  ),
);

/// The rows that open in place to choose from.
enum _Picker { category, from, to, rhythm }

class _RecordForm extends ConsumerStatefulWidget {
  const _RecordForm({
    required this.edit,
    this.prepared,
    this.repeats = false,
    this.goal,
    this.types = TransactionType.recordable,
    required this.type,
    required this.accountId,
    required this.toAccountId,
    required this.amount,
    this.note = '',
  });

  final Transaction? edit;
  final PreparedTransaction? prepared;

  /// Whether this is about a [Recurring].
  final bool repeats;

  /// Gets an entry for the same amount. Only with a transfer alone in [types]
  /// is that money put aside; otherwise it is used.
  final GoalRef? goal;
  final List<TransactionType> types;
  final TransactionType type;
  final String? accountId;
  final String? toAccountId;
  final int amount;
  final String note;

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
    text: MoneyField.textOf(_before?.fee ?? widget.prepared?.fee ?? 0),
  );
  late final _merchant = TextEditingController(
    text: _before?.merchant ?? widget.prepared?.merchant,
  );
  late final _note = TextEditingController(
    text: _before?.note ?? widget.prepared?.note ?? widget.note,
  );

  late TransactionType _type = widget.type;
  late String? _accountId = widget.prepared != null
      // Not the usual one: which wallet it was is for the user to say.
      ? _accounts
            .where((a) => !a.archived && a.id == widget.accountId)
            .firstOrNull
            ?.id
      : widget.accountId ??
            usualAccount(
              _accounts,
              ref.read(transactionsProvider).value ?? const [],
              except: widget.toAccountId,
            );
  late String? _toAccountId = widget.toAccountId;
  late String? _categoryId =
      _before?.categoryId ??
      (ref.read(categoriesProvider).value ?? const <Category>[])
          .where(
            (c) =>
                !c.archived &&
                c.type == widget.type.category &&
                c.id == widget.prepared?.categoryId,
          )
          .firstOrNull
          ?.id;
  late DateTime _at =
      _before?.occurredAt ??
      widget.prepared?.at(DateTime.now()) ??
      DateTime.now();
  late (String, int) _rhythm = switch (_before) {
    Recurring(:final unit, :final every) => (unit, every),
    _ => (Rhythm.month.unit, Rhythm.month.every),
  };
  late bool _showMore =
      _merchant.text.isNotEmpty ||
      _note.text.isNotEmpty ||
      _type == TransactionType.expense && _fee.text.isNotEmpty;

  /// The fee is part of the amount that was typed.
  bool _feeInside = false;
  late bool _skipBalance = _before?.skipBalance ?? false;
  _Picker? _open;

  /// Whether the salary is for the next period, once the user said so.
  bool? _forNext;

  /// As they were on opening, so that no category moves under a finger.
  late final _recorded =
      ref.read(transactionsProvider).value ?? const <Transaction>[];
  final _opened = DateTime.now();
  bool _tried = false;
  bool _busy = false;

  /// Kept, so that trying again records it only once.
  String? _added;

  RowType get _rowType =>
      widget.repeats ? RowType.recurring : RowType.transaction;

  bool get _isTransfer => _type == TransactionType.transfer;

  @override
  void dispose() {
    for (final controller in [_amount, _fee, _merchant, _note]) {
      controller.dispose();
    }
    super.dispose();
  }

  List<Account> get _accounts => ref.read(accountsProvider).value ?? const [];

  /// Set while there is something to ask about the income.
  LateSalary? get _late {
    final me = ref.read(meProvider);
    if (me == null || widget.repeats || _type != TransactionType.income) {
      return null;
    }
    return LateSalary.find(
      me: me,
      day: _at,
      categoryId: _categoryId,
      categories: ref.read(categoriesProvider).value ?? const [],
      recorded: _recorded,
      except: _before?.id,
    );
  }

  bool _isForNext(LateSalary late) =>
      _forNext ??
      (_before == null ? late.isLikelyNext : late.isNext(_before.countsOn));

  /// Stays what it was when the form does not ask, unless the day changed.
  DateTime? get _countsOn {
    final before = _before?.countsOn;
    if (_late case final late?) {
      if (!_isForNext(late)) return null;
      return late.isNext(before) && !_dayChanged ? before : late.next;
    }
    return _dayChanged ? null : before;
  }

  bool get _dayChanged =>
      _before != null && !DateUtils.isSameDay(_before.occurredAt, _at);

  TransactionDraft get _draft => TransactionDraft(
    type: _type,
    amount: MoneyField.amountOf(_amount),
    fee: MoneyField.amountOf(_fee),
    feeInside: _feeInside,
    accountId: _accountId,
    toAccountId: _toAccountId,
    categoryId: _categoryId,
    at: _at,
    countsOn: _countsOn,
    rhythm: widget.repeats ? _rhythm : null,
    merchant: _merchant.text,
    note: _note.text,
    skipBalance: _skipBalance,
  );

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _at,
      firstDate: DateTime(2000),
      lastDate: widget.repeats
          ? DateTime(2100)
          : _at.isAfter(now)
          ? _at
          : now,
      helpText: widget.repeats ? 'Jatuh tempo berikutnya' : 'Tanggal transaksi',
    );
    if (picked == null || !mounted) return;
    if (widget.repeats) return setState(() => _at = picked);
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
    setState(() {
      _at = at.isAfter(now) ? now : at;
      _forNext = null;
    });
  }

  Future<void> _save() async {
    if (_busy) return;
    setState(() => _tried = true);
    _form.currentState!.validate();
    final draft = _draft;
    if (!draft.isComplete(_accounts)) return;
    setState(() => _busy = true);
    final fields = {
      ...draft.fields(isNew: _before == null),
      if (_before?.countsOn != null && draft.countsOn == null) 'counts_on': '',
    };
    final messenger = ScaffoldMessenger.of(context);
    final actions = ref.read(rowActionsProvider);
    final paydays = ref.read(paydaysProvider);
    try {
      if (_before case final before?) {
        await actions.change(_rowType, before.row, fields);
      } else {
        final id = _added ??= await actions.add(
          _rowType,
          fields,
          id: widget.prepared?.id,
        );
        if (widget.goal case final goal?) {
          await actions.add(RowType.goalEntry, {
            'goal_id': goal.id,
            'amount': widget.types.length == 1 ? draft.net : -draft.net,
            'transaction_id': id,
            'occurred_on': apiDate(_at),
          });
        }
      }
    } catch (_) {
      if (mounted) setState(() => _busy = false);
      showMessage(messenger, 'Belum tersimpan. Coba lagi.');
      return;
    }
    // What is in the balance already is an older salary.
    final asks =
        _before == null &&
        !widget.repeats &&
        !_skipBalance &&
        _type == TransactionType.income &&
        // The plan of this period is not for that money.
        draft.countsOn == null &&
        await paydays.claim(categoryId: _categoryId, day: _at);
    HapticFeedback.mediumImpact();
    final navigator = mounted ? Navigator.of(context) : null;
    navigator?.pop(true);
    showMessage(
      messenger,
      '${_type.label} '
      '${widget.repeats ? 'berulang ' : ''}${formatRupiah(draft.net)}'
      '${widget.goal == null ? '' : ' untuk ${widget.goal!.name}'} tersimpan.',
      onUndo: _added == null
          ? null
          : () => actions.changeLatest(_rowType, _added!, {'deleted': true}),
    );
    if (asks && navigator != null && navigator.mounted) {
      await showPayday(navigator.context, draft.accountId!);
    }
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
    if (accounts.isEmpty) return const NoWallet();
    final categories = frequentFirst(
      [
        for (final c
            in ref.watch(categoriesProvider).value ?? const <Category>[])
          if (c.type == _type.category &&
              (!c.archived || c.id == _before?.categoryId))
            c,
      ],
      _recorded,
      _opened,
    );
    final categoryOptions = [
      for (final c in categories) (c.id, c.name, c.icon),
    ];
    final category = categories.where((c) => c.id == _categoryId).firstOrNull;
    List<(String, String, IconData)> wallets(Iterable<Account> of) => [
      for (final a in of) (a.id, a.name, a.icon),
    ];
    final names = ref.watch(namesProvider);
    ref.watch(meProvider);
    final late = _late;
    final draft = _draft;
    final walletError = draft.walletError ?? draft.dateError(_accounts);

    final feeField = MoneyField(
      controller: _fee,
      label: '${names.feeLabel(_isTransfer ? _toAccountId : null)}, opsional',
      onChanged: (_) => setState(() {}),
      validator: (_) => _draft.feeError,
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
            if (widget.repeats && _before == null || widget.goal != null)
              Semantics(
                header: true,
                child: Text(
                  widget.goal?.name ?? 'Transaksi berulang',
                  style: text.headlineSmall,
                ),
              ),
            if (_before == null && widget.types.length > 1)
              Segments(
                label: widget.repeats ? 'Berulang' : 'Catat',
                options: [
                  for (final type in widget.types)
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
            else if (_before != null)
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
              validator: (_) => _draft.amountError,
            ),
            // Once chosen it shrinks to a row, which brings Simpan into view.
            if (_type.category != null && category == null)
              Choices(
                label: 'Kategori',
                options: categoryOptions,
                selected: _categoryId,
                error: _tried ? draft.categoryError : null,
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
                        subtitle: widget.repeats
                            ? 'Jatuh tempo berikutnya'
                            : 'Tanggal',
                        onTap: _pickDate,
                      ),
                      if (widget.repeats)
                        _picker(
                          _Picker.rhythm,
                          'Berulang',
                          [
                            for (final r in Rhythm.values)
                              (r, r.label, Icons.event_repeat_rounded),
                          ],
                          Rhythm.values
                              .where((r) => (r.unit, r.every) == _rhythm)
                              .firstOrNull,
                          (r) => _rhythm = (r.unit, r.every),
                          other: (_before as Recurring?)?.rhythmLabel,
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
                if (walletError case final error? when _tried) ErrorLine(error),
              ],
            ),
            if (late != null) ...[
              LateSalaryChoices(
                late,
                next: _isForNext(late),
                onSelect: (next) => setState(() => _forNext = next),
              ),
              IconLine(
                Icons.info_outline_rounded,
                'Saldo tetap bertambah pada ${formatDayMonth(_at)}. Yang pindah '
                'hanya hitungan per periode.',
              ),
            ],
            // What a goal gets has to come out of a wallet.
            if (!widget.repeats &&
                widget.goal == null &&
                (_showMore ||
                    _skipBalance ||
                    DateUtils.dateOnly(_at)
                        .isBefore(DateUtils.dateOnly(DateTime.now()))))
              SwitchLine(
                title: 'Saldo tetap',
                explanation:
                    'Untuk transaksi lama yang sudah termasuk di saldo dompet. '
                    'Tetap dihitung di laporan.',
                value: _skipBalance,
                onChanged: (on) => setState(() => _skipBalance = on),
              ),
            if (_isTransfer) ...[
              feeField,
              if (draft.feeAmount > 0)
                SwitchLine(
                  title: 'Dipotong dari nominal',
                  explanation:
                      'Nyalakan bila nominal di atas sudah termasuk biayanya.',
                  value: _feeInside,
                  onChanged: (on) => setState(() => _feeInside = on),
                ),
              if (draft.walletError == null && draft.net > 0 && !_skipBalance)
                Semantics(
                  liveRegion: true,
                  child: AmountText(
                    'Keluar dari ${names.account(_accountId)} '
                    '${formatRupiah(draft.net + draft.feeAmount)}, masuk ke '
                    '${names.account(_toAccountId)} ${formatRupiah(draft.net)}.',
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
                        ? 'Dari siapa, opsional'
                        : 'Tempat, opsional',
                  ),
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  inputFormatters: [LengthLimitingTextInputFormatter(80)],
                ),
              TextFormField(
                controller: _note,
                decoration: const InputDecoration(
                  labelText: 'Catatan, opsional',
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

  Widget _picker<T>(
    _Picker picker,
    String label,
    List<(T, String, IconData)> options,
    T? selected,
    ValueChanged<T> choose, {
    String? other,
  }) => PickerRow(
    label: label,
    options: options,
    selected: selected,
    other: other,
    isOpen: _open == picker,
    onToggle: (open) => setState(() => _open = open ? picker : null),
    onSelect: (value) => setState(() {
      choose(value);
      _open = null;
    }),
  );
}
