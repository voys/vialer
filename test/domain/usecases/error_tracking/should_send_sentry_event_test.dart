import 'package:flutter_test/flutter_test.dart';
import 'package:sentry_flutter/sentry_flutter.dart';
import 'package:vialer/domain/usecases/error_tracking/should_send_sentry_event.dart';

void main() {
  SentryException exception({String? value, List<String> paths = const []}) =>
      SentryException(
        type: 'Exception',
        value: value,
        stackTrace: SentryStackTrace(
          frames: [for (final path in paths) SentryStackFrame(absPath: path)],
        ),
      );

  bool shouldSend(List<SentryException>? exceptions) =>
      ShouldSendSentryEvent()(SentryEvent(exceptions: exceptions));

  test('sends events without exceptions', () {
    expect(shouldSend(null), isTrue);
    expect(shouldSend([]), isTrue);
  });

  test('sends other exceptions', () {
    expect(
      shouldSend([
        exception(
          value: 'Bad state: No element',
          paths: ['package:vialer/main.dart'],
        ),
      ]),
      isTrue,
    );
  });

  for (final value in [
    'ClientException: Connection closed (IOClient)',
    'AvailabilityCloseReason.timeout',
  ]) {
    test('ignores exceptions with "$value"', () {
      expect(shouldSend([exception(value: value)]), isFalse);
    });
  }

  test('ignores exceptions thrown from the io client', () {
    expect(
      shouldSend([
        exception(
          value: 'SocketException',
          paths: ['package:http/src/io_client.dart'],
        ),
      ]),
      isFalse,
    );
  });

  test('ignores the event when any of its exceptions is ignored', () {
    expect(
      shouldSend([
        exception(value: 'Bad state'),
        exception(value: 'IOClient'),
      ]),
      isFalse,
    );
  });

  test('sends exceptions without a stack trace', () {
    expect(
      shouldSend([SentryException(type: 'Exception', value: 'Bad state')]),
      isTrue,
    );
  });
}
