import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/format.dart';
import '../../../shared/amount_text.dart';
import '../../../shared/display.dart';
import '../../../shared/inputs.dart';
import '../../../shared/motion.dart';
import '../../../shared/surfaces.dart';
import '../../../shared/theme.dart';
import '../../profile/state/me_view_model.dart';
import '../data/memory.dart';
import '../state/memories_view_model.dart';

/// What an answer would like to remember, each for the user to save or ignore.
class MemoryCards extends StatelessWidget {
  const MemoryCards(this.proposals, {super.key});

  final List<MemoryProposal> proposals;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final proposal in proposals) ...[
        const Divider(height: 17),
        _Proposal(proposal, key: ValueKey(proposal.id)),
      ],
    ],
  );
}

class _Proposal extends ConsumerStatefulWidget {
  const _Proposal(this.proposal, {super.key});

  final MemoryProposal proposal;

  @override
  ConsumerState<_Proposal> createState() => _ProposalState();
}

class _ProposalState extends ConsumerState<_Proposal> {
  bool _busy = false;
  String? _error;

  Future<void> _save() async {
    final proposal = widget.proposal;
    setState(() {
      _busy = true;
      _error = null;
    });
    final messenger = ScaffoldMessenger.of(context);
    String? error;
    if (proposal.livingCost case final cost?) {
      final saved = await ref
          .read(profileFormProvider.notifier)
          .save(emergency: {'living_cost': cost});
      if (!saved) {
        error = mounted ? ref.read(profileFormProvider).error?.message : null;
        error ??= 'Belum tersimpan. Coba lagi.';
      }
    } else {
      try {
        await ref
            .read(memoriesProvider.notifier)
            .add(proposal.id, proposal.content);
      } on ApiException catch (failure) {
        error = failure.fields['content'] ?? failure.message;
      }
    }
    if (error == null) {
      unawaited(HapticFeedback.mediumImpact());
      showMessage(
        messenger,
        proposal.livingCost == null
            ? 'ARTA akan mengingatnya.'
            : 'Biaya hidup tersimpan.',
      );
    }
    if (mounted) {
      setState(() {
        _busy = false;
        _error = error;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final proposal = widget.proposal;
    // Held for the error of a living cost.
    ref.watch(profileFormProvider);
    final cost = ref.watch(meProvider.select((me) => me?.livingCost)) ?? 0;
    final memories = ref.watch(memoriesProvider);
    final saved = switch (proposal.livingCost) {
      final proposed? => proposed == cost,
      null => memories.value?.any((m) => m.id == proposal.id) ?? false,
    };
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        IconLine(
          saved ? Icons.check_circle_outline_rounded : Icons.bookmark_rounded,
          saved ? 'Diingat ARTA' : 'Usulan untuk diingat, belum tersimpan',
        ),
        if (proposal.livingCost case final proposed?) ...[
          FactRow('Biaya hidup sebulan', formatRupiah(proposed)),
          if (!saved && cost > 0) FactRow('Sekarang', formatRupiah(cost)),
        ] else
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: AmountText(
              maskText(proposal.content),
              style: text.titleMedium,
            ),
          ),
        if (!saved)
          Text(
            proposal.livingCost == null
                ? 'Bila disimpan, Tanya ARTA membacanya di setiap percakapan.'
                : 'Bila disimpan, angka ini dipakai untuk rencana Anda dan '
                      'dibaca Tanya ARTA.',
            style: text.bodySmall?.copyWith(color: artaColors.onSurfaceVariant),
          ),
        if (_error case final error?)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: ErrorLine(error),
          ),
        const SizedBox(height: 10),
        Pressable(
          child: saved
              ? FilledButton(
                  style: quietButton,
                  onPressed: () => context.go('/akun/ingatan'),
                  child: const Text('Lihat yang diingat'),
                )
              : FilledButton(
                  // Until the list is here it may have been saved already.
                  onPressed: _busy || memories.isLoading && !memories.hasValue
                      ? null
                      : () => unawaited(_save()),
                  child: const Text('Simpan'),
                ),
        ),
      ],
    );
  }
}
