import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/format.dart';
import '../../../core/row_type.dart';
import '../../../core/sync/local_store.dart';
import '../../../shared/display.dart';
import '../../../shared/inputs.dart';
import '../../../shared/motion.dart';
import '../../../shared/page.dart';
import '../../../shared/surfaces.dart';
import '../../../shared/sync_widgets.dart';
import '../../../shared/theme.dart';
import '../../profile/state/me_view_model.dart';
import '../../transactions/data/prepared_transaction.dart';
import '../../transactions/data/transaction.dart';
import '../../transactions/state/transactions_view_model.dart';
import '../../transactions/ui/record_form.dart';
import '../data/chat_repository.dart';
import '../state/chat_view_model.dart';
import 'chat_screen.dart';
import 'composer.dart';

/// What ARTA reads, by the names that the API gives.
const _sources = {
  'get_overview': 'ringkasan periode',
  'get_account_balances': 'saldo dompet',
  'get_spending_by_category': 'pengeluaran per kategori',
  'search_transactions': 'transaksi',
  'get_budget_status': 'anggaran',
  'get_goals': 'tujuan',
  'get_health_indicators': 'indikator kesehatan',
  'get_ladder': '7 Tangga',
  'get_allocation_plan': 'rencana alokasi',
  'simulate_compounding': 'simulasi compounding',
  'search_knowledge': 'materi ARTA',
  'search_my_notes': 'catatan Anda',
};

/// Prepares something instead of reading it.
const _drafting = 'draft_transaction';

String _source(String tool) => _sources[tool] ?? 'data Anda';

/// One conversation: the newest at the bottom, just above where one writes.
class ConversationScreen extends ConsumerWidget {
  const ConversationScreen(this.id, {super.key});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Not the answer that is coming in, which would rebuild all of it.
    final (messages, loading, busy, error, arrived) = ref.watch(
      chatProvider(id)
          .select((s) => (s.messages, s.loading, s.busy, s.error, s.arrived)),
    );
    final agreed = ref.watch(meProvider.select((me) => me?.aiEnabled ?? false));
    final chat = ref.read(chatProvider(id).notifier);
    // A new one is not in the list yet.
    final title =
        ref.watch(
          conversationsProvider.select(
            (list) => list.value?.where((c) => c.id == id).firstOrNull?.title,
          ),
        ) ??
        messages.firstOrNull?.content ??
        'Percakapan';

    final Widget body;
    if (loading) {
      body = const SingleChildScrollView(child: ListSkeleton());
    } else if (messages.isEmpty) {
      body = SingleChildScrollView(
        child: error?.status == 404
            ? const EmptyPanel(
                icon: Icons.forum_rounded,
                text: 'Percakapan ini tidak ada, atau sudah dihapus.',
              )
            : ErrorPanel(
                message: error?.message ?? 'Terjadi kesalahan. Coba lagi.',
                onRetry: () => unawaited(chat.load()),
              ),
      );
    } else {
      body = SelectionArea(
        child: ListView(
          reverse: true,
          // Short ones start at the top.
          shrinkWrap: true,
          padding: const EdgeInsets.symmetric(vertical: 4),
          children: [
            Text(
              aiCaveat,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: artaColors.onSurfaceVariant),
            ),
            const SizedBox(height: gap),
            if (busy)
              _Answering(id)
            else if (messages.last.isQuestion)
              _Unanswered(
                error,
                onRetry: agreed ? () => unawaited(chat.retry()) : null,
              ),
            for (final message in messages.reversed)
              Padding(
                key: ValueKey(message.id),
                padding: const EdgeInsets.only(bottom: gap),
                child: message.isQuestion
                    ? _Question(message.content)
                    : _Answer(
                        message,
                        announced: message.id == arrived,
                        // A correction is a later draft of the same thing.
                        corrected:
                            messages
                                .lastWhere(
                                  (m) => m.draft?.id == message.draft?.id,
                                )
                                .id !=
                            message.id,
                      ),
              ),
          ],
        ),
      );
    }

    return Padding(
      padding: EdgeInsets.fromLTRB(
        pagePadding,
        12,
        pagePadding,
        // Room for the pill, or as much of it as the keyboard covers.
        max(12, 4 + MediaQuery.paddingOf(context).bottom),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          Row(
            spacing: gap,
            children: [
              if (!hasTwoPanes(context)) BackTo(() => context.go('/tanya')),
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
              ),
              if (messages.isNotEmpty) ...[
                IconButton(
                  tooltip: 'Ganti nama percakapan',
                  onPressed: () => showArtaSheet<void>(
                    context,
                    (_) => _RenameConversation(id, title),
                  ),
                  icon: const Icon(Icons.edit_rounded),
                ),
                IconButton(
                  tooltip: 'Hapus percakapan',
                  onPressed: () => showArtaSheet<void>(
                    context,
                    (_) => _DeleteConversation(
                      id,
                      onDeleted: () => context.go('/tanya'),
                    ),
                  ),
                  icon: const Icon(Icons.delete_outline_rounded),
                ),
              ],
            ],
          ),
          Expanded(
            child: Align(alignment: Alignment.topCenter, child: body),
          ),
          if (messages.isNotEmpty)
            if (agreed)
              Composer(
                onAsk: (question) => unawaited(chat.ask(question)),
                onStop: busy ? chat.stop : null,
              )
            else
              FilledButton(
                style: quietButton,
                onPressed: () => context.go('/akun/ai'),
                child: const Text('Setujui AI untuk bertanya lagi'),
              ),
        ],
      ),
    );
  }
}

