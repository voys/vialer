import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/repositories/calling/voip/voip.dart';
import 'package:vialer/domain/usecases/calling/voip/get_audio_state.dart';

import '../../../../mocks.dart';
import '../../../../test_factory.dart';
import '../../../../utils/dependency_locator.dart';

void main() {
  test('returns the audio state of the call', () {
    final audioState = TestFactory.audioState();
    final voip = registerMock<VoipRepository>(MockVoipRepository());
    when(voip.audioState).thenAnswer((_) async => audioState);

    expect(GetVoipCallAudioStateUseCase()(), completion(audioState));
  });
}
