import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:arta/core/api/api_client.dart';
import 'package:arta/features/auth/data/token_store.dart';
import 'package:arta/main.dart';
import 'package:dio/dio.dart';
import 'package:flutter/widgets.dart';

typedef Reply = (int status, Object? json);

const offline = (0, null);

Reply failure(
  int status,
  String code,
  String message, [
  Map<String, String>? fields,
]) => (
  status,
  {
    'error': {'code': code, 'message': message, 'fields': ?fields},
  },
);

Reply session(int n) => (
  200,
  {
    'access_token': 'access-$n',
    'expires_in': 900,
    'refresh_token': 'refresh-$n',
    'user': {'id': '1', 'email': 'budi@example.com', 'display_name': 'Budi'},
  },
);

Reply me({bool admin = false}) => (
  200,
  {
    'id': '1',
    'email': 'budi@example.com',
    'display_name': 'Budi',
    'is_admin': admin,
  },
);

Map<String, Object?> person(String name, String status) => {
  'id': name,
  'display_name': name,
  'email': '${name.toLowerCase()}@example.com',
  'status': status,
  'created_at': '2026-12-24T02:15:00Z',
  'decided_at': null,
};

Reply people(List<Map<String, Object?>> items) => (200, {'items': items});

/// Answers by the last part of the path, with the query when that is listed, one reply after the other; the last
/// one repeats. The status 0 stands for a lost connection.
class FakeApi implements HttpClientAdapter {
  FakeApi(this.replies);

  final Map<String, List<Reply>> replies;
  final requests = <RequestOptions>[];

  /// Runs before a request is answered.
  Future<void> Function(RequestOptions request)? before;

  List<RequestOptions> to(String name) =>
      requests.where((r) => r.uri.pathSegments.last == name).toList();

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    await before?.call(options);
    final name = options.uri.pathSegments.last;
    final queue = replies['$name?${options.uri.query}'] ?? replies[name]!;
    final (status, json) = queue.length > 1 ? queue.removeAt(0) : queue.first;
    if (status == 0) {
      throw DioException.connectionError(
        requestOptions: options,
        reason: 'offline',
      );
    }
    return ResponseBody.fromString(
      json == null ? '' : jsonEncode(json),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

class MemoryTokenStore implements TokenStore {
  MemoryTokenStore([this.token]);

  String? token;

  @override
  Future<String?> read() async => token;

  @override
  Future<void> write(String token) async => this.token = token;

  @override
  Future<void> clear() async => token = null;
}

Dio fakeDio(FakeApi api) =>
    Dio(BaseOptions(baseUrl: 'http://api.test/api/v1'))
      ..httpClientAdapter = api;

Widget artaWith(FakeApi api, TokenStore store) => ArtaRoot(
  overrides: [
    dioProvider.overrideWithValue(fakeDio(api)),
    tokenStoreProvider.overrideWithValue(store),
  ],
);