/// The conversation fills the screen, but a line of text stays short enough to
/// read: about 85 letters.
class _Line extends StatelessWidget {
  const _Line({this.alignment = Alignment.centerLeft, required this.child});

  final Alignment alignment;
  final Widget child;

  @override
  Widget build(BuildContext context) => Align(
    alignment: alignment,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 720),
      child: child,
    ),
  );
}

class _Question extends StatelessWidget {
  const _Question(this.content);

  final String content;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Anda bertanya',
    child: Padding(
      padding: const EdgeInsets.only(left: 48),
      child: _Line(
        alignment: Alignment.centerRight,
        child: Panel(
          radius: 22,
          selected: true,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Text(content),
        ),
      ),
    ),
  );
}

class _Answer extends StatelessWidget {
  const _Answer(
    this.message, {
    required this.announced,
    required this.corrected,
  });

  final ChatMessage message;

  /// Read aloud once it is complete, not word by word while it comes in.
  final bool announced;

  /// Whether a later answer has the same draft, but better.
  final bool corrected;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'ARTA menjawab',
    liveRegion: announced,
    child: _Line(
      child: Panel(
        radius: 22,
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 10,
          children: [
            Text(message.content),
            if (message.draft case final draft?)
              if (corrected)
                const IconLine(
                  Icons.edit_note_rounded,
                  'Draf ini diganti yang di bawah.',
                )
              else
                _Draft(draft),
            if (message.citations.isNotEmpty)
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final citation in message.citations)
                    _CitationRow(citation),
                ],
              ),
            if (message.isCut)
              IconLine(
                Icons.content_cut_rounded,
                'Jawabannya terlalu panjang dan terpotong di sini.',
                color: artaColors.secondary,
              ),
            if (message.tools.where((t) => t != _drafting).toList()
                case final read when read.isNotEmpty)
              IconLine(
                Icons.dataset_rounded,
                'Dari data ARTA: ${read.map(_source).toSet().join(', ')}',
              ),
          ],
        ),
      ),
    ),
  );
}

/// A transaction that only counts once the user saves it, or what became of it.
class _Draft extends ConsumerWidget {
  const _Draft(this.draft);

