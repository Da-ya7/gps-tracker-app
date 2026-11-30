import 'dart:async';
import 'dart:typed_data';

import 'package:dio/dio.dart';

typedef MockResponseHandler = FutureOr<ResponseBody> Function(
  RequestOptions options,
);

class MockHttpClientAdapter implements HttpClientAdapter {
  MockHttpClientAdapter(this._handler);

  final MockResponseHandler _handler;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    return _handler(options);
  }

  @override
  void close({bool force = false}) {}
}
