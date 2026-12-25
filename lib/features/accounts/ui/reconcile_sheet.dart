import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/format.dart';
import '../../../shared/display.dart';
import '../../../shared/inputs.dart';
import '../../../shared/motion.dart';
import '../../../shared/surfaces.dart';
import '../../../shared/theme.dart';
import '../../transactions/data/transaction.dart';
import '../../transactions/ui/record_form.dart';
import '../data/account.dart';
import '../state/reconcile_view_model.dart';

Future<void> showReconcile(BuildContext context, Account account) =>
    showArtaSheet<void>(context, (_) => _ReconcileSheet(account));

class _ReconcileSheet extends ConsumerStatefulWidget {
  const _ReconcileSheet(this.account);

  final Account account;

  @override
  ConsumerState<_ReconcileSheet> createState() => _ReconcileSheetState();
}

class _ReconcileSheetState extends ConsumerState<_ReconcileSheet> {
  final _actual = TextEditingController();

  /// A wallet can be overdrawn; a debt is always typed as what is left.
  bool _below = false;
  Reconciliation? _seen;
  String _id = const Uuid().v4();
  String? _error;
  bool _busy = false;

  Account get _account => widget.account;

  @override
  void dispose() {
    _actual.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() work) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await work();
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        if (error.code == 'conflict') {
          // Something was recorded meanwhile, so look again.
          _seen = null;
          _error = 'Saldo tercatat baru saja berubah. Lihat selisihnya lagi.';
        } else {
          _error = error.fields.isEmpty
              ? error.message
              : error.fields.values.join(' ');
        }
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _look() => _run(() async {
    FocusScope.of(context).unfocus();
    final typed = MoneyField.amountOf(_actual);
    final seen = await ref
        .read(reconcilerProvider)
        .look(_account.id, _account.isDebt || _below ? -typed : typed);
    if (!mounted) return;
    _id = const Uuid().v4();
    // Nothing to decide, so it is stored at once.
    if (seen.difference == 0) return _store(seen);
    setState(() => _seen = seen);
  });

  Future<void> _store(Reconciliation seen) async {
    await ref.read(reconcilerProvider).save(_account.id, _id, seen);
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    HapticFeedback.mediumImpact();
    Navigator.of(context).pop();
    showMessage(
      messenger,
      seen.difference == 0
          ? 'Sudah cocok. Tidak ada selisih.'
          : 'Saldo ${_account.name} sudah sama dengan aslinya.',
    );
  }

  /// The difference becomes smaller with every detail that is recorded.
  Future<void> _record(Reconciliation seen) async {
    final paid = _account.isDebt && seen.difference > 0;
    final saved = await showRecordForm(
      context,
      type: switch (seen.difference) {
        < 0 => TransactionType.expense,
        _ when paid => TransactionType.transfer,
        _ => TransactionType.income,
      },
      accountId: paid ? null : _account.id,
      toAccountId: paid ? _account.id : null,
      amount: seen.difference.abs(),
    );
    if (!saved || !mounted) return;
    // What was seen no longer holds, also when looking again fails.
    setState(() => _seen = null);
    await _look();
  }

  String _show(int balance) =>
      formatRupiah(_account.isDebt ? -balance : balance);

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final quiet = text.bodyMedium?.copyWith(color: artaColors.onSurfaceVariant);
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
            child: Text('Cocokkan saldo', style: text.headlineSmall),
          ),
          if (_seen case final seen?) ...[
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                FactRow('Di ARTA', _show(seen.recorded)),
                FactRow('Aslinya', _show(seen.actual)),
                FactRow('Selisih', formatRupiah(seen.difference.abs())),
              ],
            ),
            Semantics(
              liveRegion: true,
              child: Text(
                '${switch (seen.difference) {
                  < 0 => 'Ada uang keluar yang belum tercatat.',
                  _ when _account.isDebt => 'Ada pembayaran yang belum tercatat.',
                  _ => 'Ada uang masuk yang belum tercatat.',
                }} Kalau ingat, catat rinciannya. Kalau tidak, simpan '
                'selisihnya saja.',
                style: quiet,
                textAlign: prose(context),
              ),
            ),
            if (_error case final error?) ErrorLine(error),
            Pressable(
              child: FilledButton(
                onPressed: _busy ? null : () => _record(seen),
                child: const Text('Catat rinciannya'),
              ),
            ),
            Pressable(
              child: FilledButton(
                style: quietButton,
                onPressed: _busy ? null : () => _run(() => _store(seen)),
                child: const Text('Simpan selisihnya'),
              ),
            ),
          ] else ...[
            Text(
              _account.isDebt
                  ? 'Buka aplikasi pemberi pinjaman, lalu tulis sisa utang '
                        '${_account.name} yang tertera.'
                  : 'Buka aplikasi ${_account.name} atau hitung uangnya, lalu '
                        'tulis saldo aslinya.',
              style: quiet,
              textAlign: prose(context),
            ),
            MoneyField(
              controller: _actual,
              label: _account.isDebt ? 'Sisa utang sebenarnya' : 'Saldo asli',
              main: true,
            ),
            if (!_account.isDebt && _account.balance < 0)
              SwitchLine(
                title: 'Saldonya minus',
                explanation: 'Nyalakan bila rekeningnya memang di bawah nol.',
                value: _below,
                onChanged: (on) => setState(() => _below = on),
              ),
            if (_error case final error?) ErrorLine(error),
            Pressable(
              child: FilledButton(
                onPressed: _busy ? null : _look,
                child: Text(_busy ? 'Menghitung…' : 'Lihat selisih'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
