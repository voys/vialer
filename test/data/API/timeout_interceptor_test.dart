import 'dart:async';
import 'dart:convert';

import 'package:chopper/chopper.dart' hide JsonConverter;
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:vialer/data/API/util.dart';

void main() {
  const timeout = Duration(milliseconds: 50);

  ChopperClient createClient(MockClientStreamHandler handler) => ChopperClient(
    baseUrl: Uri.https('example.com'),
    client: MockClient.streaming(handler),
    interceptors: [const TimeoutInterceptor(timeout: timeout)],
  );

  test('a response within the timeout is returned unchanged', () async {
    final client = createClient(
      (_, _) async =>
          http.StreamedResponse(Stream.value(utf8.encode('ok')), 200),
    );

    final response = await client.get<String, String>(Uri.parse('/path'));

    expect(response.statusCode, 200);
    expect(response.body, 'ok');
  });

  test('a request without a response times out and is aborted', () async {
    final aborted = Completer<void>();
    final client = createClient((request, _) {
      (request as http.Abortable).abortTrigger!.then(aborted.complete);
      return Completer<http.StreamedResponse>().future;
    });

    await expectLater(
      client.get<String, String>(Uri.parse('/path')),
      throwsA(isA<TimeoutException>()),
    );
    await expectLater(aborted.future, completes);
  });
}