  final PreparedTransaction draft;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final names = ref.watch(namesProvider);
    // With what was undone, which transactionsProvider leaves out.
    final rows = ref.watch(localRowsProvider(RowType.transaction)).value;
    final row = rows?.where((r) => r.id == draft.id).firstOrNull;
    final recorded = row == null ? null : Transaction(row);
    final saved = recorded?.deleted ?? true ? null : recorded;
    const missing = 'Belum diisi';
    final facts = saved != null
        ? names.facts(saved)
        : [
            (
              draft.type.label,
              draft.amount == null ? missing : formatRupiah(draft.amount!),
            ),
            (
              'Kategori',
              draft.categoryId == null
                  ? missing
                  : names.category(draft.categoryId),
            ),
            (
              'Dompet',
              draft.accountId == null
                  ? missing
                  : names.account(draft.accountId),
            ),
            ('Tanggal', formatDate(draft.day)),
            if (draft.merchant.isNotEmpty) ('Tempat', draft.merchant),
            if (draft.note.isNotEmpty) ('Catatan', draft.note),
          ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Divider(height: 17),
        IconLine(
          saved == null
              ? Icons.edit_note_rounded
              : Icons.check_circle_outline_rounded,
          saved == null ? 'Draf, belum tersimpan' : 'Tersimpan di Transaksi',
        ),
        for (final (label, value) in facts) FactRow(label, value),
        const SizedBox(height: 8),
        Pressable(
          child: saved == null
              ? FilledButton(
                  // Until the rows are here it may have been saved already.
                  onPressed: rows == null
                      ? null
                      : () => unawaited(
                          showPreparedForm(
                            context,
                            draft,
                            only: recorded?.type,
                          ),
                        ),
                  child: const Text('Periksa dan simpan'),
                )
              : FilledButton(
                  style: quietButton,
                  onPressed: () => context.go('/transaksi/${saved.id}'),
                  child: const Text('Buka transaksi'),
                ),
        ),
      ],
    );
  }
}

/// One source under an answer; the whole line opens it.
class _CitationRow extends StatelessWidget {
  const _CitationRow(this.citation);

  final Citation citation;

  @override
  Widget build(BuildContext context) {
    final small = Theme.of(context).textTheme.bodySmall;
    return Semantics(
      button: true,
      label: 'Sumber ${citation.number}: ${citation.title}',
      excludeSemantics: true,
      onTap: () => _open(context),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _open(context),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              spacing: 8,
              children: [
                Text(
                  '[${citation.number}]',
                  style: small?.copyWith(color: artaColors.onSurfaceVariant),
                ),
                Expanded(
                  child: Text(
                    citation.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: small,
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 20,
                  color: artaColors.outline,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _open(BuildContext context) => unawaited(
    showArtaSheet<void>(
      context,
      (_) => _Source(citation, router: GoRouter.of(context)),
    ),
  );
}

class _Source extends StatelessWidget {
  const _Source(this.citation, {required this.router});

  final Citation citation;

  /// Of the conversation: a sheet lies above it.
  final GoRouter router;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: gap,
      children: [
        Semantics(
          header: true,
          child: Text(citation.title, style: text.titleLarge),
        ),
        SelectableText(citation.text, textAlign: prose(context)),
        Text(
          'Isinya seperti saat jawaban ini dibuat.',
          style: text.bodySmall?.copyWith(color: artaColors.onSurfaceVariant),
        ),
        if (citation.kind == 'note')
          Pressable(
            child: FilledButton(
              style: quietButton,
              onPressed: () {
                Navigator.of(context).pop();
                router.go('/transaksi/${citation.sourceId}');
              },
              child: const Text('Buka transaksi'),
            ),
          ),
      ],
    );
  }
}

/// The answer as it comes in.
class _Answering extends ConsumerWidget {
  const _Answering(this.id);

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (partial, tool) = ref.watch(
      chatProvider(id).select((s) => (s.partial, s.tool)),
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: gap),
      child: _Line(
        child: Panel(
          radius: 22,
          padding: const EdgeInsets.all(16),
          child: partial.isEmpty
              ? Semantics(
                  liveRegion: true,
                  child: Row(
                    spacing: gap,
                    children: [
                      const SizedBox.square(
                        dimension: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                      Expanded(
                        child: Text(
                          tool == null
                              ? 'Menyusun jawaban'
                              : tool == 'check_figures'
                              ? 'Memeriksa angkanya'
                              : tool == _drafting
                              ? 'Menyiapkan draf'
                              : 'Membaca ${_source(tool)}',
                          style: TextStyle(color: artaColors.onSurfaceVariant),
                        ),
                      ),
                    ],
                  ),
                )
              : ExcludeSemantics(child: Text(partial)),
        ),
      ),
    );
  }
}

/// Under a question without an answer: why, and another try.
class _Unanswered extends StatelessWidget {
  const _Unanswered(this.error, {required this.onRetry});

  final ApiException? error;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final error = this.error;
    return Padding(
      padding: const EdgeInsets.only(bottom: gap),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        spacing: 4,
        children: [
          if (error == null || error.code == 'stopped')
            Text(
              error?.message ?? 'Pertanyaan ini belum terjawab.',
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: artaColors.onSurfaceVariant),
            )
          else
            DefaultTextStyle.merge(
              textAlign: TextAlign.end,
              child: ErrorLine(error.fields['content'] ?? error.message),
            ),
          if (onRetry != null)
            Pressable(
              child: FilledButton(
                style: quietButton,
                onPressed: onRetry,
                child: const Text('Coba lagi'),
              ),
            ),
        ],
      ),
    );
  }
}

