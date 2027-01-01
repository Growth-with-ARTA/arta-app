import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:skeletonizer/skeletonizer.dart';

import '../../../core/format.dart';
import '../../../core/sync/sync_view_model.dart';
import '../../../shared/amount_text.dart';
import '../../../shared/credits.dart';
import '../../../shared/display.dart';
import '../../../shared/motion.dart';
import '../../../shared/page.dart';
import '../../../shared/surfaces.dart';
import '../../../shared/sync_widgets.dart';
import '../../../shared/theme.dart';
import '../../accounts/data/account.dart';
import '../../accounts/state/accounts_view_model.dart';
import '../../accounts/ui/account_form.dart';
import '../../overview/data/overview.dart';
import '../../plan/data/goal.dart';
import '../../plan/state/goals_view_model.dart';
import '../../plan/ui/emergency_form.dart';
import '../../profile/ui/living_cost.dart';
import '../../transactions/ui/record_form.dart';
import '../state/ladder_view_model.dart';

/// The way in, on Wawasan.
class LadderEntry extends ConsumerWidget {
  const LadderEntry({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(ladderProvider)?.current.kind;
    return PanelRow(
      leading: const IconTile(Icons.stairs_rounded),
      title: '7 Tangga',
      subtitle: current == null
          ? 'Posisi Anda dan syarat tiap tangga'
          : 'Tangga ${current.number}, ${current.label}',
      onTap: () => context.go('/wawasan/7-tangga'),
    );
  }
}

/// Where the user stands on the 7 Tangga, and what each step asks.
class LadderScreen extends ConsumerWidget {
  const LadderScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ladder = ref.watch(ladderProvider);
    final sync = ref.watch(syncProvider);
    return ArtaPage(
      title: '7 Tangga',
      backTo: '/wawasan',
      status: const SyncStatus(),
      onRefresh: ref.read(syncProvider.notifier).sync,
      children: [
        if (ladder == null)
          sync.busy
              ? const _Skeleton()
              : ErrorPanel(
                  message:
                      sync.error?.message ??
                      '7 Tangga belum tersedia dari server. Coba lagi nanti.',
                  onRetry: () =>
                      unawaited(ref.read(syncProvider.notifier).sync()),
                )
        else
          PanelColumns(
            children: [
              _Current(ladder),
              PanelGroup(
                'Semua tangga',
                children: [
                  for (final step in ladder.steps)
                    _StepRow(step, ladder, key: ValueKey(step.kind)),
                ],
              ),
            ],
          ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
          child: Text(
            '$ladderCredit\n\nPosisi Anda dihitung ulang dari catatan terbaru, '
            'jadi bisa naik atau turun. ARTA bukan nasihat keuangan atau '
            'investasi.',
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: artaColors.onSurfaceVariant),
            textAlign: prose(context),
          ),
        ),
      ],
    );
  }
}

/// The step to work on, with what is missing and one thing to do about it.
class _Current extends ConsumerWidget {
  const _Current(this.ladder);

  final Ladder ladder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final quiet = text.bodySmall?.copyWith(color: artaColors.onSurfaceVariant);
    final step = ladder.current;
    final progress = step.progress;
    final action = _action(context, ref, step);
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 14,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            children: [
              Semantics(
                header: true,
                child: Text('Tangga saat ini', style: text.titleMedium),
              ),
              Text('${step.kind.number} dari 7', style: quiet),
            ],
          ),
          Text(step.kind.label, style: text.headlineSmall),
          if (progress != null) ...[
            FactRow(
              progress.percent == null ? 'Utang' : 'Progres',
              [
                _figures(step)!,
                if (progress.percent case final percent?)
                  formatPercent(percent),
              ].join(' · '),
            ),
            if (progress.percent case final percent?) ShareBar(percent),
          ],
          AmountText(_criterion(step.kind, ladder.emergency), style: quiet),
          if (_missing(step, ladder.emergency) case final missing?)
            IconLine(Icons.hourglass_empty_rounded, missing),
          if (action case (final label, final onPressed)?)
            Pressable(
              child: FilledButton(onPressed: onPressed, child: Text(label)),
            ),
        ],
      ),
    );
  }

  (String, VoidCallback)? _action(
    BuildContext context,
    WidgetRef ref,
    LadderStep step,
  ) {
    final wallets = [
      for (final a in ref.watch(accountsProvider).value ?? const <Account>[])
        if (!a.archived) a.role,
    ];
    final unknown = step.state == LadderState.unknown;
    final record = (
      'Catat transaksi',
      () => unawaited(showRecordForm(context)),
    );
    final open = ('Buka Dompet', () => context.go('/dompet'));
    (String, VoidCallback) make(String label, AccountRole role) =>
        (label, () => unawaited(showAccountForm(context, null, role)));
    return switch (step.kind) {
      StepKind.liquid
          when !wallets.contains(AccountRole.buffer) &&
              !wallets.contains(AccountRole.emergency) =>
        make('Buat dompet cadangan', AccountRole.buffer),
      StepKind.emergency when unknown && !ladder.emergency.isIncome => (
        'Isi biaya hidup',
        () => unawaited(showLivingCost(context)),
      ),
      StepKind.emergency || StepKind.investing when unknown => record,
      StepKind.emergency when !wallets.contains(AccountRole.emergency) => make(
        'Buat dompet dana darurat',
        AccountRole.emergency,
      ),
      StepKind.investing when !wallets.contains(AccountRole.investment) => make(
        'Buat dompet investasi',
        AccountRole.investment,
      ),
      StepKind.education when unknown => (
        'Isi di dana darurat',
        () => unawaited(
          showEmergencyForm(
            context,
            (ref.read(goalsProvider).value ?? const <Goal>[])
                .where((g) => g.isEmergency && g.status != GoalStatus.archived)
                .firstOrNull,
          ),
        ),
      ),
      StepKind.education => ('Buka Rencana', () => context.go('/rencana')),
      StepKind.giving => null,
      _ => open,
    };
  }
}

