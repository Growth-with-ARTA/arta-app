import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/format.dart';
import '../../../shared/amount_text.dart';
import '../../../shared/display.dart';
import '../../../shared/inputs.dart';
import '../../../shared/motion.dart';
import '../../../shared/surfaces.dart';
import '../../../shared/theme.dart';
import '../../payday/state/payday_view_model.dart';
import '../../payday/ui/late_salary_sheet.dart';
import '../../transactions/data/recurring.dart';
import '../../transactions/data/transaction.dart';
import '../../transactions/state/transactions_view_model.dart';
import '../state/recurring_view_model.dart';

/// Asks whether something that is due has happened.
Future<void> showOccurrence(BuildContext context, Recurring recurring) =>
    showArtaSheet<void>(context, (_) => _OccurrenceSheet(recurring));

class _OccurrenceSheet extends ConsumerStatefulWidget {
  const _OccurrenceSheet(this.seen);

  final Recurring seen;

  @override
  ConsumerState<_OccurrenceSheet> createState() => _OccurrenceSheetState();
}

class _OccurrenceSheetState extends ConsumerState<_OccurrenceSheet> {
  late final _amount = TextEditingController(
    text: MoneyField.textOf(widget.seen.amount),
  );

  /// Kept while the sheet is open, so a second try records nothing twice.
  final _id = const Uuid().v4();
  String? _error;
  bool _busy = false;

  /// Someone was faster, so there is nothing left to do here.
  bool _settled = false;

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  Future<void> _end(
    Future<DateTime> Function() work,
    String done, {
    bool records = false,
    int amount = 0,
  }) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final messenger = ScaffoldMessenger.of(context);
    final paydays = ref.read(paydaysProvider);
    try {
      final next = await work();
      final seen = widget.seen;
      HapticFeedback.mediumImpact();
      final navigator = mounted ? Navigator.of(context) : null;
      navigator?.pop();
      showMessage(messenger, '$done Berikutnya ${formatDate(next)}.');
      if (records &&
          seen.type == TransactionType.income &&
          navigator != null &&
          navigator.mounted) {
        await afterIncome(
          navigator.context,
          paydays,
          id: _id,
          accountId: seen.accountId,
          categoryId: seen.categoryId,
          day: seen.nextDue,
          amount: amount,
        );
      }
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _settled = error.code == 'conflict';
        _error = _settled
            ? 'Jatuh tempo ini sudah diselesaikan, mungkin di perangkat lain.'
            : error.fields.isEmpty
            ? error.message
            : error.fields.values.join(' ');
      });
    }
  }

  void _confirm() {
    final amount = MoneyField.amountOf(_amount);
    if (amount == 0) {
      setState(() => _error = 'Isi nominalnya.');
      return;
    }
    _end(
      () => ref.read(occurrencesProvider).confirm(widget.seen, _id, amount),
      '${formatRupiah(amount)} tercatat.',
      records: true,
      amount: amount,
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final names = ref.watch(namesProvider);
    final seen = widget.seen;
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
            child: Text(names.title(seen), style: text.headlineSmall),
          ),
          AmountText(
            '${seen.type.label} yang jatuh tempo ${formatDate(seen.nextDue)}. '
            '${seen.type.category == null ? '' : '${names.about(seen)}. '}'
            '${seen.fee == 0 ? '' : '${names.feeLabel(seen.toAccountId)} '
                      '${formatRupiah(seen.fee)} ikut dicatat. '}'
            'Ubah nominalnya bila kali ini berbeda.',
            style: text.bodyMedium?.copyWith(
              color: artaColors.onSurfaceVariant,
            ),
            textAlign: prose(context),
          ),
          MoneyField(controller: _amount, label: 'Nominal', main: true),
          if (_error case final error?) ErrorLine(error),
          if (_settled)
            Pressable(
              child: FilledButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Tutup'),
              ),
            )
          else ...[
            Pressable(
              child: FilledButton(
                onPressed: _busy ? null : _confirm,
                child: Text(_busy ? 'Menyimpan…' : 'Ya, catat'),
              ),
            ),
            Pressable(
              child: FilledButton(
                style: quietButton,
                onPressed: _busy
                    ? null
                    : () => _end(
                        () => ref.read(occurrencesProvider).skip(seen),
                        'Dilewati.',
                      ),
                child: const Text('Lewati kali ini'),
              ),
            ),
            Text(
              'Butuh koneksi, supaya tidak tercatat dua kali.',
              textAlign: TextAlign.center,
              style: text.bodySmall?.copyWith(
                color: artaColors.onSurfaceVariant,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
