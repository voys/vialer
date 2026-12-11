import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/feature/feature.dart';
import 'package:vialer/data/models/feature/has_feature.dart';
import 'package:vialer/data/repositories/env.dart';

import '../../../mocks.dart';
import '../../../utils/dependency_locator.dart';

void main() {
  test('asks the env repository whether a feature is enabled', () {
    final env = MockEnvRepository();
    registerMock<EnvRepository>(env);
    when(env.isFeatureFlagEnabled(Feature.placeholder)).thenReturn(true);

    expect(hasFeature(Feature.placeholder), isTrue);
    expect(doesNotHaveFeature(Feature.placeholder), isFalse);
  });

  test('a disabled feature is not available', () {
    registerMock<EnvRepository>(MockEnvRepository());

    expect(hasFeature(Feature.placeholder), isFalse);
    expect(doesNotHaveFeature(Feature.placeholder), isTrue);
  });
}
