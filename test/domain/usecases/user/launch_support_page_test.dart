import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/repositories/metrics/metrics.dart';
import 'package:vialer/data/repositories/onboarding/country_repository.dart';
import 'package:vialer/domain/usecases/user/launch_support_page.dart';

import '../../../mocks.dart';
import '../../../utils/dependency_locator.dart';

void main() {
  // The support urls come from dart-defines, which tests run without, so only
  // the unconfigured brand can be tested here.
  test(
    'fails without opening anything when no support url is configured',
    () async {
      final metrics = MockMetricsRepository();
      registerMock<MetricsRepository>(metrics);
      final countries = MockCountryRepository();
      registerMock<CountryRepository>(countries);
      final errors = <Object>[];

      await runZonedGuarded(() async {
        LaunchSupportPage()();
        await pumpEventQueue();
      }, (error, _) => errors.add(error));

      expect(errors.single, isException);
      verifyZeroInteractions(countries);
      verifyZeroInteractions(metrics);
    },
  );
}
