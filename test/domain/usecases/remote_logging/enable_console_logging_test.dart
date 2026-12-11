import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/repositories/remote_logging/logging.dart';
import 'package:vialer/domain/usecases/remote_logging/enable_console_logging.dart';

import '../../../mocks.dart';
import '../../../test_factory.dart';
import '../../../utils/dependency_locator.dart';

void main() {
  late MockLoggingRepository logging;

  setUp(() {
    logging = MockLoggingRepository();
    registerMock<LoggingRepository>(logging);
  });

  Future<(String, void Function(String))> enableWithIdentifier() async {
    await EnableConsoleLoggingUseCase()();

    final captured = verify(
      logging.enableConsoleLogging(
        userIdentifier: captureAnyNamed('userIdentifier'),
        onLog: captureAnyNamed('onLog'),
      ),
    ).captured;
    return (captured.first as String, captured.last as void Function(String));
  }

  Future<void Function(String)> enable() async =>
      (await enableWithIdentifier()).$2;

  test('enables console logging in the app and natively', () async {
    final user = TestFactory.user();
    await registerInMemoryStorage(user: user);

    final (identifier, _) = await enableWithIdentifier();

    verify(logging.enableNativeConsoleLogging());
    expect(identifier, user.loggingIdentifier);
  });

  test('saves logs while a user is logged in', () async {
    final storage = await registerInMemoryStorage(user: TestFactory.user());
    final onLog = await enable();

    onLog('[2026-12-02 10:00:00.000]  INFO  Logger: Started');
    await pumpEventQueue();

    expect(storage.logs, endsWith('Logger: Started'));
  });

  test('does not save logs without a user', () async {
    final storage = await registerInMemoryStorage();
    final (identifier, onLog) = await enableWithIdentifier();

    onLog('[2026-12-02 10:00:00.000]  INFO  Logger: Started');
    await pumpEventQueue();

    expect(storage.logs, isNull);
    expect(identifier, isEmpty);
  });
}
