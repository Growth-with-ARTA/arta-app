import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/api/auth_interceptor.dart';
import '../../../core/session/session_view_model.dart';
import '../../transactions/data/prepared_transaction.dart';
import 'memory.dart';

final chatRepositoryProvider = Provider<ChatRepository>(
  (ref) => ChatRepository(
    ref.watch(authorizedDioProvider),
    ref.watch(streamingDioProvider),
    ref.watch(sessionProvider.select((s) => s.userId)),
  ),
);

class Conversation {
  Conversation.fromJson(Map<String, dynamic> json)
    : id = json['id'] as String,
      title = json['title'] as String,
      updatedAt = DateTime.parse(json['updated_at'] as String).toLocal();

  final String id;
  final String title;
  final DateTime updatedAt;
}

/// What an answer points to as `[n]`, as it was when the answer was made.
class Citation {
  Citation.fromJson(Map<String, dynamic> json)
    : number = json['n'] as int,
      kind = json['kind'] as String,
      sourceId = json['source_id'] as String,
      title = (json['title'] as String).replaceFirst('Materi: ', ''),
      text = json['text'] as String;

  final int number;

  /// `knowledge`, `note`, `period_summary`, or `web`.
  final String kind;

  /// For a note, the id of its transaction; for the web, the address.
  final String sourceId;
  final String title;
  final String text;
}

class ChatMessage {
  const ChatMessage.question(this.id, this.content)
    : isQuestion = true,
      tools = const [],
      citations = const [],
      drafts = const [],
      memories = const [],
      isCut = false;

  ChatMessage.fromJson(Map<String, dynamic> json)
    : id = json['id'] as String,
      isQuestion = json['role'] == 'user',
      content = json['content'] as String,
      tools = [for (final name in json['tools'] as List) name as String],
      citations = [
        for (final item in json['citations'] as List? ?? const [])
          Citation.fromJson(item as Map<String, dynamic>),
      ],
      drafts = [
        for (final item in json['drafts'] as List? ?? const [])
          PreparedTransaction.fromJson(item as Map<String, dynamic>),
      ],
      memories = [
        for (final item in json['memories'] as List? ?? const [])
          MemoryProposal.fromJson(item as Map<String, dynamic>),
      ],
      isCut = json['cut'] as bool;

  final String id;
  final bool isQuestion;
  final String content;

  /// What the answer looked up, by the names of the API.
  final List<String> tools;

  /// The sources that [content] points to.
  final List<Citation> citations;

  /// Transactions to look at and save.
  final List<PreparedTransaction> drafts;

  /// What ARTA would like to remember.
  final List<MemoryProposal> memories;

  /// Whether the answer stopped at its longest length.
  final bool isCut;
}

/// What arrives while ARTA answers.
sealed class AnswerEvent {
  const AnswerEvent();
}

/// ARTA looks something up. What it said before is not part of the answer.
class LookingUp extends AnswerEvent {
  const LookingUp(this.tool);

  final String tool;
}

class AnswerPiece extends AnswerEvent {
  const AnswerPiece(this.text);

  final String text;
}

class Answered extends AnswerEvent {
  const Answered(this.message);

  final ChatMessage message;
}

/// Conversations live on the server only, so all of this needs a connection.
class ChatRepository {
  const ChatRepository(this._dio, this._streaming, this._userId);

  final Dio _dio;
  final Dio _streaming;
  final String? _userId;

  /// Longer than the API waits for the language model.
  static const _patience = Duration(seconds: 100);

  /// Another browser tab may have signed in as someone else meanwhile.
  Map<String, Object?> get _mine => {AuthInterceptor.onlyFor: _userId};

  Future<List<Conversation>> conversations() =>
      _items('/conversations', Conversation.fromJson);

  Future<List<ChatMessage>> messages(String conversation) =>
      _items('/conversations/$conversation/messages', ChatMessage.fromJson);

  Future<List<T>> _items<T>(
    String path,
    T Function(Map<String, dynamic> json) read,
  ) => guarded(() async {
    final response = await _dio.get<Map<String, dynamic>>(
      path,
      options: Options(extra: _mine),
    );
    return [
      for (final item in response.data!['items'] as List)
        read(item as Map<String, dynamic>),
    ];
  });

  Future<void> rename(String conversation, String title) => guarded(
    () => _dio.patch<void>(
      '/conversations/$conversation',
      data: {'title': title},
      options: Options(extra: _mine),
    ),
  );

  Future<void> delete(String conversation) => guarded(
    () => _dio.delete<void>(
      '/conversations/$conversation',
      options: Options(extra: _mine),
    ),
  );

  Future<List<Memory>> memories() => _items('/memories', Memory.fromJson);

  Future<void> remember(String id, String content) => guarded(
    () => _dio.post<void>(
      '/memories',
      data: {'id': id, 'content': content},
      options: Options(extra: _mine),
    ),
  );

  Future<void> changeMemory(String id, String content) => guarded(
    () => _dio.patch<void>(
      '/memories/$id',
      data: {'content': content},
      options: Options(extra: _mine),
    ),
  );

  Future<void> forget(String id) => guarded(
    () => _dio.delete<void>('/memories/$id', options: Options(extra: _mine)),
  );

  /// Asks [question]. The answer ends with [Answered] or an [ApiException].
  Stream<AnswerEvent> ask(
    String conversation,
    ChatMessage question,
    CancelToken cancel,
  ) async* {
    try {
      final response = await _streaming.post<ResponseBody>(
        '/conversations/$conversation/messages',
        data: {
          'id': question.id,
          'content': question.content,
          // This app can show both.
          'drafts': true,
          'memories': true,
        },
        cancelToken: cancel,
        options: Options(
          responseType: ResponseType.stream,
          receiveTimeout: _patience,
          extra: _mine,
        ),
      );
      await for (final (name, data) in _events(response.data!.stream)) {
        switch (name) {
          case 'tool':
            yield LookingUp(data['name'] as String);
          case 'token':
            yield AnswerPiece(data['text'] as String);
          case 'done':
            yield Answered(
              ChatMessage.fromJson(data['message'] as Map<String, dynamic>),
            );
            return;
          case 'error':
            throw ApiException(
              data['code'] as String,
              data['message'] as String,
            );
        }
      }
    } on DioException catch (error) {
      // A refusal is ordinary JSON, still unread because a stream was asked.
      if (error.response case final response?) {
        if (response.data case final ResponseBody body) {
          response.data = await _json(body);
        }
      }
      throw ApiException.from(error);
    }
    throw const ApiException('interrupted', 'Jawabannya terputus. Coba lagi.');
  }

  static Future<Object?> _json(ResponseBody body) async {
    try {
      return jsonDecode(await utf8.decodeStream(body.stream));
    } on Exception {
      return null; // Not from ARTA, such as the page of a proxy.
    }
  }

  /// Not a generator: one that waits for bytes cannot be cancelled.
  static Stream<(String, Map<String, dynamic>)> _events(
    Stream<List<int>> bytes,
  ) {
    var name = '';
    // A letter or a line may arrive in two pieces.
    final lines = const LineSplitter().bind(utf8.decoder.bind(bytes));
    return lines.expand((line) {
      if (line.startsWith('event: ')) name = line.substring(7);
      return [
        if (line.startsWith('data: '))
          (name, jsonDecode(line.substring(6)) as Map<String, dynamic>),
      ];
    });
  }
}
