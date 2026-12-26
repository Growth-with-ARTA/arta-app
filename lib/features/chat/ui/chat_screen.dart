import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/format.dart';
import '../../../shared/display.dart';
import '../../../shared/page.dart';
import '../../../shared/surfaces.dart';
import '../../../shared/sync_widgets.dart';
import '../../profile/state/me_view_model.dart';
import '../../profile/ui/ai_consent.dart';
import '../data/chat_repository.dart';
import '../state/chat_view_model.dart';
import 'composer.dart';

const aiCaveat = 'AI bisa keliru, dan jawabannya bukan nasihat keuangan.';

/// Keeps the conversations in view beside the open one on a wide screen.
class ChatLayout extends StatelessWidget {
  const ChatLayout({super.key, required this.selectedId, required this.child});

  final String? selectedId;
  final Widget child;

  @override
  Widget build(BuildContext context) => TwoPanes(
    listWidth: 380,
    list: _ConversationList(selectedId),
    child: child,
  );
}

class _ConversationList extends ConsumerWidget {
  const _ConversationList(this.selectedId);

  final String? selectedId;

  @override
  Widget build(BuildContext context, WidgetRef ref) => ArtaPage(
    title: 'Percakapan',
    onRefresh: () => ref.refresh(conversationsProvider.future),
    children: [
      Panel(
        padding: EdgeInsets.zero,
        child: PanelRow(
          leading: const IconTile(Icons.add_rounded),
          title: 'Percakapan baru',
          opensPage: false,
          selected: selectedId == null,
          onTap: () => context.go('/tanya'),
        ),
      ),
      _Conversations(selectedId: selectedId),
    ],
  );
}

/// The earlier ones, also without consent, because they stay the user's to
/// read and delete.
class _Conversations extends ConsumerWidget {
  const _Conversations({this.selectedId});

  final String? selectedId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final conversations = ref.watch(conversationsProvider);
    if (conversations.value case final items?) {
      if (items.isEmpty) return const SizedBox.shrink();
      return PanelGroup(
        'Percakapan',
        children: [
          for (final item in items)
            _ConversationRow(item, selected: item.id == selectedId),
        ],
      );
    }
    if (conversations.isLoading) return const ListSkeleton();
    return ErrorPanel(
      message: switch (conversations.error) {
        ApiException(:final message) => message,
        _ => 'Terjadi kesalahan. Coba lagi.',
      },
      onRetry: () => ref.invalidate(conversationsProvider),
    );
  }
}

/// Questions about one's own money: a new one, and the earlier ones.
class ChatScreen extends ConsumerWidget {
  const ChatScreen({super.key});

  static const _examples = [
    (
      Icons.pie_chart_rounded,
      'Ke mana uang saya paling banyak pergi bulan ini?',
    ),
    (Icons.speed_rounded, 'Apakah anggaran saya masih aman?'),
    (Icons.shield_rounded, 'Dana darurat saya cukup untuk berapa bulan?'),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final agreed = ref.watch(meProvider.select((me) => me?.aiEnabled ?? false));

    void ask(String question) {
      final id = const Uuid().v4();
      unawaited(ref.read(chatProvider(id).notifier).ask(question));
      context.go('/tanya/$id');
    }

    return ArtaPage(
      // Starts at the top again: this page is much shorter than the question.
      key: ValueKey(agreed),
      title: 'Tanya ARTA',
      status: agreed
          ? const IconLine(Icons.info_outline_rounded, aiCaveat)
          : null,
      onRefresh: () => ref.refresh(conversationsProvider.future),
      children: [
        if (agreed) ...[
          Panel(child: Composer(onAsk: ask)),
          PanelGroup(
            'Contoh pertanyaan',
            children: [
              for (final (icon, question) in _examples)
                PanelRow(
                  leading: IconTile(icon),
                  title: question,
                  onTap: () => ask(question),
                ),
            ],
          ),
        ] else
          const AiConsent(),
        // A wide screen has them beside this.
        if (!hasTwoPanes(context)) const _Conversations(),
      ],
    );
  }
}

class _ConversationRow extends StatelessWidget {
  const _ConversationRow(this.conversation, {required this.selected});

  final Conversation conversation;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final at = conversation.updatedAt;
    return PanelRow(
      leading: const IconTile(Icons.forum_rounded),
      title: maskText(conversation.title),
      selected: selected,
      subtitle: '${formatDay(at, today: DateTime.now())}, ${formatTime(at)}',
      onTap: () => context.go('/tanya/${conversation.id}'),
    );
  }
}
