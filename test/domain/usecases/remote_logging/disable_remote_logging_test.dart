import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/repositories/remote_logging/logging.dart';
import 'package:vialer/domain/usecases/remote_logging/disable_remote_logging.dart';

import '../../../mocks.dart';
import '../../../utils/dependency_locator.dart';

void main() {
  test('stops remote logging in the app and natively', () async {
    final logging = MockLoggingRepository();
    registerMock<LoggingRepository>(logging);

    await DisableRemoteLoggingUseCase()();

    verifyInOrder([
      logging.disableRemoteLogging(),
      logging.disableNativeRemoteLogging(),
    ]);
  });
}
