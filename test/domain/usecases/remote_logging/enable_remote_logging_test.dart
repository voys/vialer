import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/repositories/env.dart';
import 'package:vialer/data/repositories/remote_logging/logging.dart';
import 'package:vialer/domain/usecases/remote_logging/enable_remote_logging.dart';

import '../../../mocks.dart';
import '../../../test_factory.dart';
import '../../../utils/dependency_locator.dart';

// There is no logging token for the host that runs the tests, so these only
// cover what happens before the token is needed.
void main() {
  late MockLoggingRepository logging;

  setUp(() async {
    logging = MockLoggingRepository();
    registerMock<LoggingRepository>(logging);
    registerMock<EnvRepository>(MockEnvRepository());
    await registerInMemoryStorage(user: TestFactory.user());
  });

  test('stops remote logging that is running so it can restart', () async {
    when(logging.isLoggingToRemote).thenReturn(true);

    await EnableRemoteLoggingUseCase()();

    verify(logging.disableRemoteLogging());
  });

  test('does not start remote logging without a logging token', () async {
    await EnableRemoteLoggingUseCase()();

    verifyNever(
      logging.enableRemoteLogging(
        token: anyNamed('token'),
        userIdentifier: anyNamed('userIdentifier'),
      ),
    );
    verifyNever(
      logging.enableNativeRemoteLogging(
        token: anyNamed('token'),
        userIdentifier: anyNamed('userIdentifier'),
      ),
    );
  });
}
