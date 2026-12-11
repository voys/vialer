import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/colltacts/colltact.dart';
import 'package:vialer/data/repositories/metrics/metrics.dart';
import 'package:vialer/domain/usecases/metrics/track_t9_usage.dart';

import '../../../mocks.dart';
import '../../../test_factory.dart';
import '../../../utils/dependency_locator.dart';

void main() {
  late MockMetricsRepository metrics;

  setUp(() {
    metrics = MockMetricsRepository();
    registerMock<MetricsRepository>(metrics);
  });

  for (final (colltact, type) in [
    (Colltact.colleague(TestFactory.colleague()), 'colleague'),
    (Colltact.contact(TestFactory.contact()), 'contact'),
    (Colltact.sharedContact(TestFactory.sharedContact()), 'sharedContact'),
  ]) {
    test('tracks selecting a $type', () async {
      await TrackT9Usage()(colltact);

      verify(metrics.track('contact-t9-selected', {'type': type}));
    });
  }
}
