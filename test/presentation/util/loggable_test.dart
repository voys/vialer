import 'package:chopper/chopper.dart' show Response;
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:logging/logging.dart';
import 'package:vialer/presentation/util/loggable.dart';

void main() {
  late List<LogRecord> records;

  setUp(() {
    Logger.root.level = Level.ALL;
    records = [];
    final subscription = Logger.root.onRecord.listen(records.add);
    addTearDown(subscription.cancel);
  });

  test('names the logger after the runtime type', () {
    expect(_Subject().logger.name, '@_Subject');
  });

  test('the extension names the logger after the runtime type', () {
    expect(const _PlainSubject().logger.name, '@_PlainSubject');
  });

  group('logFailedResponse', () {
    test('logs nothing for a successful response', () {
      _Subject().logFailedResponse(_response(200));

      expect(records, isEmpty);
    });

    test('logs a warning with the url and status code', () {
      _Subject().logFailedResponse(_response(500));

      expect(records.single.level, Level.WARNING);
      expect(
        records.single.message,
        'Request to [https://example.com/api] failed, '
        'with status code [500].',
      );
    });

    test('includes the name when given', () {
      _Subject().logFailedResponse(_response(404), name: 'Fetch');

      expect(records.single.message, startsWith('[Fetch] request to'));
    });

    test('includes the error message from the response', () {
      _Subject().logFailedResponse(_response(400, error: 'Invalid number'));

      expect(
        records.single.message,
        endsWith(
          'The response contained an error message [Invalid number].',
        ),
      );
    });

    test('leaves out a blank error message', () {
      _Subject().logFailedResponse(_response(400, error: '  '));

      expect(records.single.message, isNot(contains('error message')));
    });

    test('uses a placeholder when the response has no request', () {
      _Subject().logFailedResponse(
        Response<dynamic>(http.Response('', 500), null),
      );

      expect(records.single.message, contains('[UNKNOWN-URL]'));
    });
  });
}

Response<dynamic> _response(int statusCode, {String? error}) =>
    Response<dynamic>(
      http.Response(
        '',
        statusCode,
        request: http.Request('GET', Uri.parse('https://example.com/api')),
      ),
      null,
      error: error,
    );

class _Subject with Loggable {}

class _PlainSubject {
  const _PlainSubject();
}
