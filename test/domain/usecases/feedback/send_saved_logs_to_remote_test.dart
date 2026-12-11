import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/repositories/env.dart';
import 'package:vialer/data/repositories/legacy/storage.dart';
import 'package:vialer/data/repositories/remote_logging/logging.dart';
import 'package:vialer/domain/usecases/feedback/send_saved_logs_to_remote.dart';

import '../../../mocks.dart';
import '../../../test_factory.dart';
import '../../../utils/dependency_locator.dart';

// The logging token depends on the platform, and there is none for the host
// that runs the tests, so sending itself cannot be tested here.
void main() {
  late MockLoggingRepository logging;
  late StorageRepository storage;

  setUp(() async {
    logging = MockLoggingRepository();
    registerMock<LoggingRepository>(logging);
    registerMock<EnvRepository>(MockEnvRepository());
    storage = await registerInMemoryStorage(user: TestFactory.user());
  });

  for (final logs in [null, '']) {
    test('sends nothing without saved logs: "$logs"', () async {
      storage.logs = logs;

      await SendSavedLogsToRemoteUseCase()();

      verifyZeroInteractions(logging);
    });
  }

  test('keeps the saved logs when they cannot be sent', () async {
    storage.logs = '[2026-12-02 10:00:00.000]  INFO  Logger: Started';

    await expectLater(
      SendSavedLogsToRemoteUseCase()(),
      throwsA(isA<UnsupportedError>()),
    );

    expect(storage.logs, isNotNull);
    verifyNever(logging.sendLogsToRemote(any, token: anyNamed('token')));
  });
}
