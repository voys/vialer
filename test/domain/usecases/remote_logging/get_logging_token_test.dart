import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/repositories/env.dart';
import 'package:vialer/domain/usecases/remote_logging/get_logging_token.dart';

import '../../../mocks.dart';
import '../../../utils/dependency_locator.dart';

void main() {
  // Tests run on the host, which is neither Android nor iOS.
  test('throws on a platform without a logging token', () {
    final env = MockEnvRepository();
    registerMock<EnvRepository>(env);
    when(env.logentriesAndroidToken).thenReturn('android-token');
    when(env.logentriesIosToken).thenReturn('ios-token');

    expect(() => GetLoggingTokenUseCase()(), throwsUnsupportedError);
  });
}
