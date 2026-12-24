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
    final conversations = ref.watch(conversationsProvider);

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
        // Also without consent, because they stay the user's to read and delete.
        if (conversations.value case final items?) ...[
          if (items.isNotEmpty)
            PanelGroup(
              'Percakapan',
              children: [for (final item in items) _ConversationRow(item)],
            ),
        ] else if (conversations.error case final error?
            when !conversations.isLoading)
          ErrorPanel(
            message: error is ApiException
                ? error.message
                : 'Terjadi kesalahan. Coba lagi.',
            onRetry: () => ref.invalidate(conversationsProvider),
          )
        else if (agreed)
          const ListSkeleton(),
      ],
    );
  }
}

class _ConversationRow extends StatelessWidget {
  const _ConversationRow(this.conversation);

  final Conversation conversation;

  @override
  Widget build(BuildContext context) {
    final at = conversation.updatedAt;
    return PanelRow(
      leading: const IconTile(Icons.forum_rounded),
      title: conversation.title,
      subtitle: '${formatDay(at, today: DateTime.now())}, ${formatTime(at)}',
      onTap: () => context.go('/tanya/${conversation.id}'),
    );
  }
}
