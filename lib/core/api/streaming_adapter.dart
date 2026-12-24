import 'dart:async';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:http/http.dart' as http;

/// Hands over a response piece by piece in a browser too, where Dio itself
/// waits for the end (docs/04-app-architecture.md).
class StreamingAdapter implements HttpClientAdapter {
  StreamingAdapter([http.Client? client]) : _client = client ?? http.Client();

  final http.Client _client;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    Never failed(Object error) => throw DioException.connectionError(
      requestOptions: options,
      reason: '$error',
    );
    // Only until the answer begins. From then on Dio cancels the stream, and
    // doing both ends in an error that nobody can catch.
    final abort = Completer<void>();
    var answering = false;
    unawaited(
      cancelFuture?.whenComplete(() {
        if (!answering) abort.complete();
      }),
    );
    final request = http.AbortableRequest(
      options.method,
      options.uri,
      abortTrigger: abort.future,
    );
    options.headers.forEach((name, value) => request.headers[name] = '$value');
    if (requestStream != null) {
      request.bodyBytes = [
        for (final part in await requestStream.toList()) ...part,
      ];
    }
    try {
      final response = await _client.send(request);
      answering = true;
      return ResponseBody(
        response.stream.map(Uint8List.fromList).handleError(failed),
        response.statusCode,
        headers: response.headersSplitValues,
      );
    } on http.ClientException catch (error) {
      failed(error);
    }
  }

  @override
  void close({bool force = false}) => _client.close();
}
