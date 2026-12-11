import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/repositories/calling/voip/voip.dart';
import 'package:vialer/domain/usecases/calling/voip/get_has_voip_started.dart';

import '../../../../mocks.dart';
import '../../../../utils/dependency_locator.dart';

void main() {
  for (final hasStarted in [true, false]) {
    test('returns $hasStarted when the repository reports $hasStarted', () {
      final voip = registerMock<VoipRepository>(MockVoipRepository());
      when(voip.hasStarted).thenAnswer((_) async => hasStarted);

      expect(GetHasVoipStartedUseCase()(), completion(hasStarted));
    });
  }
}
