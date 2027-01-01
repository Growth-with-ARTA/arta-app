import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/format.dart';
import '../../../core/row_type.dart';
import '../../../core/sync/row_actions.dart';
import '../../../shared/amount_text.dart';
import '../../../shared/inputs.dart';
import '../../../shared/motion.dart';
import '../../../shared/surfaces.dart';
import '../../../shared/theme.dart';
import '../state/late_salary.dart';
import '../state/payday_view_model.dart';
import 'payday_sheet.dart';

/// "Januari", or "Mulai 28 Jan" when the period is not a month.
String periodLabel(DateTime start) =>
    monthOf(start) ?? 'Mulai ${formatDayMonth(start)}';

/// For which period a salary counts.
class LateSalaryChoices extends StatelessWidget {
  const LateSalaryChoices(
    this.salary, {
    super.key,
    required this.next,
    required this.onSelect,
  });

  final LateSalary salary;
  final bool next;
  final ValueChanged<bool> onSelect;

  @override
  Widget build(BuildContext context) => Choices<bool>(
    label: 'Gaji ini untuk',
    options: [
      (true, periodLabel(salary.next), null),
      (false, periodLabel(salary.start), null),
    ],
    about: (next) => !next
        // A salary can still be moved once its period is over.
        ? DateTime.now().isBefore(salary.next)
              ? 'periode sekarang'
              : 'periode masuknya'
        : monthOf(salary.next) == null
        ? 'periode berikutnya'
        : 'mulai ${formatDayMonth(salary.next)}',
    selected: next,
    onSelect: onSelect,
  );
}

/// Asks for which period the income with this [id] counts, and keeps the
/// answer: true for the next one, null when it was not given.
Future<bool?> showLateSalary(
  BuildContext context,
  LateSalary salary, {
  required String id,
  required int amount,
  required bool next,
}) => showArtaSheet<bool>(
  context,
  (_) => _LateSalarySheet(salary, id: id, amount: amount, next: next),
);

/// What follows an income that was recorded without the form: for when it is,
/// and then what to put aside.
Future<void> afterIncome(
  BuildContext context,
  Paydays paydays, {
  required String id,
  required String accountId,
  required String? categoryId,
  required DateTime day,
  required int amount,
}) async {
  final late = await paydays.late(id: id, categoryId: categoryId, day: day);
  if (late != null) {
    if (!context.mounted) return;
    final next = await showLateSalary(
      context,
      late,
      id: id,
      amount: amount,
      next: late.isLikelyNext,
    );
    // The plan of this period is not for that money.
    if (next ?? false) return;
  }
  if (await paydays.claim(categoryId: categoryId, day: day) &&
      context.mounted) {
    await showPayday(context, accountId);
  }
}

class _LateSalarySheet extends ConsumerStatefulWidget {
  const _LateSalarySheet(
    this.salary, {
    required this.id,
    required this.amount,
    required this.next,
  });

  final LateSalary salary;
  final String id;
  final int amount;
  final bool next;

  @override
  ConsumerState<_LateSalarySheet> createState() => _LateSalarySheetState();
}

class _LateSalarySheetState extends ConsumerState<_LateSalarySheet> {
  late bool _next = widget.next;
  bool _busy = false;
  String? _error;

  Future<void> _save() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await ref.read(rowActionsProvider).changeLatest(
        RowType.transaction,
        widget.id,
        {'counts_on': _next ? apiDate(widget.salary.next) : ''},
      );
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = 'Belum tersimpan. Coba lagi.';
      });
      return;
    }
    HapticFeedback.mediumImpact();
    if (mounted) Navigator.of(context).pop(_next);
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final salary = widget.salary;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        Semantics(
          header: true,
          child: Text('Gaji ini untuk kapan?', style: text.headlineSmall),
        ),
        AmountText(
          '${formatRupiah(widget.amount)} masuk ${formatDayMonth(salary.day)}, '
          '${salary.daysLeft} hari sebelum periode baru.',
          style: text.bodyMedium?.copyWith(color: artaColors.onSurfaceVariant),
        ),
        LateSalaryChoices(
          salary,
          next: _next,
          onSelect: (next) => setState(() => _next = next),
        ),
        if (_error case final error?) ErrorLine(error),
        Pressable(
          child: FilledButton(
            onPressed: _busy ? null : _save,
            child: const Text('Simpan'),
          ),
        ),
      ],
    );
  }
}