class _RenameConversation extends ConsumerStatefulWidget {
  const _RenameConversation(this.id, this.title);

  final String id;
  final String title;

  @override
  ConsumerState<_RenameConversation> createState() =>
      _RenameConversationState();
}

class _RenameConversationState extends ConsumerState<_RenameConversation> {
  /// The most the server takes.
  static const _longest = 60;

  late final _name = TextEditingController(
    text: widget.title.characters.take(_longest).toString(),
  );
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    if (_busy) return;
    if (name.isEmpty) {
      setState(() => _error = 'Tulis nama percakapannya.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(chatProvider(widget.id).notifier).rename(name);
      if (mounted) Navigator.of(context).pop();
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = error.fields['title'] ?? error.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: gap,
    children: [
      Semantics(
        header: true,
        child: Text(
          'Ganti nama percakapan',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
      ),
      TextField(
        controller: _name,
        autofocus: true,
        maxLength: _longest,
        textCapitalization: TextCapitalization.sentences,
        textInputAction: TextInputAction.done,
        onEditingComplete: _save,
        decoration: InputDecoration(
          labelText: 'Nama percakapan',
          errorText: _error,
          errorMaxLines: 4,
          counterText: '',
        ),
      ),
      Pressable(
        child: FilledButton(
          onPressed: _busy ? null : _save,
          child: const Text('Simpan'),
        ),
      ),
    ],
  );
}

class _DeleteConversation extends ConsumerStatefulWidget {
  const _DeleteConversation(this.id, {required this.onDeleted});

  final String id;
  final VoidCallback onDeleted;

  @override
  ConsumerState<_DeleteConversation> createState() =>
      _DeleteConversationState();
}

class _DeleteConversationState extends ConsumerState<_DeleteConversation> {
  bool _busy = false;
  String? _error;

  Future<void> _delete() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(chatProvider(widget.id).notifier).delete();
      if (!mounted) return;
      Navigator.of(context).pop();
      widget.onDeleted();
      showMessage(messenger, 'Percakapan dihapus.');
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = error.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: gap,
      children: [
        Text('Hapus percakapan ini?', style: text.displaySmall),
        Text(
          'Semua pertanyaan dan jawabannya hilang dari akun Anda dan tidak '
          'bisa dikembalikan. Catatan keuangan Anda tidak berubah.',
          style: text.bodyMedium?.copyWith(color: artaColors.onSurfaceVariant),
          textAlign: prose(context),
        ),
        if (_error case final error?) ErrorLine(error),
        const SizedBox(height: 4),
        Pressable(
          child: FilledButton(
            style: dangerButton,
            onPressed: _busy ? null : _delete,
            child: const Text('Ya, hapus'),
          ),
        ),
        Pressable(
          child: FilledButton(
            style: quietButton,
            onPressed: _busy ? null : () => Navigator.of(context).pop(),
            child: const Text('Batal'),
          ),
        ),
      ],
    );
  }
}
