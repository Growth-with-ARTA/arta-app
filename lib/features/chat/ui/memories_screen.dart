import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/format.dart';
import '../../../shared/display.dart';
import '../../../shared/inputs.dart';
import '../../../shared/motion.dart';
import '../../../shared/page.dart';
import '../../../shared/surfaces.dart';
import '../../../shared/sync_widgets.dart';
import '../../../shared/theme.dart';
import '../../profile/state/me_view_model.dart';
import '../../profile/ui/living_cost.dart';
import '../../profile/ui/situation_fields.dart';
import '../data/memory.dart';
import '../state/memories_view_model.dart';

/// Everything that Tanya ARTA carries from one conversation into the next, to
/// read, correct, and take away.
class MemoriesScreen extends ConsumerWidget {
  const MemoriesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final memories = ref.watch(memoriesProvider);
    final me = ref.watch(meProvider);
    void open([Memory? memory]) =>
        unawaited(showArtaSheet<void>(context, (_) => _MemorySheet(memory)));
    return ArtaPage(
      title: 'Yang ARTA tahu tentang Anda',
      backTo: '/akun/ai',
      note: me?.aiEnabled ?? true
          ? 'Tanya ARTA membaca ini setiap kali Anda bertanya. Hanya yang Anda '
                'simpan yang ada di sini.'
          : 'Anda belum menyetujui AI, jadi isi halaman ini tidak dikirim ke '
                'mana pun.',
      onRefresh: () => ref.refresh(memoriesProvider.future),
      children: [
        PanelColumns(
          children: [
            if (memories.value case final items?)
              if (items.isEmpty)
                EmptyPanel(
                  icon: Icons.bookmark_rounded,
                  text:
                      'Belum ada yang diingat. Tulis hal yang tidak ingin Anda '
                      'ulangi, misalnya cara Anda membagi gaji.',
                  action: Pressable(
                    child: FilledButton(
                      onPressed: open,
                      child: const Text('Tambah'),
                    ),
                  ),
                )
              else
                PanelGroup(
                  'Anda simpan',
                  children: [
                    for (final item in items)
                      PanelRow(
                        leading: const IconTile(Icons.bookmark_rounded),
                        title: maskText(item.content),
                        subtitle: 'Disimpan ${formatDate(item.updatedAt)}',
                        onTap: () => open(item),
                      ),
                    PanelRow(
                      leading: const IconTile(Icons.add_rounded),
                      title: 'Tambah',
                      opensPage: false,
                      onTap: open,
                    ),
                  ],
                )
            else if (memories.isLoading)
              const ListSkeleton()
            else
              ErrorPanel(
                message: switch (memories.error) {
                  ApiException(:final message) => message,
                  _ => 'Terjadi kesalahan. Coba lagi.',
                },
                onRetry: () => ref.invalidate(memoriesProvider),
              ),
            if (me != null)
              PanelGroup(
                'Dari profil Anda',
                children: [
                  PanelRow(
                    leading: const IconTile(Icons.shopping_basket_rounded),
                    title: 'Biaya hidup sebulan',
                    subtitle: switch (me.livingCost ?? 0) {
                      0 => 'Belum diisi',
                      final cost => formatRupiah(cost),
                    },
                    onTap: () => unawaited(showLivingCost(context)),
                  ),
                  PanelRow(
                    leading: const IconTile(Icons.work_rounded),
                    title: 'Penghasilan ke depan',
                    subtitle: me.incomeNote.isEmpty
                        ? 'Belum diisi'
                        : maskText(me.incomeNote),
                    onTap: () => unawaited(
                      showArtaSheet<void>(context, (_) => SituationSheet(me)),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ],
    );
  }
}

/// Writes a new one, or changes or forgets one.
class _MemorySheet extends ConsumerStatefulWidget {
  const _MemorySheet(this.memory);

  final Memory? memory;

  @override
  ConsumerState<_MemorySheet> createState() => _MemorySheetState();
}

class _MemorySheetState extends ConsumerState<_MemorySheet> {
  late final _content = TextEditingController(text: widget.memory?.content);

  /// Kept for another try, so an answer that got lost adds nothing twice.
  late final _id = widget.memory?.id ?? const Uuid().v4();
  bool _busy = false;
  bool _asksToForget = false;
  String? _error;

  @override
  void dispose() {
    _content.dispose();
    super.dispose();
  }

  Future<void> _send(
    Future<void> Function(MemoriesViewModel) change,
    String done,
  ) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final messenger = ScaffoldMessenger.of(context);
    try {
      await change(ref.read(memoriesProvider.notifier));
      if (mounted) Navigator.of(context).pop();
      showMessage(messenger, done);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = error.fields['content'] ?? error.message;
      });
    }
  }

  void _save() {
    final content = _content.text.trim();
    if (content.isEmpty) {
      setState(() => _error = 'Tulis dulu yang perlu diingat.');
      return;
    }
    unawaited(
      _send(
        (memories) => widget.memory == null
            ? memories.add(_id, content)
            : memories.change(_id, content),
        'ARTA akan mengingatnya.',
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    if (_asksToForget) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: gap,
        children: [
          Text('Lupakan ini?', style: text.displaySmall),
          Text(
            'Tanya ARTA tidak membacanya lagi. Percakapan yang pernah '
            'menyebutnya tetap ada.',
            style: text.bodyMedium?.copyWith(
              color: artaColors.onSurfaceVariant,
            ),
            textAlign: prose(context),
          ),
          if (_error case final error?) ErrorLine(error),
          const SizedBox(height: 4),
          Pressable(
            child: FilledButton(
              style: dangerButton,
              onPressed: _busy
                  ? null
                  : () => unawaited(
                      _send((memories) => memories.remove(_id), 'Dilupakan.'),
                    ),
              child: const Text('Ya, lupakan'),
            ),
          ),
          Pressable(
            child: FilledButton(
              style: quietButton,
              onPressed: _busy
                  ? null
                  : () => setState(() => _asksToForget = false),
              child: const Text('Batal'),
            ),
          ),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: gap,
      children: [
        Semantics(
          header: true,
          child: Text(
            widget.memory == null ? 'Apa yang perlu diingat?' : 'Ubah',
            style: text.headlineSmall,
          ),
        ),
        TextField(
          controller: _content,
          autofocus: widget.memory == null,
          maxLength: Memory.longest,
          minLines: 2,
          maxLines: 5,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(
            labelText: 'Yang perlu diingat',
            helperText:
                'Dikirim ke AI setiap kali Anda bertanya. Jangan menulis '
                'password atau nomor kartu.',
            helperMaxLines: 4,
            errorText: _error,
            errorMaxLines: 4,
          ),
        ),
        Pressable(
          child: FilledButton(
            onPressed: _busy ? null : _save,
            child: const Text('Simpan'),
          ),
        ),
        if (widget.memory != null)
          Pressable(
            child: FilledButton(
              style: quietButton,
              onPressed: _busy
                  ? null
                  : () => setState(() {
                      _error = null;
                      _asksToForget = true;
                    }),
              child: const Text('Lupakan'),
            ),
          ),
      ],
    );
  }
}
