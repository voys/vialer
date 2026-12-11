import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/user/settings/app_setting.dart';
import 'package:vialer/data/models/user/user.dart';
import 'package:vialer/data/repositories/env.dart';
import 'package:vialer/data/repositories/remote_logging/logging.dart';
import 'package:vialer/domain/usecases/remote_logging/enable_remote_logging_if_needed.dart';

import '../../../mocks.dart';
import '../../../test_factory.dart';
import '../../../utils/dependency_locator.dart';

void main() {
  late MockLoggingRepository logging;

  setUp(() {
    logging = MockLoggingRepository();
    registerMock<LoggingRepository>(logging);
    registerMock<EnvRepository>(MockEnvRepository());
  });

  test('enables remote logging when the user turned it on', () async {
    final user = TestFactory.user();
    await registerInMemoryStorage(user: user);
    await user.settings.change(AppSetting.remoteLogging, true);

    await EnableRemoteLoggingIfNeededUseCase()();

    verify(logging.isNativelyLoggingToRemote);
  });

  test('leaves remote logging off by default', () async {
    await registerInMemoryStorage(user: TestFactory.user());

    await EnableRemoteLoggingIfNeededUseCase()();

    verifyZeroInteractions(logging);
  });

  test('leaves remote logging off without a user', () async {
    await registerInMemoryStorage(
      values: {'app_setting.remote_logging': 'true'},
    );

    await EnableRemoteLoggingIfNeededUseCase()();

    verifyZeroInteractions(logging);
  });
}
