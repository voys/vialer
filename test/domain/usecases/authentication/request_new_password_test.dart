import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/repositories/metrics/metrics.dart';
import 'package:vialer/domain/usecases/authentication/request_new_password.dart';

import '../../../mocks.dart';
import '../../../utils/dependency_locator.dart';

void main() {
  late MockAuthRepository auth;
  late MockMetricsRepository metrics;

  setUp(() {
    auth = MockAuthRepository();
    metrics = MockMetricsRepository();
    registerMock<MetricsRepository>(metrics);
  });

  for (final success in [true, false]) {
    test('returns whether it was requested: $success, and tracks it', () async {
      when(
        auth.requestNewPassword(email: 'user@example.com'),
      ).thenAnswer((_) async => success);

      final result = await RequestNewPassword(auth)(email: 'user@example.com');

      expect(result, success);
      verify(metrics.track('request-new-password'));
    });
  }
}
