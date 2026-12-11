import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/repositories/calling/voip/voip.dart';
import 'package:vialer/data/repositories/metrics/metrics.dart';
import 'package:vialer/domain/usecases/calling/voip/merge_transfer.dart';

import '../../../../mocks.dart';
import '../../../../utils/dependency_locator.dart';

void main() {
  test('merges the transfer calls and tracks the completed transfer', () async {
    final voip = registerMock<VoipRepository>(MockVoipRepository());
    final metrics = registerMock<MetricsRepository>(MockMetricsRepository());

    await MergeTransferUseCase()();

    verify(voip.mergeTransferCalls()).called(1);
    verify(metrics.track('call-transfer-completed')).called(1);
  });

  test('merges without metrics being available', () async {
    final voip = registerMock<VoipRepository>(MockVoipRepository());

    await MergeTransferUseCase()();

    verify(voip.mergeTransferCalls()).called(1);
  });
}
