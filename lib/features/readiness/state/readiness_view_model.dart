import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/format.dart';
import '../../../core/hidden_amounts.dart';
import '../../accounts/data/account.dart';
import '../../accounts/state/accounts_view_model.dart';
import '../../plan/data/goal.dart';
import '../../plan/state/goals_view_model.dart';
import '../../plan/state/recurring_view_model.dart';
import '../../profile/state/me_view_model.dart';
import '../../transactions/data/recurring.dart';
import '../../transactions/data/transaction.dart';
import '../../transactions/state/transactions_view_model.dart';

/// What ARTA works better with, and what it does with it. Every reason has to
/// be true: nothing is asked just to have it.
enum Readiness {
  wallet(
    'Dompet dan utang',
    'Tempat uang Anda sekarang. Semua saldo dan ringkasan berawal dari sini.',
  ),
  income(
    'Gaji atau pemasukan',
    'Menjadi pembanding pengeluaran dan dasar rencana alokasi. Gaji yang '
        'dicatat sebagai transaksi berulang akan diingatkan saat jatuh tempo.',
  ),
  living(
    'Biaya hidup sebulan',
    'Supaya rencana alokasi dan dana darurat bisa dihitung sejak bulan '
        'pertama.',
  ),
  family(
    'Status dan anak',
    'Menentukan besar dana darurat, dan apakah dana pendidikan berlaku di 7 '
        'Tangga.',
  ),
  dependants(
    'Tanggungan lain',
    'Bila ada orang tua atau adik yang bergantung pada Anda, dana darurat '
        'yang disarankan lebih besar.',
  ),
  employment(
    'Pekerjaan',
    'Pendapatan yang bisa berhenti atau naik turun butuh dana darurat yang '
        'lebih besar.',
  ),
  emergency(
    'Dana darurat',
    'Supaya ada target yang jelas dan kemajuannya terlihat di Rencana.',
  ),
  wish(
    'Keinginan',
    'Yang ingin Anda capai atau beli. ARTA memberinya tempat di rencana '
        'alokasi.',
  ),
  born(
    'Tanggal lahir',
    'Simulator bisa menyebut umur Anda saat hasilnya tercapai.',
  );

  const Readiness(this.title, this.reason);

  final String title;
  final String reason;
}

/// What the user filled in, null for what is still missing. Null as a whole
/// until the server has described the account.
final readinessProvider = Provider<Map<Readiness, String?>?>((ref) {
  ref.watch(hiddenAmountsProvider);
  final me = ref.watch(meProvider);
  if (me == null) return null;
  final wallets = [
    for (final a in ref.watch(accountsProvider).value ?? const <Account>[])
      if (!a.archived) a,
  ];
  final debts = wallets.where((a) => a.isDebt).length;
  final salary = ref.watch(salaryProvider);
  final hasIncome =
      (ref.watch(transactionsProvider).value ?? const <Transaction>[]).any(
        (t) => t.type == TransactionType.income,
      );
  final wishes = ref.watch(activeGoalsProvider);
  return {
    Readiness.wallet: wallets.length == debts
        ? null
        : [
            '${wallets.length - debts} dompet',
            if (debts > 0) '$debts utang',
          ].join(', '),
    Readiness.income: salary != null
        ? '${formatRupiah(salary.amount)}, berulang'
        : hasIncome
        ? 'Sudah ada yang tercatat'
        : null,
    Readiness.living: switch (me.livingCost) {
      final cost? => formatRupiah(cost),
      null => null,
    },
    Readiness.family: me.maritalStatus == null || me.hasChildren == null
        ? null
        : [
            me.maritalStatus == 'married' ? 'Menikah' : 'Lajang',
            me.hasChildren!
                ? 'punya anak'
                : me.plansChildren ?? false
                ? 'berencana punya anak'
                : 'belum berencana punya anak',
          ].join(', '),
    Readiness.dependants: switch (me.supportsOthers) {
      null => null,
      true => 'Ada',
      false => 'Tidak ada',
    },
    Readiness.employment: me.employment?.label,
    Readiness.emergency: ref.watch(emergencyGoalProvider) == null
        ? null
        : 'Sudah ada di Rencana',
    Readiness.wish: wishes.isEmpty
        ? null
        : wishes.map((g) => g.name).take(3).join(', '),
    Readiness.born: me.birthDate == null ? null : formatDate(me.birthDate!),
  };
});

/// The income that comes back.
final salaryProvider = Provider<Recurring?>(
  (ref) => (ref.watch(recurringProvider).value ?? const <Recurring>[])
      .where((r) => r.type == TransactionType.income)
      .firstOrNull,
);

final emergencyGoalProvider = Provider<Goal?>(
  (ref) => (ref.watch(goalsProvider).value ?? const <Goal>[])
      .where((g) => g.kind == GoalKind.emergency)
      .firstOrNull,
);

/// The goals that are being worked on, without the emergency fund.
final activeGoalsProvider = Provider<List<Goal>>(
  (ref) => [
    for (final g in ref.watch(goalsProvider).value ?? const <Goal>[])
      if (g.kind != GoalKind.emergency && g.status == GoalStatus.active) g,
  ],
);