/// One of the seven. What the card above says is not said again.
class _StepRow extends StatelessWidget {
  const _StepRow(this.step, this.ladder, {super.key});

  final LadderStep step;
  final Ladder ladder;

  @override
  Widget build(BuildContext context) {
    final (icon, label, color) = switch (step.state) {
      _ when step == ladder.current => (
        Icons.stairs_rounded,
        'Tangga saat ini',
        artaColors.onSurface,
      ),
      LadderState.met => (
        Icons.check_circle_rounded,
        'Sudah terpenuhi',
        artaColors.tertiary,
      ),
      // It has no end, so it is not something that is still missing.
      _ when step.kind == StepKind.giving => (
        Icons.all_inclusive_rounded,
        'Terus berjalan',
        null,
      ),
      LadderState.open => (
        Icons.radio_button_unchecked_rounded,
        'Belum terpenuhi',
        null,
      ),
      LadderState.unknown => (
        Icons.hourglass_empty_rounded,
        'Belum bisa dinilai',
        null,
      ),
      LadderState.notApplicable => (
        Icons.remove_circle_outline_rounded,
        'Tidak berlaku',
        null,
      ),
    };
    final figures = step.state == LadderState.met && step.progress?.target == 0
        ? null // Nothing is left of a debt that is gone.
        : _figures(step);
    return MergeSemantics(
      child: PanelRow(
        leading: IconTile(icon, color: color),
        title: '${step.kind.number}. ${step.kind.label}',
        subtitle: [
          [label, ?figures].join(' · '),
          if (step.state == LadderState.notApplicable)
            step.kind == StepKind.mortgage
                ? 'Anda tidak punya dompet KPR.'
                : 'Anda tidak punya dan belum berencana punya anak.'
          else if (step != ladder.current) ...[
            _criterion(step.kind, ladder.emergency),
            ?_missing(step, ladder.emergency),
          ],
        ].join('\n'),
      ),
    );
  }
}

String? _figures(LadderStep step) => switch (step.progress) {
  null => null,
  (:final value, target: 0, percent: _) => 'Sisa ${formatRupiah(value)}',
  (:final value, :final target, percent: _) =>
    '${formatRupiah(value)} dari ${formatRupiah(target)}',
};

String _criterion(StepKind kind, EmergencyFigures fund) => switch (kind) {
  StepKind.liquid =>
    'Syaratnya saldo dompet Cadangan dan Dana darurat minimal Rp10 juta. Dompet '
        'Harian tidak dihitung.',
  StepKind.debts =>
    'Syaratnya semua utang selain KPR lunas. Kartu atau paylater yang selalu lunas '
        'tiap tagihan tidak dihitung.',
  StepKind.emergency =>
    'Syaratnya dana darurat minimal ${fund.multiplier} kali ${fund.basis} '
        'per periode, setelah Rp10 juta untuk tangga 1.',
  StepKind.investing =>
    'Syaratnya uang yang dipindahkan ke dompet Investasi selama 3 periode '
        'terakhir yang sudah berakhir, minimal 20% dari pendapatannya.',
  StepKind.education =>
    'Syaratnya ada tujuan pendidikan anak yang tercapai, atau yang diisi '
        'di periode ini atau dua periode sebelumnya.',
  StepKind.mortgage => 'Syaratnya tidak ada sisa di dompet KPR.',
  StepKind.giving =>
    'Tidak ada batas selesainya, jadi ARTA tidak pernah menandainya terpenuhi.',
};

/// What ARTA still has to know, if anything.
String? _missing(LadderStep step, EmergencyFigures fund) =>
    switch ((step.kind, step.state)) {
      (StepKind.emergency, LadderState.unknown) =>
        fund.isIncome
            ? 'Butuh satu periode yang sudah berakhir, dengan pendapatan yang '
                  'tercatat.'
            : 'Butuh biaya hidup sebulan, atau satu periode yang sudah '
                  'berakhir dengan kebutuhan yang tercatat.',
      (StepKind.emergency, _) when fund.isPartial && step.progress != null =>
        'Data belum lengkap, baru ${fund.periods} dari 3 periode.',
      (StepKind.investing, LadderState.unknown) =>
        'Butuh 3 periode yang sudah berakhir, dengan pemasukan yang tercatat.',
      (StepKind.education, LadderState.unknown) =>
        'ARTA belum tahu apakah Anda punya atau berencana punya anak. '
            'Pertanyaannya ada di dana darurat.',
      _ => null,
    };

/// The shape of the first card, so nothing jumps when the numbers arrive.
class _Skeleton extends StatelessWidget {
  const _Skeleton();

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Memuat 7 Tangga',
    excludeSemantics: true,
    child: Skeletonizer(
      effect: skeletonEffect(context),
      child: Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 14,
          children: [
            const Text('Tangga saat ini'),
            Text(
              StepKind.emergency.label,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const FactRow('Progres', 'Rp4.000.000 dari Rp12.000.000'),
            const ShareBar(33),
          ],
        ),
      ),
    ),
  );
}
