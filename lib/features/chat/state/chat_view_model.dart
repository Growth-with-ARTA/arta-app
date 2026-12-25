import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/session/session_view_model.dart';
import '../../../core/sync/sync_view_model.dart';
import '../data/chat_repository.dart';

final conversationsProvider =
    AsyncNotifierProvider.autoDispose<
      ConversationsViewModel,
      List<Conversation>
    >(ConversationsViewModel.new);

class ConversationsViewModel extends AsyncNotifier<List<Conversation>> {
  @override
  Future<List<Conversation>> build() =>
      ref.watch(chatRepositoryProvider).conversations();
}

class ChatState {
  const ChatState({
    this.messages = const [],
    this.loading = false,
    this.busy = false,
    this.partial = '',
    this.tool,
    this.error,
    this.arrived,
  });

  final List<ChatMessage> messages;
  final bool loading;

  /// While the last question is being answered.
  final bool busy;

  /// The answer so far, and what ARTA is looking up when there is none yet.
  final String partial;
  final String? tool;

  final ApiException? error;

  /// The answer that came in just now, rather than from the history.
  final String? arrived;
}

/// One conversation, by the id that this app gave it.
final chatProvider = NotifierProvider.autoDispose
    .family<ChatViewModel, ChatState, String>(ChatViewModel.new);

class ChatViewModel extends Notifier<ChatState> {
  ChatViewModel(this.id);

  final String id;
  CancelToken? _cancel;

  @override
  ChatState build() {
    ref.watch(chatRepositoryProvider);
    ref.onDispose(() => _cancel?.cancel());
    // After the first question of a new conversation, which has no history.
    unawaited(Future.microtask(load));
    return const ChatState(loading: true);
  }

  Future<void> load() async {
    if (!ref.mounted || state.messages.isNotEmpty) return;
    state = const ChatState(loading: true);
    ChatState loaded;
    try {
      loaded = ChatState(
        messages: await ref.read(chatRepositoryProvider).messages(id),
      );
    } on ApiException catch (error) {
      loaded = ChatState(error: error);
    }
    if (ref.mounted && state.messages.isEmpty) state = loaded;
  }

  Future<void> ask(String content) =>
      _send(ChatMessage.question(const Uuid().v4(), content));

  /// Asks the last question again. The same id keeps it from being stored
  /// twice, and brings back an answer that got lost on its way.
  Future<void> retry() => _send(state.messages.last);

  void stop() => _cancel?.cancel();

  Future<void> _send(ChatMessage question) async {
    if (state.busy) return;
    // The answer goes on when the user looks at another screen meanwhile.
    final link = ref.keepAlive();
    final cancel = _cancel = CancelToken();
    // By the container, because nobody may be watching this provider then.
    final account = ref.container.listen(
      sessionProvider.select((s) => s.userId),
      (_, _) => cancel.cancel(),
    );
    final messages = [
      for (final message in state.messages)
        if (message.id != question.id) message,
      question,
    ];
    state = ChatState(messages: messages, busy: true);
    try {
      final events = ref.read(chatRepositoryProvider).ask(id, question, cancel);
      await for (final event in events) {
        if (!ref.mounted) return;
        state = switch (event) {
          LookingUp(:final tool) => ChatState(
            messages: messages,
            busy: true,
            tool: tool,
          ),
          AnswerPiece(:final text) => ChatState(
            messages: messages,
            busy: true,
            partial: state.partial + text,
          ),
          Answered(:final message) => ChatState(
            messages: [...messages, message],
            arrived: message.id,
          ),
        };
      }
    } on ApiException catch (error) {
      if (!ref.mounted) return;
      state = ChatState(
        messages: messages,
        error: cancel.isCancelled
            ? const ApiException('stopped', 'Jawabannya Anda hentikan.')
            : error,
      );
      // Withdrawn on another device, so this one has to hear of it.
      if (error.code == 'ai_consent_required') {
        unawaited(ref.read(syncProvider.notifier).sync());
      }
    } finally {
      account.close();
      link.close();
      if (ref.mounted) ref.invalidate(conversationsProvider);
    }
  }

  Future<void> rename(String title) async {
    await ref.read(chatRepositoryProvider).rename(id, title);
    if (ref.mounted) ref.invalidate(conversationsProvider);
  }

  /// Deletes the conversation on the server, for good.
  Future<void> delete() async {
    stop();
    try {
      await ref.read(chatRepositoryProvider).delete(id);
    } on ApiException catch (error) {
      // Gone already, on another device or because nothing was ever answered.
      if (error.status != 404) rethrow;
    }
    if (ref.mounted) ref.invalidate(conversationsProvider);
  }
}
