import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/repositories/calling/voip/voip.dart';
import 'package:vialer/domain/usecases/calling/voip/get_is_muted.dart';

import '../../../../mocks.dart';
import '../../../../utils/dependency_locator.dart';

void main() {
  for (final isMuted in [true, false]) {
    test('returns $isMuted when the microphone mute is $isMuted', () {
      final voip = registerMock<VoipRepository>(MockVoipRepository());
      when(voip.isMuted).thenAnswer((_) async => isMuted);

      expect(GetIsVoipCallMutedUseCase()(), completion(isMuted));
    });
  }
}
